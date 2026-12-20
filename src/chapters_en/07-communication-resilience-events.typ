#import "../theme.typ": *

= Communication, Concurrency, Resilience, and Event-Driven Patterns

A microservice never lives in isolation. How `order-service` calls `inventory-service`, runs background work, handles network failures, and publishes events to `billing-service` directly governs its *tail latency (p99)*, *scalability*, and *resistance to cascading failures*.

== Blocking Synchronous vs. Non-Blocking Synchronous vs. Asynchronous

It is essential to distinguish three axes that are often conflated:

#tabla-ref(
  columns: (20%, 26%, 27%, 27%),
  headers: ("Model", "How It Works", "Spring Boot 3.5 Tools", "When to Choose It"),
  rows: (
    ([*Blocking Synchronous*], [The thread waits for the HTTP response. With Java 21 *Virtual Threads*, the carrier OS thread is *not* blocked during I/O.], [`RestClient`, `@HttpExchange` (Spring MVC + Virtual Threads)], [*Default choice* in 2026: simple imperative code, easy debugging, and high concurrency via Virtual Threads.]),
    ([*Non-Blocking Synchronous (Reactive)*], [Netty *Event Loop* with `Mono<T>` / `Flux<T>` and reactive *backpressure*.], [`WebClient` (Spring WebFlux / Reactor)], [Ultra-high-throughput gateways, SSE/WebSocket streaming, or end-to-end reactive stacks (R2DBC).]),
    ([*In-Process Asynchronous*], [Offloads an in-memory task to another thread without blocking the HTTP response. *Lost if the pod crashes*.], [`@EnableAsync`, `@Async`, `CompletableFuture`, `VirtualThreadTaskExecutor`], [Non-critical auditing, best-effort notifications, or fanning out sub-queries within a single request.]),
    ([*Inter-Service Asynchronous (Event-Driven)*], [Temporal and spatial decoupling via a durable message broker.], [Kafka, RabbitMQ, Spring Cloud Stream + *Transactional Outbox*], [Durable business workflows (`OrderCreated` -> billing, emails, analytics) without availability coupling.]),
  )
)

#diagrama(
  "/diagrams/build/en/04-comunicacion-resiliencia.svg",
  caption: "Synchronous communication flow with Virtual Threads, RestClient, Resilience4j, in-process @Async tasks, and RFC 9457 error standardization in order-service.",
  width: 98%,
)

== `RestClient` vs. `WebClient` in Spring Boot 3.5

In Spring Boot 3.5, `RestTemplate` is in maintenance mode and should not be used in new code. The modern synchronous HTTP client is *`RestClient`* (introduced in Spring 6.1 / Boot 3.2), offering a fluent API identical to `WebClient` without reactive programming complexity.

=== Configuring `RestClient` with Explicit Timeouts and `@HttpExchange`

Never instantiate an HTTP client without explicit *connectTimeout* and *readTimeout* values: a slow downstream dependency without timeouts will exhaust all resources in the calling service.

```java
// infrastructure/config/InventoryClientConfig.java
@Configuration(proxyBeanMethods = false)
public class InventoryClientConfig {

    @Bean
    InventoryHttpClient inventoryHttpClient(
            RestClient.Builder builder,
            InventoryClientProperties props) {

        var requestFactory = ClientHttpRequestFactories.get(
            ClientHttpRequestFactorySettings.DEFAULTS
                .withConnectTimeout(props.connectTimeout()) // e.g., 2s
                .withReadTimeout(props.readTimeout())       // e.g., 3s
        );

        RestClient restClient = builder
            .baseUrl(props.baseUrl())
            .requestFactory(requestFactory)
            .build();

        HttpServiceProxyFactory factory = HttpServiceProxyFactory
            .builderFor(RestClientAdapter.create(restClient))
            .build();

        return factory.createClient(InventoryHttpClient.class);
    }
}

// Clean declarative client (Spring HTTP Interface)
public interface InventoryHttpClient {
    @PostExchange("/api/v1/reservations")
    ReservationResponse reserve(@RequestBody ReservationRequest request);
}
```

#why-it-matters[
  Injecting `RestClient.Builder` (instead of calling `RestClient.create()`) is critical in Spring Boot 3.5: the injected builder comes pre-configured with *automatic Micrometer instrumentation* (`http.client.requests` metrics and W3C `traceparent` header propagation for OpenTelemetry). Calling `RestClient.create()` silently drops metrics and distributed traces.
]

=== When `WebClient` Is Still the Right Choice

Choose `WebClient` only when:
- The service already runs end-to-end on *Spring WebFlux* (Netty + R2DBC).
- You need to consume continuous *streams* (*Server-Sent Events*, *NDJSON*) with *backpressure*.
- You need massive reactive fan-out in an API Gateway.

#anti-pattern(title: "Calling .block() on WebClient inside WebFlux")[
  Pulling `WebClient` into a Spring MVC app just to call `.block()` adds Reactor/Netty dependencies with zero benefit over `RestClient`. Worse, calling `.block()` on a Netty *Event Loop* thread in WebFlux stalls hundreds of concurrent requests and collapses throughput.
]

== Virtual Threads (Java 21) and `@EnableAsync` / `@Async`

=== Enabling Virtual Threads in Spring Boot 3.5

With Java 21 LTS and Spring Boot 3.5, enabling Virtual Threads for Tomcat, `@Async`, and messaging listeners takes a single property:

```yaml
spring:
  threads:
    virtual:
      enabled: true
```

With this enabled, each Tomcat HTTP request runs on a lightweight *Virtual Thread* (kilobytes instead of megabytes for an OS thread). While `RestClient` awaits `inventory-service` or JDBC awaits PostgreSQL, the JVM *unmounts* the Virtual Thread from its *carrier thread*, enabling thousands of concurrent I/O operations with straightforward synchronous code.

#architecture-note(title: "Watch Out for Pinning and Downstream Pool Saturation")[
  + *Pinning (Java 21)*: executing blocking I/O inside `synchronized` blocks *pins* the Virtual Thread to its *carrier thread*. Use `ReentrantLock` instead of `synchronized` around I/O and keep JDBC drivers up to date (PostgreSQL driver >= 42.7).
  + *They do not replace concurrency limits*: even if you can spawn 10,000 Virtual Threads, PostgreSQL still has a bounded HikariCP pool (e.g., 20 connections). Protect scarce resources with *Bulkheads* or `Semaphore`, never with unbounded concurrency.
]

=== Best Practices for `@EnableAsync` and `@Async`

`@Async` is useful for *non-durable* background tasks (auditing, async metrics, cache warming), but misconfiguring it leaks threads and breaks trace correlation:

```java
@Configuration(proxyBeanMethods = false)
@EnableAsync
public class AsyncConfig implements AsyncConfigurer {

    @Override
    public Executor getAsyncExecutor() {
        SimpleAsyncTaskExecutor executor = new SimpleAsyncTaskExecutor("order-async-");
        executor.setVirtualThreads(true);
        executor.setConcurrencyLimit(100); // Protects downstream resources
        // Propagates traceId/spanId and logging MDC to the child thread
        executor.setTaskDecorator(new ContextPropagatingTaskDecorator());
        return executor;
    }

    @Override
    public AsyncUncaughtExceptionHandler getAsyncUncaughtExceptionHandler() {
        return (ex, method, params) ->
            LoggerFactory.getLogger(AsyncConfig.class)
                .error("Uncaught error in @Async {}: {}", method.getName(), ex.getMessage(), ex);
    }
}
```

#best-practice(title: "Mandatory Rules for @Async")[
  + *Propagate context* using `ContextPropagatingTaskDecorator` (from `micrometer-context-propagation`) so `traceId` and `MDC` are preserved in child-thread logs.
  + *Never use `@Async` for critical business events*: if Kubernetes restarts the pod before the in-memory task finishes, the work is lost forever. Use *Outbox + Broker* for durability.
  + *Never self-invoke an `@Async` method* from within the same class (it bypasses Spring's proxy).
]

== Resilience with Resilience4j and RFC 9457 Errors (`ProblemDetail`)

=== Resilience Patterns in the Inventory Adapter

When `inventory-service` degrades, `order-service` must protect itself against *cascading failures*:

```java
// infrastructure/adapter/out/inventory/InventoryRestAdapter.java
@Component
class InventoryRestAdapter implements InventoryClientPort {

    private final InventoryHttpClient httpClient;

    InventoryRestAdapter(InventoryHttpClient httpClient) {
        this.httpClient = httpClient;
    }

    @Override
    @CircuitBreaker(name = "inventoryService", fallbackMethod = "reserveFallback")
    @Retry(name = "inventoryService")
    public void reserveStock(OrderId orderId, List<OrderItem> items) {
        httpClient.reserve(ReservationRequest.from(orderId, items));
    }

    private void reserveFallback(OrderId orderId, List<OrderItem> items, Throwable cause) {
        throw new InventoryUnavailableException(
            "Inventory service unavailable for order " + orderId.value(), cause);
    }
}
```

```yaml
resilience4j:
  circuitbreaker:
    instances:
      inventoryService:
        sliding-window-size: 20
        failure-rate-threshold: 50
        wait-duration-in-open-state: 15s
        permitted-number-of-calls-in-half-open-state: 5
  retry:
    instances:
      inventoryService:
        max-attempts: 3
        wait-duration: 300ms
        enable-exponential-backoff: true
        retry-exceptions:
          - java.io.IOException
          - org.springframework.web.client.ResourceAccessException
        ignore-exceptions:
          - com.acme.orderservice.domain.exception.InsufficientStockException
```

#why-it-matters[
  Never retry business errors (`400`, `409 InsufficientStock`) or non-idempotent mutations without an `Idempotency-Key`. Retries belong strictly to transient network failures or `503 Service Unavailable`, always paired with *exponential backoff + jitter* to prevent *thundering herd* retry storms.
]

=== Standardizing Errors with `ProblemDetail` (RFC 9457)

Spring Boot 3.5 natively supports *RFC 9457 (`application/problem+json`)* via `ProblemDetail` and `ResponseEntityExceptionHandler`:

```java
@RestControllerAdvice
public class GlobalExceptionHandler extends ResponseEntityExceptionHandler {

    @ExceptionHandler(InsufficientStockException.class)
    ProblemDetail handleInsufficientStock(InsufficientStockException ex) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(
            HttpStatus.CONFLICT, ex.getMessage());
        problem.setTitle("Insufficient Stock");
        problem.setType(URI.create("https://api.acme.com/errors/insufficient-stock"));
        problem.setProperty("errorCode", "ORDER_INSUFFICIENT_STOCK");
        return problem;
    }

    @ExceptionHandler(InventoryUnavailableException.class)
    ProblemDetail handleInventoryUnavailable(InventoryUnavailableException ex) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(
            HttpStatus.SERVICE_UNAVAILABLE,
            "Unable to validate inventory right now. Please try again later.");
        problem.setTitle("Downstream Dependency Unavailable");
        problem.setType(URI.create("https://api.acme.com/errors/dependency-unavailable"));
        return problem;
    }
}
```

== Event-Driven Asynchronous Communication & Transactional Outbox

The most common pitfall in event-driven microservices is the *Dual Write* problem: saving the order in PostgreSQL and then calling `kafkaTemplate.send("orders.events", event)`. If the broker fails or the pod crashes right after the PostgreSQL `COMMIT`, the order exists in the database but `billing-service` never receives `OrderCreated`.

#diagrama(
  "/diagrams/build/en/05-transactional-outbox.svg",
  caption: "Transactional Outbox pattern in order-service: atomic PostgreSQL write (orders + outbox_events), reliable broker publication, and idempotent consumer with DLQ.",
  width: 98%,
)

=== Keys to Reliable Event Delivery

+ *Atomic write*: inside a single ACID transaction, insert into both `orders` and `outbox_events` (`event_id` UUID, `aggregate_id`, `event_type`, `payload` JSONB, `created_at`).
+ *Decoupled publication (Relay / CDC)*: a *Debezium* connector (reading PostgreSQL WAL) or a *poller* using `FOR UPDATE SKIP LOCKED` reads pending events and publishes them to Kafka/RabbitMQ with *At-Least-Once* delivery guarantees.
+ *Idempotent consumer*: because *At-Least-Once* can deliver duplicates, the consumer (`billing-service`) records every processed `event_id` in a `processed_events` table (`PRIMARY KEY (event_id)`) within its own local transaction.
+ *Dead Letter Queue (DLQ)*: if a malformed message (*poison pill*) fails after configured retries, it is automatically routed to `orders.events.dlq` for inspection without blocking the rest of the partition.

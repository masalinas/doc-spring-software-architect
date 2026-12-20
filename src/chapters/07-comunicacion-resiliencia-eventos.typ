#import "../theme.typ": *

= Comunicación, Concurrencia, Resiliencia y Event-Driven

Un microservicio nunca vive aislado. La forma en que `order-service` invoca a `inventory-service`, ejecuta tareas en segundo plano, gestiona fallos de red y publica eventos hacia `billing-service` determina directamente su *latencia de cola (p99)*, su *capacidad de escalado* y su *tolerancia a fallos en cascada*.

== Síncrona bloqueante vs. Síncrona no bloqueante vs. Asíncrona

Conviene distinguir con precisión tres ejes que a menudo se mezclan:

#tabla-ref(
  columns: (20%, 26%, 27%, 27%),
  headers: ("Modelo", "Cómo funciona", "Herramientas Spring Boot 3.5", "Cuándo elegirlo"),
  rows: (
    ([*Síncrona Bloqueante*], [El hilo espera la respuesta HTTP. Con *Virtual Threads* (Java 21), el hilo de plataforma *no* se bloquea durante la E/S.], [`RestClient`, `@HttpExchange` (Spring MVC + Virtual Threads)], [*Opción por defecto* en 2026: código imperativo simple, fácil de depurar y escalable con Virtual Threads.]),
    ([*Síncrona No Bloqueante (Reactiva)*], [Bucle de eventos (*Event Loop* Netty) con `Mono<T>` / `Flux<T>` y *backpressure* reactivo.], [`WebClient` (Spring WebFlux / Reactor)], [Gateways de ultra-alto throughput, streaming SSE/WebSockets o ecosistemas ya 100% reactivos (R2DBC).]),
    ([*Asíncrona en Proceso*], [Delega una tarea en memoria a otro hilo sin bloquear la respuesta HTTP. *Se pierde si el pod cae*.], [`@EnableAsync`, `@Async`, `CompletableFuture`, `VirtualThreadTaskExecutor`], [Auditoría no crítica, envío best-effort, paralelización de subconsultas dentro de una misma petición.]),
    ([*Asíncrona entre Servicios (Event-Driven)*], [Desacoplamiento temporal y espacial mediante un broker duradero.], [Kafka, RabbitMQ, Spring Cloud Stream + *Transactional Outbox*], [Flujos de negocio duraderos (`OrderCreated` -> facturación, emails, analítica) sin acoplar disponibilidad.]),
  )
)

#diagrama(
  "/diagrams/build/04-comunicacion-resiliencia.svg",
  caption: "Flujo de comunicación síncrona con Virtual Threads, RestClient, Resilience4j, tareas @Async en proceso y estandarización de errores RFC 9457 en order-service.",
  width: 98%,
)

== `RestClient` vs. `WebClient` en Spring Boot 3.5

En Spring Boot 3.5, `RestTemplate` se encuentra en modo mantenimiento y no debe usarse en código nuevo. El cliente HTTP síncrono moderno es *`RestClient`* (introducido en Spring 6.1 / Boot 3.2), que ofrece una API fluida idéntica a `WebClient` sin la complejidad de programación reactiva.

=== Configuración de `RestClient` con timeouts explícitos y `@HttpExchange`

Nunca uses un cliente HTTP sin *connectTimeout* y *readTimeout* explícitos: una dependencia lenta sin timeout agota todos los recursos del microservicio llamante.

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
                .withConnectTimeout(props.connectTimeout()) // ej. 2s
                .withReadTimeout(props.readTimeout())       // ej. 3s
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

// Cliente declarativo limpio (Spring Interface Client)
public interface InventoryHttpClient {
    @PostExchange("/api/v1/reservations")
    ReservationResponse reserve(@RequestBody ReservationRequest request);
}
```

#por-que[
  Inyectar `RestClient.Builder` (en lugar de hacer `RestClient.create()`) es fundamental en Spring Boot 3.5: ese builder viene preconfigurado por Spring con la *instrumentación automática de Micrometer* (métricas `http.client.requests` y propagación de cabeceras W3C `traceparent` de OpenTelemetry). Si creas el cliente con `RestClient.create()`, pierdes métricas y trazas distribuidas.
]

=== Cuándo sigue siendo necesario `WebClient`

Usa `WebClient` únicamente cuando:
- El servicio ya corre sobre *Spring WebFlux* (Netty + R2DBC) de extremo a extremo.
- Necesitas consumir *streams* continuos (*Server-Sent Events*, *NDJSON*) con *backpressure*.
- Necesitas fan-out masivo reactivo en un API Gateway.

#antipatron(title: "Llamar .block() sobre WebClient dentro de WebFlux")[
  Usar `WebClient` dentro de Spring MVC solo para llamar a `.block()` añade dependencias de Reactor/Netty sin beneficio frente a `RestClient`. Peor aún, llamar `.block()` dentro de un hilo del *Event Loop* de Netty en WebFlux bloquea cientos de peticiones concurrentes y desploma el servicio.
]

== Virtual Threads (Java 21) y `@EnableAsync` / `@Async`

=== Activación de Virtual Threads en Spring Boot 3.5

Con Java 21 LTS y Spring Boot 3.5, activar Virtual Threads para Tomcat, `@Async` y listeners de mensajería requiere una sola propiedad:

```yaml
spring:
  threads:
    virtual:
      enabled: true
```

Con esta propiedad, cada petición HTTP en Tomcat se atiende en un *Virtual Thread* ligero (coste de kilobytes frente a megabytes de un hilo del SO). Cuando `RestClient` espera la respuesta de `inventory-service` o JDBC espera a PostgreSQL, la JVM *desmonta* el Virtual Thread del *carrier thread*, permitiendo miles de operaciones de E/S concurrentes con código síncrono tradicional.

#nota-arquitectura(title: "Cuidado con el Pinning y la saturación de pools externos")[
  + *Pinning (Java 21)*: ejecutar operaciones de E/S dentro de bloques `synchronized` fija (*pins*) el Virtual Thread al *carrier thread*. Usa `ReentrantLock` en lugar de `synchronized` alrededor de E/S y mantén actualizados los drivers JDBC (PostgreSQL driver >= 42.7).
  + *No reemplazan límites de concurrencia*: aunque puedas lanzar 10.000 Virtual Threads, PostgreSQL sigue teniendo un pool HikariCP acotado (ej. 20 conexiones). Protege recursos escasos con *Bulkheads* o `Semaphore`, nunca con un pool de hilos gigante.
]

=== Buenas prácticas con `@EnableAsync` y `@Async`

`@Async` es útil para trabajo en segundo plano *no duradero* (auditoría, métricas asíncronas, calentamiento de caché), pero mal configurado crea fugas de hilos y pérdida de contexto de trazas:

```java
@Configuration(proxyBeanMethods = false)
@EnableAsync
public class AsyncConfig implements AsyncConfigurer {

    @Override
    public Executor getAsyncExecutor() {
        SimpleAsyncTaskExecutor executor = new SimpleAsyncTaskExecutor("order-async-");
        executor.setVirtualThreads(true);
        executor.setConcurrencyLimit(100); // Protege recursos downstream
        // Propaga traceId/spanId y MDC de logs al hilo asíncrono
        executor.setTaskDecorator(new ContextPropagatingTaskDecorator());
        return executor;
    }

    @Override
    public AsyncUncaughtExceptionHandler getAsyncUncaughtExceptionHandler() {
        return (ex, method, params) ->
            LoggerFactory.getLogger(AsyncConfig.class)
                .error("Error no capturado en @Async {}: {}", method.getName(), ex.getMessage(), ex);
    }
}
```

#buena-practica(title: "Reglas obligatorias para @Async")[
  + *Propaga contexto* con `ContextPropagatingTaskDecorator` (de `micrometer-context-propagation`) para no perder `traceId` ni `MDC` en los logs del hilo hijo.
  + *Nunca uses `@Async` para eventos críticos de negocio*: si Kubernetes reinicia el pod antes de terminar la tarea en memoria, el trabajo se pierde para siempre. Para durabilidad usa *Outbox + Broker*.
  + *No invoques un método `@Async` desde la misma clase* (*self-invocation* ignora el proxy de Spring).
]

== Resiliencia con Resilience4j y Errores RFC 9457 (`ProblemDetail`)

=== Patrones de resiliencia en el adaptador de inventario

Cuando `inventory-service` se degrada, `order-service` debe protegerse para evitar *fallos en cascada*:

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
            "Servicio de inventario no disponible para pedido " + orderId.value(), cause);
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

#por-que[
  Nunca reintentes errores de negocio (`400`, `409 InsufficientStock`) ni operaciones no idempotentes sin clave de idempotencia (`Idempotency-Key`). Los reintentos se reservan estrictamente para fallos transitorios de red o `503 Service Unavailable`, siempre con *backoff exponencial + jitter* para evitar tormentas de reintentos (*thundering herd*).
]

=== Estandarización de errores con `ProblemDetail` (RFC 9457)

Spring Boot 3.5 soporta de forma nativa el estándar *RFC 9457 (`application/problem+json`)* mediante `ProblemDetail` y `ResponseEntityExceptionHandler`:

```java
@RestControllerAdvice
public class GlobalExceptionHandler extends ResponseEntityExceptionHandler {

    @ExceptionHandler(InsufficientStockException.class)
    ProblemDetail handleInsufficientStock(InsufficientStockException ex) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(
            HttpStatus.CONFLICT, ex.getMessage());
        problem.setTitle("Stock insuficiente");
        problem.setType(URI.create("https://api.acme.com/errors/insufficient-stock"));
        problem.setProperty("errorCode", "ORDER_INSUFFICIENT_STOCK");
        return problem;
    }

    @ExceptionHandler(InventoryUnavailableException.class)
    ProblemDetail handleInventoryUnavailable(InventoryUnavailableException ex) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(
            HttpStatus.SERVICE_UNAVAILABLE,
            "No fue posible validar el inventario en este momento. Inténtelo de nuevo.");
        problem.setTitle("Dependencia temporalmente no disponible");
        problem.setType(URI.create("https://api.acme.com/errors/dependency-unavailable"));
        return problem;
    }
}
```

== Comunicación Asíncrona Event-Driven y Patrón Transactional Outbox

El mayor error en arquitecturas orientadas a eventos es el *Dual Write*: guardar el pedido en PostgreSQL y acto seguido ejecutar `kafkaTemplate.send("orders.events", event)`. Si el broker falla o el pod se cae justo tras el `COMMIT` de PostgreSQL, el pedido existe en BD pero `billing-service` nunca recibe el evento `OrderCreated`.

#diagrama(
  "/diagrams/build/05-transactional-outbox.svg",
  caption: "Patrón Transactional Outbox en order-service: escritura atómica en PostgreSQL (orders + outbox_events), publicación fiable al broker y consumidor idempotente con DLQ.",
  width: 98%,
)

=== Claves de implementación fiable

+ *Escritura atómica*: en la misma transacción ACID se inserta en `orders` y en `outbox_events` (con `event_id` UUID, `aggregate_id`, `event_type`, `payload` JSONB y `created_at`).
+ *Publicación desacoplada (Relay / CDC)*: un conector *Debezium* (leyendo el WAL de PostgreSQL) o un *poller* con `FOR UPDATE SKIP LOCKED` lee los eventos pendientes y los publica en Kafka/RabbitMQ garantizando entrega *At-Least-Once*.
+ *Consumidor Idempotente*: dado que *At-Least-Once* puede entregar un evento duplicado, el consumidor (`billing-service`) registra cada `event_id` procesado en una tabla `processed_events` (con `PRIMARY KEY (event_id)`) dentro de su propia transacción.
+ *Dead Letter Queue (DLQ)*: si un mensaje malformado (*poison pill*) falla tras los reintentos configurados, se desvía automáticamente a `orders.events.dlq` para inspección manual sin bloquear el resto de la partición.

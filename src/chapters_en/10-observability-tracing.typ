#import "../theme.typ": *

= Observability and Distributed Tracing

In a distributed system, knowing whether `order-service` is "up" is not enough. When a customer reports that an order took 8 seconds or returned `503`, operations teams must answer *within seconds* which hop failed, which SQL query slowed down, and how many orders per minute were affected. Achieving this requires integrating all three observability pillars on *Spring Boot Actuator*, *Micrometer*, and *OpenTelemetry*.

#diagrama(
  "/diagrams/build/en/06-trazas-distribuidas-otel.svg",
  caption: "Observability and distributed tracing architecture in Spring Boot 3.5: W3C traceparent propagation across microservices, OTLP export, and metrics/logs correlation.",
  width: 98%,
)

== Spring Boot Actuator: Health, Probes, and Graceful Shutdown

In containerized environments (Kubernetes), *Actuator* acts as the standard operational contract between the microservice and the orchestrator:

```yaml
server:
  shutdown: graceful          # Drains in-flight requests before closing

spring:
  application:
    name: order-service
  lifecycle:
    timeout-per-shutdown-phase: 20s

management:
  server:
    port: 8081                # Isolated from the public API port (8080)
  endpoints:
    web:
      exposure:
        include: health,info,prometheus
  endpoint:
    health:
      probes:
        enabled: true         # Enables /actuator/health/liveness and /readiness
      show-details: when-authorized
      group:
        readiness:
          include: readinessState,db
  metrics:
    tags:
      application: ${spring.application.name}
```

#best-practice(title: "Never Include Remote HTTP Dependencies in the Liveness Probe")[
  The *Liveness Probe* tells Kubernetes when to *restart* the container (it should only fail on internal deadlocks or process corruption). If you include `inventory-service` or PostgreSQL in *liveness*, a brief database hiccup triggers restart loops (*CrashLoopBackOff*) across every `order-service` pod. Place infrastructure checks exclusively in the *Readiness Probe* (or external alerting).
]

== Micrometer: Technical and Business Metrics

Spring Boot 3.5 automatically instruments JVM, HikariCP, Tomcat, `RestClient`, and Spring MVC via *Micrometer*. Mature observability complements those with *business metrics* reflecting real service value:

```java
// infrastructure/observability/OrderMetrics.java
@Component
public class OrderMetrics {

    private final Counter ordersCreatedCounter;
    private final Counter stockRejectedCounter;
    private final Timer orderCreationTimer;

    public OrderMetrics(MeterRegistry registry) {
        this.ordersCreatedCounter = Counter.builder("orders.created.total")
            .description("Total confirmed orders in order-service")
            .register(registry);

        this.stockRejectedCounter = Counter.builder("orders.rejected.total")
            .description("Orders rejected by business rules")
            .tag("reason", "insufficient_stock")
            .register(registry);

        this.orderCreationTimer = Timer.builder("orders.creation.duration")
            .description("End-to-end duration of the order creation workflow")
            .publishPercentileHistogram()
            .register(registry);
    }

    public void recordOrderCreated() { ordersCreatedCounter.increment(); }
    public void recordStockRejected() { stockRejectedCounter.increment(); }
    public Timer getCreationTimer() { return orderCreationTimer; }
}
```

=== Unified `ObservationRegistry` API and `@Observed`

In Spring Boot 3.5, Micrometer's `Observation` API lets you instrument a method *once* to emit both a *Timer* (metric) and a *Span* (distributed trace):

```java
@Observed(
    name = "orders.create",
    contextualName = "create-order-use-case",
    lowCardinalityKeyValues = {"channel", "rest"}
)
public Order execute(CreateOrderCommand command) {
    // ... use case logic
}
```

#anti-pattern(title: "High-Cardinality Explosion in Micrometer Tags")[
  *Never place unbounded identifiers* (`orderId`, `customerId`, `email`, `traceId`) into Micrometer/Prometheus metric *tags*. Every unique tag combination creates a brand-new time series in Prometheus and JVM memory, leading to `OutOfMemoryError` crashes. Restrict metric *tags* strictly to *low-cardinality* values (`status=CONFIRMED|CANCELLED`, `channel=WEB|MOBILE`). Unique IDs belong in *Span attributes* (traces) and *logs*.
]

== Distributed Tracing: Actuator + Micrometer Tracing + OpenTelemetry

Spring Boot 3.5 adopts *Micrometer Tracing* as its standard facade with a native bridge to *OpenTelemetry (OTel)* and *OTLP* export (vendor-neutral protocol supported by Grafana Tempo, Jaeger, Datadog, Honeycomb, AWS X-Ray, and New Relic).

=== Core Maven Dependencies (Spring Boot 3.5)

```xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-actuator</artifactId>
</dependency>
<dependency>
    <groupId>io.micrometer</groupId>
    <artifactId>micrometer-registry-prometheus</artifactId>
</dependency>
<dependency>
    <groupId>io.micrometer</groupId>
    <artifactId>micrometer-tracing-bridge-otel</artifactId>
</dependency>
<dependency>
    <groupId>io.opentelemetry</groupId>
    <artifactId>opentelemetry-exporter-otlp</artifactId>
</dependency>
```

=== OTLP Export, Sampling, and Native JSON Structured Logging

Since Spring Boot 3.4/3.5, structured JSON logging (*ECS*, *Logstash*, or *GELF*) is built-in with zero extra libraries and automatically includes active `traceId` and `spanId` fields:

```yaml
management:
  tracing:
    enabled: true
    sampling:
      probability: 0.10   # 10% in production (1.0 in dev/staging)
    propagation:
      type: w3c           # W3C Trace Context standard (traceparent header)
  otlp:
    tracing:
      endpoint: http://otel-collector.observability.svc:4318/v1/traces

logging:
  structured:
    format:
      console: ecs        # Built-in structured JSON in Spring Boot 3.5
  pattern:
    correlation: "[${spring.application.name:},%X{traceId:-},%X{spanId:-}] "
```

#why-it-matters[
  + *Why W3C Trace Context (`traceparent`)*: it is the cross-language standard across Java, Go, Node.js, Python, and proxies (Envoy, Kong, AWS ALB). When `order-service` calls `inventory-service` via Spring's injected `RestClient.Builder`, `traceparent` propagates automatically.
  + *Why sampling (`probability: 0.10`)*: exporting 100% of traces at 5,000 req/s explodes network and storage costs. Mature platforms pair low head-sampling or *Tail-Based Sampling* in the *OpenTelemetry Collector* (retaining 100% of error or slow > 1s traces and only 5% of fast traces).
  + *Why JSON logs + `traceId`*: enables one-click navigation from a slow trace in Tempo/Jaeger directly to every log line emitted by all participating microservices for that request.
]

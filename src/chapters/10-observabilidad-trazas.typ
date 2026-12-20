#import "../theme.typ": *

= Observabilidad y Trazas Distribuidas

En un sistema distribuido, saber si `order-service` está "levantado" no basta. Cuando un cliente reporta que un pedido tardó 8 segundos o devolvió `503`, el equipo de operaciones necesita responder *en segundos* qué salto falló, qué consulta SQL se ralentizó y cuántos pedidos por minuto se vieron afectados. Esto se logra integrando los tres pilares de observabilidad sobre *Spring Boot Actuator*, *Micrometer* y *OpenTelemetry*.

#diagrama(
  "/diagrams/build/06-trazas-distribuidas-otel.svg",
  caption: "Arquitectura de observabilidad y trazas distribuidas en Spring Boot 3.5: propagación W3C traceparent entre microservicios, exportación OTLP y correlación con métricas y logs.",
  width: 98%,
)

== Spring Boot Actuator: Salud, Probes y Apagado Elegante

En entornos de contenedores (Kubernetes), *Actuator* actúa como la interfaz operativa estándar entre el microservicio y el orquestador:

```yaml
server:
  shutdown: graceful          # Espera a terminar peticiones en vuelo antes de cerrar

spring:
  application:
    name: order-service
  lifecycle:
    timeout-per-shutdown-phase: 20s

management:
  server:
    port: 8081                # Puerto aislado de la API pública (8080)
  endpoints:
    web:
      exposure:
        include: health,info,prometheus
  endpoint:
    health:
      probes:
        enabled: true         # Activa /actuator/health/liveness y /readiness
      show-details: when-authorized
      group:
        readiness:
          include: readinessState,db
  metrics:
    tags:
      application: ${spring.application.name}
```

#buena-practica(title: "No incluyas dependencias remotas HTTP en la Liveness Probe")[
  La *Liveness Probe* indica a Kubernetes si debe *reiniciar* el contenedor (solo debe fallar ante deadlocks o corrupción interna del proceso). Si incluyes `inventory-service` o PostgreSQL en la *liveness*, una caída temporal de la base de datos provocará reinicios en bucle (*CrashLoopBackOff*) de todos los pods de `order-service`. Las dependencias de infraestructura van únicamente en la *Readiness Probe* (o en alertas externas).
]

== Micrometer: Métricas Técnicas y de Negocio

Spring Boot 3.5 instrumenta automáticamente JVM, HikariCP, Tomcat, `RestClient` y Spring MVC con *Micrometer*. Sin embargo, la observabilidad madura añade *métricas de negocio* que reflejan el valor real del servicio:

```java
// infrastructure/observability/OrderMetrics.java
@Component
public class OrderMetrics {

    private final Counter ordersCreatedCounter;
    private final Counter stockRejectedCounter;
    private final Timer orderCreationTimer;

    public OrderMetrics(MeterRegistry registry) {
        this.ordersCreatedCounter = Counter.builder("orders.created.total")
            .description("Total de pedidos confirmados en order-service")
            .register(registry);

        this.stockRejectedCounter = Counter.builder("orders.rejected.total")
            .description("Pedidos rechazados por reglas de negocio")
            .tag("reason", "insufficient_stock")
            .register(registry);

        this.orderCreationTimer = Timer.builder("orders.creation.duration")
            .description("Duración del flujo completo de creación de pedido")
            .publishPercentileHistogram()
            .register(registry);
    }

    public void recordOrderCreated() { ordersCreatedCounter.increment(); }
    public void recordStockRejected() { stockRejectedCounter.increment(); }
    public Timer getCreationTimer() { return orderCreationTimer; }
}
```

=== API unificada `ObservationRegistry` y `@Observed`

En Spring Boot 3.5, la API `Observation` de Micrometer permite instrumentar un método *una sola vez* y obtener automáticamente tanto un *Timer* (métrica) como un *Span* (traza distribuida):

```java
@Observed(
    name = "orders.create",
    contextualName = "create-order-use-case",
    lowCardinalityKeyValues = {"channel", "rest"}
)
public Order execute(CreateOrderCommand command) {
    // ... lógica del caso de uso
}
```

#antipatron(title: "Explosión de Cardinalidad en Tags de Micrometer")[
  *Jamás añadas identificadores no acotados* (`orderId`, `customerId`, `email`, `traceId`) como *tags* de métricas en Micrometer/Prometheus. Cada combinación única de tags crea una nueva serie temporal en memoria en Prometheus y en la JVM, provocando caídas por `OutOfMemoryError`. Usa *tags* solo para valores de *baja cardinalidad* (`status=CONFIRMED|CANCELLED`, `channel=WEB|MOBILE`). Los IDs únicos pertenecen a los *atributos de Span* (trazas) y a los *logs*.
]

== Trazas Distribuidas: Actuator + Micrometer Tracing + OpenTelemetry

Spring Boot 3.5 adopta *Micrometer Tracing* como fachada estándar con puente nativo hacia *OpenTelemetry (OTel)* y exportación por *OTLP* (estándar neutral compatible con Grafana Tempo, Jaeger, Datadog, Honeycomb, AWS X-Ray y New Relic).

=== Dependencias Maven clave (Spring Boot 3.5)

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

=== Configuración de OTLP, Muestreo y Logs Estructurados JSON

Desde Spring Boot 3.4/3.5, el logging estructurado en formato JSON (*ECS*, *Logstash* o *GELF*) viene integrado de fábrica sin librerías extra, incluyendo automáticamente `traceId` y `spanId` del contexto activo:

```yaml
management:
  tracing:
    enabled: true
    sampling:
      probability: 0.10   # 10% en producción (1.0 en dev/staging)
    propagation:
      type: w3c           # Estándar W3C Trace Context (cabecera traceparent)
  otlp:
    tracing:
      endpoint: http://otel-collector.observability.svc:4318/v1/traces

logging:
  structured:
    format:
      console: ecs        # JSON estructurado nativo en Spring Boot 3.5
  pattern:
    correlation: "[${spring.application.name:},%X{traceId:-},%X{spanId:-}] "
```

#por-que[
  + *Por qué W3C Trace Context (`traceparent`)*: es el estándar interoperable entre lenguajes (Java, Go, Node.js, Python) y proxies (Envoy, Kong, AWS ALB). Cuando `order-service` llama a `inventory-service` usando el `RestClient.Builder` inyectado por Spring, la cabecera `traceparent` se propaga automáticamente.
  + *Por qué muestreo (`probability: 0.10`)*: enviar el 100% de las trazas en un sistema de 5.000 req/s dispara los costes de red y almacenamiento. En arquitecturas maduras se combina un muestreo base bajo o *Tail-Based Sampling* en el *OpenTelemetry Collector* (guardando el 100% de las trazas con error o latencia > 1s y solo el 5% de las rápidas).
  + *Por qué logs JSON + `traceId`*: permite saltar en un clic desde una traza lenta en Tempo/Jaeger directamente a todas las líneas de log emitidas por todos los microservicios involucrados en esa petición.
]

#import "../theme.typ": *

= Persistencia y Transacciones

La gestión incorrecta de transacciones es una de las fuentes más frecuentes de degradación de rendimiento, bloqueos en base de datos y pérdida de consistencia en microservicios Spring Boot. Además, la ubicación de `@Transactional` cambia sustancialmente entre Arquitectura por Capas y Arquitectura Hexagonal.

== Reglas de oro de `@Transactional` en Spring Boot 3.5

+ *Límite transaccional corto*: una transacción de base de datos nunca debe englobar llamadas HTTP remotas (`RestClient` / `WebClient`), esperas largas ni publicación síncrona a brokers externos.
+ *Lecturas con `readOnly = true`*: en consultas, anotar `@Transactional(readOnly = true)` desactiva el *dirty checking* de Hibernate (ahorrando CPU y memoria) y permite enrutar lecturas a réplicas si se usa un `DataSource` de lectura/escritura.
+ *Desactivar OSIV (`open-in-view: false`)*: Spring Boot activa `spring.jpa.open-in-view=true` por defecto, manteniendo la sesión de Hibernate y la conexión JDBC abiertas durante todo el renderizado HTTP. En microservicios de producción debe desactivarse siempre:

```yaml
spring:
  jpa:
    open-in-view: false
    hibernate:
      ddl-auto: validate   # NUNCA update/create en producción; delegar en Flyway
```

#por-que[
  Con `open-in-view: true`, un `@RestController` puede disparar consultas SQL *lazy* inesperadas durante la serialización JSON, ocultando problemas *N+1* y reteniendo conexiones del pool HikariCP durante el envío de la respuesta por red. Con `open-in-view: false`, cualquier acceso *lazy* fuera de la capa de persistencia falla inmediatamente en desarrollo.
]

== Dónde colocar `@Transactional`: Capas vs. Hexagonal

=== En Arquitectura por Capas (Horizontal o Vertical)

`@Transactional` vive en la clase `@Service`, pero cuando un método combina una llamada HTTP externa (`inventory-service`) con persistencia en PostgreSQL, *debe acotarse la transacción* usando `TransactionTemplate` (transacción programática) o extrayendo la operación de BD a un componente dedicado:

```java
@Service
class OrderService {

    private final InventoryGateway inventoryGateway;
    private final OrderRepository orderRepository;
    private final TransactionTemplate transactionTemplate;

    // 1. Llamada HTTP FUERA de transacción JDBC
    OrderResponse createOrder(CreateOrderRequest request) {
        inventoryGateway.reserveStock(request.items());

        // 2. Transacción JDBC mínima y atómica
        OrderEntity saved = transactionTemplate.execute(status -> {
            OrderEntity entity = mapToEntity(request);
            return orderRepository.save(entity);
        });
        return mapToResponse(saved);
    }
}
```

=== En Arquitectura Hexagonal (Sin contaminar `domain/` ni `application/`)

Si queremos que `application/service/CreateOrderService` permanezca libre de anotaciones de Spring (`@Transactional`), existen dos patrones limpios:

+ *Patrón 1 — Decorador Transaccional en `infrastructure/config`* (máxima pureza): un wrapper ligero en infraestructura aplica `@Transactional` (o `TransactionTemplate`) alrededor de la operación que requiere atomicidad (por ejemplo, guardar el pedido + guardar el evento en la tabla `outbox_events`).
+ *Patrón 2 — Adaptador de Persistencia Atómico*: el puerto de salida define una operación de grano grueso que encapsula la unidad de trabajo transaccional (por ejemplo, `saveOrderAndOutbox(Order, OrderCreatedEvent)`), anotada con `@Transactional` dentro de `OrderJpaAdapter`.

```java
// infrastructure/adapter/out/persistence/OrderJpaAdapter.java
@Repository
class OrderJpaAdapter implements OrderRepositoryPort {

    private final SpringDataOrderRepo jpaRepo;
    private final OutboxEventJpaRepo outboxRepo;
    private final OrderPersistenceMapper mapper;

    @Override
    @Transactional
    public Order saveWithOutbox(Order order, OrderCreatedEvent event) {
        OrderJpaEntity saved = jpaRepo.save(mapper.toEntity(order));
        outboxRepo.save(OutboxEventJpaEntity.from(event));
        return mapper.toDomain(saved);
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<Order> findById(OrderId id) {
        return jpaRepo.findByIdWithItems(id.value()).map(mapper::toDomain);
    }
}
```

#antipatron(title: "Self-invocation de métodos @Transactional")[
  Llamar desde un método `this.saveInDb(...)` a otro método `@Transactional` dentro de la misma clase *ignora el proxy de Spring* y no abre ninguna transacción nueva. Si necesitas delimitar un sub-bloque transaccional en la misma clase, inyecta `TransactionTemplate` o delega en otro bean.
]

== Spring Data JPA vs. Spring Data JDBC

En microservicios modernos con Java 21, elegir *Spring Data JPA (Hibernate)* por inercia no siempre es óptimo.

#tabla-ref(
  columns: (24%, 38%, 38%),
  headers: ("Aspecto", "Spring Data JPA (Hibernate)", "Spring Data JDBC"),
  rows: (
    ([*Modelo mental*], [Grafo de objetos, caché de 1er nivel, *dirty checking*, *lazy loading*.], [Agregados DDD puros, sin caché ni *lazy loading*, SQL explícito y predecible.]),
    ([*Soporte a `record` e inmutabilidad*], [Limitado (`@Entity` requiere constructor vacío y campos mutables).], [Excelente soporte a objetos inmutables y `record` con `@Table`.]),
    ([*Riesgo de N+1*], [Alto si no se usan `JOIN FETCH` o `@EntityGraph`.], [Muy bajo (carga el agregado completo de forma explícita).]),
    ([*Cuándo elegirlo*], [Consultas dinámicas complejas (`Specification`), múltiples relaciones ricas, equipos con alta experiencia en Hibernate.], [Microservicios con agregados bien delimitados (como `order-service`), alta previsibilidad SQL y arranque rápido.]),
  )
)

== Migraciones versionadas con Flyway

El esquema de base de datos es parte del código del microservicio y debe evolucionar de forma *inmutable, versionada y reproducible* con *Flyway* (o Liquibase).

```text
src/main/resources/db/migration/
├── V1__create_orders_tables.sql
├── V2__create_outbox_events_table.sql
└── V3__add_index_orders_customer_created.sql
```

```sql
-- V1__create_orders_tables.sql
CREATE TABLE orders (
    id           UUID PRIMARY KEY,
    customer_id  UUID           NOT NULL,
    total_amount NUMERIC(12, 2) NOT NULL,
    currency     VARCHAR(3)     NOT NULL,
    status       VARCHAR(32)    NOT NULL,
    created_at   TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    updated_at   TIMESTAMPTZ    NOT NULL DEFAULT NOW()
);

CREATE TABLE order_items (
    id         UUID PRIMARY KEY,
    order_id   UUID           NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    sku        VARCHAR(64)    NOT NULL,
    quantity   INT            NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(12, 2) NOT NULL CHECK (unit_price >= 0)
);

CREATE INDEX idx_order_items_order_id ON order_items(order_id);
```

#buena-practica(title: "Expand & Contract para despliegues Zero-Downtime")[
  En microservicios desplegados con *rolling updates* en Kubernetes, la versión N y la versión N+1 conviven brevemente contra la misma base de datos. Nunca renombres ni borres una columna en una sola migración: aplica el patrón *Expand & Contract* (1. añadir columna nueva compatible -> 2. desplegar código que lee/escribe ambas -> 3. retirar columna antigua en una release posterior) y combina siempre `ddl-auto: validate` con Flyway.
]

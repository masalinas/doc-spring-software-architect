#import "../theme.typ": *

= Persistence and Transactions

Improper transaction management is one of the most frequent causes of performance degradation, database lock contention, and consistency bugs in Spring Boot microservices. Furthermore, the placement of `@Transactional` differs significantly between Layered and Hexagonal architectures.

== Golden Rules of `@Transactional` in Spring Boot 3.5

+ *Keep transaction boundaries short*: a database transaction must never span remote HTTP calls (`RestClient` / `WebClient`), long waits, or synchronous broker publishing.
+ *Mark reads with `readOnly = true`*: for queries, `@Transactional(readOnly = true)` disables Hibernate *dirty checking* (saving CPU and memory) and enables read-replica routing when using read/write `DataSource` configurations.
+ *Disable OSIV (`open-in-view: false`)*: Spring Boot enables `spring.jpa.open-in-view=true` by default, keeping the Hibernate session and JDBC connection open throughout HTTP response rendering. Always disable it in production microservices:

```yaml
spring:
  jpa:
    open-in-view: false
    hibernate:
      ddl-auto: validate   # NEVER update/create in production; delegate to Flyway
```

#why-it-matters[
  With `open-in-view: true`, a `@RestController` can trigger unexpected *lazy* SQL queries during JSON serialization, hiding *N+1* issues and holding HikariCP connections while streaming HTTP responses. With `open-in-view: false`, any accidental lazy access outside the persistence layer fails fast during development.
]

== Where to Place `@Transactional`: Layered vs. Hexagonal

=== In Layered Architecture (Horizontal or Vertical)

`@Transactional` lives on the `@Service` class, but whenever a method combines an external HTTP call (`inventory-service`) with PostgreSQL persistence, *scope the transaction narrowly* using `TransactionTemplate` (programmatic transactions) or a dedicated persistence component:

```java
@Service
class OrderService {

    private final InventoryGateway inventoryGateway;
    private final OrderRepository orderRepository;
    private final TransactionTemplate transactionTemplate;

    // 1. HTTP call OUTSIDE the JDBC transaction
    OrderResponse createOrder(CreateOrderRequest request) {
        inventoryGateway.reserveStock(request.items());

        // 2. Minimal, atomic JDBC transaction
        OrderEntity saved = transactionTemplate.execute(status -> {
            OrderEntity entity = mapToEntity(request);
            return orderRepository.save(entity);
        });
        return mapToResponse(saved);
    }
}
```

=== In Hexagonal Architecture (Keeping `domain/` and `application/` Pure)

To keep `application/service/CreateOrderService` free of Spring annotations (`@Transactional`), use one of two clean patterns:

+ *Pattern 1 — Transactional Decorator in `infrastructure/config`* (maximum purity): a lightweight infrastructure wrapper applies `@Transactional` (or `TransactionTemplate`) around the operation requiring atomicity (e.g., saving the order + writing the `outbox_events` row).
+ *Pattern 2 — Atomic Persistence Adapter*: the output port defines a coarse-grained operation encapsulating the transactional unit of work (e.g., `saveWithOutbox(Order, OrderCreatedEvent)`), annotated with `@Transactional` inside `OrderJpaAdapter`.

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

#anti-pattern(title: "Self-Invocation of @Transactional Methods")[
  Calling `this.saveInDb(...)` on another `@Transactional` method within the same class *bypasses Spring's proxy* and starts no transaction. Whenever you need a narrower transactional block inside the same class, inject `TransactionTemplate` or delegate to another bean.
]

== Spring Data JPA vs. Spring Data JDBC

In modern Java 21 microservices, defaulting to *Spring Data JPA (Hibernate)* is not always optimal.

#tabla-ref(
  columns: (24%, 38%, 38%),
  headers: ("Aspect", "Spring Data JPA (Hibernate)", "Spring Data JDBC"),
  rows: (
    ([*Mental model*], [Object graph, 1st-level cache, *dirty checking*, *lazy loading*.], [Pure DDD aggregates, no cache or *lazy loading*, explicit and predictable SQL.]),
    ([*`record` & immutability support*], [Limited (`@Entity` requires no-arg constructor and mutable fields).], [Excellent support for immutable objects and `record` with `@Table`.]),
    ([*N+1 risk*], [High unless `JOIN FETCH` or `@EntityGraph` is used.], [Very low (loads the full aggregate explicitly).]),
    ([*When to choose*], [Complex dynamic queries (`Specification`), rich relational graphs, teams deeply experienced with Hibernate.], [Microservices with well-bounded aggregates (like `order-service`), predictable SQL, and fast startup.]),
  )
)

== Versioned Schema Migrations with Flyway

The database schema is part of the microservice codebase and must evolve in an *immutable, versioned, and reproducible* way using *Flyway* (or Liquibase).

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

#best-practice(title: "Expand & Contract for Zero-Downtime Deployments")[
  During Kubernetes *rolling updates*, version N and version N+1 briefly share the same database. Never rename or drop a column in a single migration: follow *Expand & Contract* (1. add the new backward-compatible column -> 2. deploy code that reads/writes both -> 3. drop the old column in a later release) and always pair `ddl-auto: validate` with Flyway.
]

#import "../theme.typ": *

= Hexagonal Architecture (Ports and Adapters)

Introduced by Alistair Cockburn, *Hexagonal Architecture* (*Ports and Adapters*) solves the main Achilles' heel of layered architecture: *coupling business logic to infrastructure*. In a traditional layered service, business services end up transitively coupled to JPA, Hibernate, Spring Web, or HTTP clients. In Hexagonal Architecture, *all dependencies point inward*: the business core has zero knowledge of which database, web framework, or message broker exists on the outside.

#diagrama(
  "/diagrams/build/en/02-arquitectura-hexagonal.svg",
  caption: "Hexagonal Architecture in order-service: primary adapters invoke input ports and secondary adapters implement output ports (Dependency Inversion).",
  width: 98%,
)

== Philosophy and the Dependency Rule

The golden rule is absolute and automatically verifiable with *ArchUnit*:

- *`domain`*: zero framework dependencies (`org.springframework.*`, `jakarta.persistence.*`, Jackson). Standard Java 21 only.
- *`application`*: depends solely on `domain`. Defines use cases (input ports), output ports, and application orchestration services.
- *`infrastructure`*: depends on `application` and `domain`. This is where Spring Boot, `@RestController`, `@Entity`, Spring Data JPA, `RestClient`, Kafka, MapStruct, and `@Configuration` wiring classes live.

#why-it-matters[
  + *Technological longevity*: migrating from JPA to jOOQ, from RabbitMQ to Kafka, or upgrading major Spring versions does not touch a single line of business rules.
  + *Testing speed and purity*: 80% of critical logic is tested with pure JUnit 5 in milliseconds, without booting Spring's `ApplicationContext`.
  + *Explicit use cases*: every system operation is a first-class artifact (`CreateOrderUseCase`), preventing 1,500-line monolithic service classes.
]

== Complete Scaffolding for `order-service`

```text
com.acme.orderservice
├── OrderServiceApplication.java
├── domain/                                  # <-- 100% PURE JAVA (zero Spring/JPA)
│   ├── model/
│   │   ├── Order.java                       # Rich Entity (non-anemic) / Aggregate
│   │   ├── OrderItem.java                   # Value Object (record)
│   │   ├── OrderId.java                     # Typed Value Object (record)
│   │   ├── Money.java                       # Value Object (record with invariants)
│   │   └── OrderStatus.java                 # Enum with valid state transitions
│   ├── event/
│   │   └── OrderCreatedEvent.java           # Domain event (record)
│   └── exception/
│       ├── DomainException.java             # Sealed or abstract base
│       ├── InvalidOrderStateException.java
│       └── InsufficientStockException.java
├── application/                             # <-- ORCHESTRATION & CONTRACTS
│   ├── port/
│   │   ├── in/                              # Primary Ports (Driving)
│   │   │   ├── CreateOrderUseCase.java      # Use Case interface
│   │   │   ├── CreateOrderCommand.java      # Immutable command (record)
│   │   │   └── GetOrderQuery.java           # Lightweight CQRS read separation
│   │   └── out/                             # Secondary Ports (Driven)
│   │       ├── OrderRepositoryPort.java     # Persistence port interface
│   │       ├── InventoryClientPort.java     # Inventory reservation port
│   │       └── OrderEventPublisherPort.java # Event publishing port
│   └── service/
│       ├── CreateOrderService.java          # Implements CreateOrderUseCase
│       └── GetOrderService.java             # Implements GetOrderQuery
└── infrastructure/                          # <-- ALL SPRING BOOT LIVES HERE
    ├── adapter/
    │   ├── in/                              # Primary Adapters
    │   │   ├── rest/
    │   │   │   ├── OrderRestController.java # @RestController
    │   │   │   ├── dto/
    │   │   │   │   ├── CreateOrderHttpRequest.java   # record (@Valid)
    │   │   │   │   └── OrderHttpResponse.java        # record
    │   │   │   ├── mapper/OrderRestMapper.java       # @Mapper MapStruct
    │   │   │   └── GlobalExceptionHandler.java       # @RestControllerAdvice
    │   │   └── messaging/
    │   │       └── PaymentEventListener.java         # @KafkaListener
    │   └── out/                             # Secondary Adapters
    │       ├── persistence/
    │       │   ├── OrderJpaAdapter.java     # Implements OrderRepositoryPort
    │       │   ├── SpringDataOrderRepo.java # extends JpaRepository
    │       │   ├── OrderJpaEntity.java      # @Entity (separate from domain)
    │       │   ├── OrderItemJpaEntity.java  # @Entity
    │       │   └── OrderPersistenceMapper.java # @Mapper MapStruct
    │       ├── inventory/
    │       │   └── InventoryRestAdapter.java # RestClient -> InventoryClientPort
    │       └── messaging/
    │           └── OutboxOrderEventAdapter.java # Implements OrderEventPublisherPort
    └── config/
        ├── OrderUseCaseConfig.java          # @Configuration: wires pure beans
        └── InventoryClientConfig.java       # @Configuration: RestClient + Resilience
```

== Mission of Every Artifact in Hexagonal Architecture

#tabla-ref(
  columns: (22%, 18%, 60%),
  headers: ("Artifact", "Location", "Exact Mission and Design Rules"),
  rows: (
    ([*Rich Entity / Aggregate*], [`domain/model`], [Models concepts with identity and lifecycle (`Order`). Encapsulates private state and exposes *behavioral methods* (`confirm()`, `cancel()`, `addItem()`) that enforce invariants. No blind public setters.]),
    ([*Value Object*], [`domain/model`], [Immutable concept defined solely by its attributes, with no identity (`Money`, `OrderId`, `OrderItem`). Implemented in Java 21 as a `record` with a compact constructor enforcing invariants.]),
    ([*Domain Event*], [`domain/event`], [Immutable fact that occurred in the business (`OrderCreatedEvent`), named in past tense as a `record`.]),
    ([*Input Port (Use Case / Query)*], [`application/port/in`], [Interface expressing *what the application can do* from a business standpoint (`CreateOrderUseCase`). Uses immutable commands/queries (`record`).]),
    ([*Application Service*], [`application/service`], [Implements one or more input ports. Coordinates calls to output ports and delegates business rules to the domain. *Contains no complex domain rules and no HTTP/SQL details*.]),
    ([*Output Port*], [`application/port/out`], [Interface defined *by and for the core* (`OrderRepositoryPort`, `InventoryClientPort`). Declares what the application needs from the outside using domain types—never `@Entity` or HTTP DTOs.]),
    ([*Primary Adapter*], [`infrastructure/adapter/in`], [Translates an external protocol (HTTP REST, gRPC, Kafka, CLI, Scheduler) into an Input Port call and maps the result back to the protocol.]),
    ([*Secondary Adapter*], [`infrastructure/adapter/out`], [Implements an Output Port using a concrete technology (JPA/PostgreSQL, `RestClient`, Kafka/Outbox). Translates between domain models and infrastructure models.]),
    ([*Wiring Config*], [`infrastructure/config`], [Spring Boot `@Configuration` classes that instantiate application services as `@Bean`s, avoiding polluting `application/` with `@Service`.]),
  )
)

== Domain Models: `record` vs. Rich (Non-Anemic) Models

One of the most common mistakes when implementing Hexagonal Architecture in Java 21 is falling into either extreme: building an *anemic domain model* (data bags full of getters/setters while procedural services hold all the logic) or forcing *everything* to be a `record`.

=== When to Use `record` in Hexagonal Architecture

Java 21 `record` types are ideal for *immutable artifacts without a mutable lifecycle*:
- *Value Objects*: `Money`, `OrderId`, `OrderItem`, `CustomerId`.
- *Commands and Queries*: `CreateOrderCommand`, `GetOrderQuery`.
- *Domain Events*: `OrderCreatedEvent`.
- *Adapter DTOs*: `CreateOrderHttpRequest`, `OrderHttpResponse`.

```java
// domain/model/Money.java — Immutable Value Object with compact constructor invariants
public record Money(BigDecimal amount, String currency) {

    public static final Money ZERO_EUR = new Money(BigDecimal.ZERO, "EUR");

    public Money {
        Objects.requireNonNull(amount, "Amount must not be null");
        Objects.requireNonNull(currency, "Currency must not be null");
        if (amount.compareTo(BigDecimal.ZERO) < 0) {
            throw new IllegalArgumentException("Amount must not be negative");
        }
        amount = amount.setScale(2, RoundingMode.HALF_UP);
    }

    public Money add(Money other) {
        if (!this.currency.equals(other.currency)) {
            throw new IllegalArgumentException("Cannot add amounts in different currencies");
        }
        return new Money(this.amount.add(other.amount), this.currency);
    }

    public Money multiply(int factor) {
        return new Money(this.amount.multiply(BigDecimal.valueOf(factor)), this.currency);
    }
}
```

=== When to Use Rich (Non-Anemic) Models

When a concept has *persistent identity, evolving state, and transition rules* (like the `Order` aggregate), use a *standard Java class rich in behavior*, with static factory methods (`create`, `reconstitute`) and no public setters:

```java
// domain/model/Order.java — Rich Entity (zero Spring or JPA annotations)
public class Order {

    private final OrderId id;
    private final UUID customerId;
    private final List<OrderItem> items;
    private final Money totalAmount;
    private OrderStatus status;
    private final Instant createdAt;

    private Order(OrderId id, UUID customerId, List<OrderItem> items,
                  OrderStatus status, Instant createdAt) {
        if (items == null || items.isEmpty()) {
            throw new IllegalArgumentException("An order must contain at least one line item");
        }
        this.id = Objects.requireNonNull(id);
        this.customerId = Objects.requireNonNull(customerId);
        this.items = List.copyOf(items); // Defensive immutability
        this.totalAmount = items.stream()
            .map(OrderItem::subtotal)
            .reduce(Money.ZERO_EUR, Money::add);
        this.status = Objects.requireNonNull(status);
        this.createdAt = Objects.requireNonNull(createdAt);
    }

    public static Order create(UUID customerId, List<OrderItem> items, Instant now) {
        return new Order(OrderId.generate(), customerId, items, OrderStatus.PENDING, now);
    }

    public static Order reconstitute(OrderId id, UUID customerId, List<OrderItem> items,
                                     OrderStatus status, Instant createdAt) {
        return new Order(id, customerId, items, status, createdAt);
    }

    public void confirm() {
        if (this.status != OrderStatus.PENDING) {
            throw new InvalidOrderStateException(
                "Only PENDING orders can be confirmed; current state: " + status);
        }
        this.status = OrderStatus.CONFIRMED;
    }

    public void cancel(String reason) {
        if (this.status == OrderStatus.SHIPPED || this.status == OrderStatus.CANCELLED) {
            throw new InvalidOrderStateException("Cannot cancel order in state: " + status);
        }
        this.status = OrderStatus.CANCELLED;
    }

    // Read-only getters, never blind public setters
    public OrderId getId() { return id; }
    public UUID getCustomerId() { return customerId; }
    public List<OrderItem> getItems() { return items; }
    public Money getTotalAmount() { return totalAmount; }
    public OrderStatus getStatus() { return status; }
    public Instant getCreatedAt() { return createdAt; }
}
```

#best-practice(title: "Separate create() from reconstitute()")[
  `Order.create(...)` enforces all creation rules for a brand-new order (initial `PENDING` state, `OrderId` generation), whereas `Order.reconstitute(...)` allows the persistence adapter to rebuild a historical order from PostgreSQL without re-triggering side effects or altering original timestamps.
]

== Use Cases, Ports, and Adapters in Action

=== Input/Output Ports and Application Service (Framework-Free)

```java
// application/port/in/CreateOrderUseCase.java
public interface CreateOrderUseCase {
    Order execute(CreateOrderCommand command);
}

// application/port/in/CreateOrderCommand.java
public record CreateOrderCommand(UUID customerId, List<OrderItem> items) {}

// application/port/out/OrderRepositoryPort.java
public interface OrderRepositoryPort {
    Order save(Order order);
    Optional<Order> findById(OrderId id);
}

// application/port/out/InventoryClientPort.java
public interface InventoryClientPort {
    void reserveStock(OrderId orderId, List<OrderItem> items);
}

// application/service/CreateOrderService.java — NO @Service or @Transactional
public class CreateOrderService implements CreateOrderUseCase {

    private final OrderRepositoryPort orderRepository;
    private final InventoryClientPort inventoryClient;
    private final OrderEventPublisherPort eventPublisher;
    private final Clock clock;

    public CreateOrderService(OrderRepositoryPort orderRepository,
                              InventoryClientPort inventoryClient,
                              OrderEventPublisherPort eventPublisher,
                              Clock clock) {
        this.orderRepository = orderRepository;
        this.inventoryClient = inventoryClient;
        this.eventPublisher = eventPublisher;
        this.clock = clock;
    }

    @Override
    public Order execute(CreateOrderCommand command) {
        Order order = Order.create(command.customerId(), command.items(), clock.instant());
        inventoryClient.reserveStock(order.getId(), order.getItems());
        order.confirm();
        Order saved = orderRepository.save(order);
        eventPublisher.publish(OrderCreatedEvent.from(saved));
        return saved;
    }
}
```

=== Clean Wiring with Spring Boot (`@Configuration`)

To keep `application/` and `domain/` completely free of Spring annotations, bean wiring is declared explicitly inside `infrastructure/config/`:

```java
// infrastructure/config/OrderUseCaseConfig.java
@Configuration(proxyBeanMethods = false)
public class OrderUseCaseConfig {

    @Bean
    CreateOrderUseCase createOrderUseCase(
            OrderRepositoryPort orderRepository,
            InventoryClientPort inventoryClient,
            OrderEventPublisherPort eventPublisher,
            Clock clock) {
        return new CreateOrderService(orderRepository, inventoryClient, eventPublisher, clock);
    }
}
```

#architecture-note(title: "Strict Purity vs. Pragmatic Hexagonal with Spring")[
  Some teams annotate `CreateOrderService` with a custom framework-free `@UseCase` annotation (registered via `@ComponentScan(includeFilters = ...)`), or directly with `@Service` when Spring is a permanent stack commitment. *Both approaches are acceptable as long as `domain/` remains 100% free of Spring and JPA*. Explicit `@Bean` wiring in `infrastructure/config` remains the cleanest reference standard.
]

#anti-pattern(title: "Fake Hexagonal Architecture (Anemic + JPA in Domain)")[
  Renaming `controller/` to `adapter/in/` and `repository/` to `adapter/out/` while keeping JPA `@Entity` annotations inside `domain/model/` *is not Hexagonal Architecture*: it is layered architecture disguised with extra packages and extra overhead without any of its isolation benefits.
]

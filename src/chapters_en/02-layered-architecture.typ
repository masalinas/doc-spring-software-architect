#import "../theme.typ": *

= Layered Architecture: Horizontal vs. Vertical

Layered architecture is the most widely adopted style in the Spring Boot ecosystem due to its low initial friction and natural alignment with Spring stereotypes. However, there is a critical structural decision many teams overlook at project inception: *organizing packages by technical layer (Horizontal)* versus *organizing them by business capability (Vertical / Vertical Slice)*.

#diagrama(
  "/diagrams/build/en/01-capas-horizontal-vs-vertical.svg",
  caption: "Structural comparison between Horizontal Layered (package-by-layer) and Vertical Layered (package-by-feature) architecture in order-service.",
  width: 98%,
)

== When to Choose Horizontal vs. Vertical Layered

=== When to Use Horizontal Layered (`package-by-layer`)

Horizontal organization groups classes by their technical role (`controller/`, `service/`, `repository/`, `entity/`, `dto/`). It is appropriate only when:

- The microservice is *small and tightly cohesive* around a single aggregate or resource (1 to 3 entities, fewer than ~25 classes).
- Logic is primarily *CRUD*, a lightweight BFF (*Backend for Frontend*), or an adapter service without complex business rules.
- The team is small (1–3 engineers) and immediate familiarity is the top priority.

#anti-pattern(title: "Keeping Horizontal Layered as the Service Grows")[
  Once a microservice grows beyond 4–5 business capabilities, `service/` turns into a dumping ground of 20 `public` classes injecting one another. Every feature change forces edits across 5 separate packages (*Shotgun Surgery*), and restricting visibility with `package-private` becomes impossible because everything must be `public` to cross layer packages.
]

=== When to Use Vertical Layered (`package-by-feature` / Vertical Slice)

Vertical organization groups all artifacts belonging to the same feature or subdomain inside a single package (`orders/`, `payments/`, `shipping/`), while preserving *logical* layers inside each slice (controller -> service -> repository). It is the superior choice for most layered microservices when:

- The microservice handles *multiple business capabilities* or several related aggregates.
- You want *high cohesion per use case*: everything required to understand or modify `orders` lives in one directory.
- You want *real Java encapsulation*: `OrderService` and `OrderRepository` can be declared `package-private`, preventing `payments` from directly querying `orders` tables or repositories.
- You anticipate *future evolution*: extracting a vertical slice into an independent microservice or promoting it to Hexagonal Architecture is dramatically simpler than untangling horizontal layers.

#best-practice(title: "Default to Vertical over Horizontal")[
  Even when choosing layered architecture for pragmatism, *Vertical Layered delivers stronger encapsulation without adding conceptual overhead*. Combined with *Spring Modulith*, you can formally verify vertical package boundaries at test time.
]

== Complete Scaffolding for `order-service`

=== Variant A: Horizontal Scaffolding (`package-by-layer`)

```text
com.acme.orderservice
├── OrderServiceApplication.java
├── config/
│   ├── InventoryClientConfig.java       # @Configuration: RestClient bean
│   └── ClockConfig.java                 # @Configuration: UTC Clock bean
├── controller/
│   ├── OrderController.java             # @RestController (public)
│   └── GlobalExceptionHandler.java      # @RestControllerAdvice (ProblemDetail)
├── dto/
│   ├── CreateOrderRequest.java          # record with @Valid
│   └── OrderResponse.java               # output record
├── service/
│   ├── OrderService.java                # Interface (optional if single impl)
│   ├── OrderServiceImpl.java            # @Service + @Transactional
│   └── AbstractOrderValidator.java      # Abstract class (Template Method)
├── repository/
│   └── OrderRepository.java             # interface extends JpaRepository
├── entity/
│   ├── AuditableEntity.java             # @MappedSuperclass (abstract class)
│   ├── OrderEntity.java                 # JPA @Entity
│   └── OrderItemEntity.java             # JPA @Entity
├── client/
│   └── InventoryRestClient.java         # @Component: external HTTP call
└── exception/
    ├── OrderNotFoundException.java      # Business exception
    └── InsufficientStockException.java
```

=== Variant B: Vertical Scaffolding (`package-by-feature`)

```text
com.acme.orderservice
├── OrderServiceApplication.java
├── order/                               # <-- Primary Vertical Slice
│   ├── OrderController.java             # public @RestController
│   ├── CreateOrderRequest.java          # package-private record
│   ├── OrderResponse.java               # package-private record
│   ├── OrderService.java                # package-private @Service
│   ├── OrderRepository.java             # package-private JpaRepository
│   ├── OrderEntity.java                 # package-private @Entity
│   ├── OrderItemEntity.java             # package-private @Entity
│   ├── OrderMapper.java                 # package-private @Mapper (MapStruct)
│   └── OrderNotFoundException.java      # public (if handled by global Advice)
├── inventory/                           # <-- Inventory integration slice
│   ├── InventoryGateway.java            # public interface (internal contract)
│   ├── InventoryRestClient.java         # package-private @Component
│   └── StockReservationDto.java         # package-private record
└── shared/                              # <-- Cross-cutting infrastructure only
    ├── api/GlobalExceptionHandler.java  # @RestControllerAdvice
    ├── persistence/AuditableEntity.java # @MappedSuperclass
    └── config/ClockConfig.java          # @Configuration
```

#why-it-matters[
  Notice how in the vertical variant, `OrderRepository` and `OrderEntity` are *package-private*. No other slice (`inventory`, `billing`, etc.) can directly query order tables. If another slice needs order data, it must go through the module's explicit public interface. This eliminates hidden coupling at Java compile time.
]

== Artifact Catalog: Classes, Interfaces, and Abstract Classes

A frequent question among architects is *which Java construct belongs in each layer and how it integrates with Spring Boot 3.5*. The table below summarizes the complete taxonomy:

#tabla-ref(
  columns: (20%, 16%, 32%, 32%),
  headers: ("Artifact", "Java Type", "Mission", "Spring Boot 3.5 Integration"),
  rows: (
    ([*Controller*], [`class`], [Receives HTTP requests, validates DTO syntax, delegates to service, returns `ResponseEntity` + HTTP status codes.], [`@RestController`, `@RequestMapping`, `@Valid`. Registered in `DispatcherServlet`.]),
    ([*DTO Request / Response*], [`record`], [Immutable JSON input/output contract isolated from internal models.], [Automatic Jackson serialization/deserialization; Jakarta Bean Validation.]),
    ([*Service (Contract)*], [`interface`], [Defines the business contract *only when multiple implementations exist* or when exposed across slices.], [Spring injects by interface type; disambiguate multiple impls with `@Qualifier` or `@Primary`.]),
    ([*Service (Impl)*], [`class`], [Orchestrates business rules, transactions, repository calls, and external clients.], [`@Service`, `@Transactional`. Spring creates a CGLIB/JDK proxy for AOP and transactions.]),
    ([*Base / Template*], [`abstract class`], [Shares common behavior or implements *Template Method* (e.g., validators, JPA auditing).], [`@MappedSuperclass` in persistence; do *not* annotate an abstract class directly with `@Service`.]),
    ([*Repository*], [`interface`], [Defines data access operations over persistence entities.], [`extends JpaRepository<OrderEntity, UUID>`. Spring Data generates the proxy dynamically and translates SQL exceptions to `DataAccessException`.]),
    ([*Entity*], [`class`], [Represents DB rows/relations. Requires a no-arg constructor for JPA.], [`@Entity`, `@Table`. Managed by Hibernate/EntityManager, *not* a Spring bean.]),
    ([*External Client*], [`class` / `interface`], [Encapsulates HTTP calls to downstream microservices (`inventory-service`).], [`@Component` using `RestClient`, or declarative `@HttpExchange` interface.]),
    ([*Exception Handler*], [`class`], [Centralizes exception translation to RFC 9457 `ProblemDetail` responses.], [`@RestControllerAdvice` + `@ExceptionHandler`. Intercepts all controllers.]),
    ([*Config*], [`class`], [Declares third-party beans or programmatic configuration (`RestClient`, `Clock`).], [`@Configuration(proxyBeanMethods = false)` + `@Bean`.]),
  )
)

#architecture-note(title: "When to Create *Service + *ServiceImpl Interfaces in Layered Architecture?")[
  Mechanically creating `OrderService` + `OrderServiceImpl` when only one implementation exists is an outdated habit from Spring 2.x (JDK dynamic proxies). Since Spring Boot 2.x/3.x, Spring uses CGLIB proxies by default: *a concrete `OrderService` class annotated with `@Service` works seamlessly with `@Transactional`, `@Async`, and Mockito*. Introduce an interface only when: (1) multiple strategies/implementations exist (e.g., `PaymentStrategy`), or (2) you expose a public contract from a vertical slice while keeping its implementation `package-private`.
]

== Java 21 + Spring Boot 3.5 Code Examples (Vertical Layered)

=== Abstract Auditing Base Class (`@MappedSuperclass`)

A clean, legitimate use of an *abstract class* in layered architecture is centralizing persistence audit metadata:

```java
@MappedSuperclass
@EntityListeners(AuditingEntityListener.class)
public abstract class AuditableEntity {

    @CreatedDate
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @LastModifiedDate
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    public Instant getCreatedAt() { return createdAt; }
    public Instant getUpdatedAt() { return updatedAt; }
}
```

=== Controller, DTOs (`record`), and Service (`package-private`)

```java
// order/CreateOrderRequest.java (package-private)
record CreateOrderRequest(
    @NotNull UUID customerId,
    @NotEmpty List<@Valid OrderLineRequest> items
) {
    record OrderLineRequest(
        @NotBlank String sku,
        @Positive int quantity,
        @NotNull @Positive BigDecimal unitPrice
    ) {}
}

// order/OrderController.java (public)
@RestController
@RequestMapping("/api/v1/orders")
public class OrderController {

    private final OrderService orderService;

    OrderController(OrderService orderService) {
        this.orderService = orderService;
    }

    @PostMapping
    ResponseEntity<OrderResponse> create(@Valid @RequestBody CreateOrderRequest request) {
        OrderResponse created = orderService.createOrder(request);
        URI location = URI.create("/api/v1/orders/" + created.id());
        return ResponseEntity.created(location).body(created);
    }
}

// order/OrderService.java (package-private)
@Service
class OrderService {

    private final OrderRepository orderRepository;
    private final InventoryGateway inventoryGateway;
    private final OrderMapper orderMapper;

    OrderService(OrderRepository orderRepository,
                 InventoryGateway inventoryGateway,
                 OrderMapper orderMapper) {
        this.orderRepository = orderRepository;
        this.inventoryGateway = inventoryGateway;
        this.orderMapper = orderMapper;
    }

    @Transactional
    OrderResponse createOrder(CreateOrderRequest request) {
        // 1. Stock reservation against inventory-service
        inventoryGateway.reserveStock(request.items());

        // 2. Entity construction and persistence
        OrderEntity entity = orderMapper.toEntity(request);
        entity.calculateTotal();
        OrderEntity saved = orderRepository.save(entity);

        return orderMapper.toResponse(saved);
    }
}
```

#anti-pattern(title: "Holding a Database Transaction Open Across HTTP Calls")[
  In the naive example above, `inventoryGateway.reserveStock(...)` runs inside `@Transactional`. Under high production load, *this is a severe risk*: if `inventory-service` takes 3 seconds to respond, the HikariCP database connection remains checked out for 3 seconds, potentially exhausting the entire connection pool. Chapter 6 shows how to scope transactions strictly to database operations or use `TransactionTemplate`.
]

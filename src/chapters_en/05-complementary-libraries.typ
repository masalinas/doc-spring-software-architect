#import "../theme.typ": *

= Complementary Libraries by Architecture

In Java Spring Boot projects, two libraries almost always come up during architectural review: *Lombok* (boilerplate reduction) and *MapStruct* (type-safe model mapping). Their actual value differs dramatically between Layered and Hexagonal architectures—and even more so since Java 21 `record` types arrived.

== Lombok in the Java 21 Era

Lombok generates code at compile time via *annotation processing* (`@Getter`, `@RequiredArgsConstructor`, `@Builder`, `@Slf4j`). With Java 21, its necessity has shrunk considerably, and misusing it introduces real defects.

=== When Lombok Adds Value

- `@Slf4j`: avoids declaring `private static final Logger log = LoggerFactory.getLogger(...)` in adapters, controllers, and services.
- `@RequiredArgsConstructor`: eliminates repetitive constructor boilerplate in services/adapters with 3–5 `private final` dependencies (though modern IDEs also generate constructors instantly).
- `@Builder`: useful for DTOs with many optional fields or test fixture builders.

=== When Lombok Must NOT Be Used

#anti-pattern(title: "Never Use @Data on JPA Entities (@Entity)")[
  `@Data` generates `equals()`, `hashCode()`, and `toString()` using *every field*:
  + Mutable `equals`/`hashCode` breaks `Set`/`Map` membership when Hibernate assigns the `@Id` after `persist()`.
  + `toString()` triggers *LAZY* `@OneToMany` / `@ManyToOne` associations, causing `LazyInitializationException` or *N+1* query storms whenever an entity is logged.
  On JPA entities, use only `@Getter`, `@Setter` (where needed), and an explicit Hibernate-safe `equals`/`hashCode` implementation.
]

#best-practice(title: "Java 21 record Replaces @Value / @Data for DTOs and Value Objects")[
  For DTOs (`CreateOrderRequest`), Commands (`CreateOrderCommand`), Events (`OrderCreatedEvent`), and Value Objects (`Money`), always use native *Java 21 `record`* types rather than Lombok's `@Value`. They are part of the language standard, require zero IDE plugins, and guarantee true immutability.
]

#architecture-note(title: "Lombok Inside Hexagonal Domain Modules")[
  In *strict Hexagonal Architecture*, avoid Lombok inside `domain/`: Value Objects are native `record` types and rich entities (`Order`) expose intentional business methods rather than blanket getters/setters. This keeps `domain/` free of even compile-time third-party dependencies. Inside `infrastructure/`, `@Slf4j` or `@RequiredArgsConstructor` are completely fine.
]

== MapStruct: Safe, Reflection-Free Mapping

Unlike runtime reflection-based mappers (such as ModelMapper or Dozer), *MapStruct* generates plain Java implementations at compile time (`*MapperImpl`).

#why-it-matters[
  + *Native performance*: generated code consists of direct `new` calls and getters/setters, with zero runtime reflection overhead.
  + *Compile-time safety*: if you rename a field in `Order` or `OrderJpaEntity` and forget to update the mapping, *the Maven/Gradle build fails* (with `unmappedTargetPolicy = ReportingPolicy.ERROR`), preventing silent production bugs.
  + *First-class `record` and Spring support*: supports Java 21 `record` natively and constructor injection via `componentModel = MappingConstants.ComponentModel.SPRING`.
]

=== Example in `order-service` (Hexagonal REST Adapter)

```java
// infrastructure/adapter/in/rest/mapper/OrderRestMapper.java
@Mapper(
    componentModel = MappingConstants.ComponentModel.SPRING,
    unmappedTargetPolicy = ReportingPolicy.ERROR
)
public interface OrderRestMapper {

    CreateOrderCommand toCommand(CreateOrderHttpRequest request);

    @Mapping(target = "unitPrice", expression = "java(new Money(item.unitPrice(), \"EUR\"))")
    OrderItem toDomainItem(CreateOrderHttpRequest.OrderLineRequest item);

    @Mapping(target = "id", source = "id.value")
    @Mapping(target = "totalAmount", source = "totalAmount.amount")
    @Mapping(target = "currency", source = "totalAmount.currency")
    @Mapping(target = "status", expression = "java(order.getStatus().name())")
    OrderHttpResponse toResponse(Order order);
}
```

=== Example in `order-service` (Persistence Adapter -> Rich Domain)

When the target is a *Rich Entity* (`Order`) without public setters and with a `Order.reconstitute(...)` factory method, use a `default` method inside the MapStruct interface to keep the domain model untouched:

```java
// infrastructure/adapter/out/persistence/OrderPersistenceMapper.java
@Mapper(componentModel = MappingConstants.ComponentModel.SPRING)
public interface OrderPersistenceMapper {

    default Order toDomain(OrderJpaEntity entity) {
        List<OrderItem> items = entity.getItems().stream()
            .map(i -> new OrderItem(
                i.getSku(), i.getQuantity(), new Money(i.getUnitPrice(), entity.getCurrency())))
            .toList();
        return Order.reconstitute(
            new OrderId(entity.getId()),
            entity.getCustomerId(),
            items,
            OrderStatus.valueOf(entity.getStatus()),
            entity.getCreatedAt()
        );
    }

    OrderJpaEntity toEntity(Order order); // implemented with helper or explicit @Mapping
}
```

#best-practice(title: "Annotation Processor Order in Maven/Gradle")[
  When combining Lombok and MapStruct in the same module, always declare `lombok`, `lombok-mapstruct-binding`, and `mapstruct-processor` in `annotationProcessorPaths` of `maven-compiler-plugin` (or `annotationProcessor` in Gradle). Without `lombok-mapstruct-binding`, MapStruct will not see Lombok-generated getters.
]

== Adoption Matrix by Architecture

#tabla-ref(
  columns: (24%, 25%, 25%, 26%),
  headers: ("Library / Feature", "Horizontal Layered", "Vertical Layered", "Hexagonal"),
  rows: (
    ([*Java 21 `record`*], [Request/Response DTOs], [Request/Response DTOs], [Value Objects, Commands, Events, DTOs]),
    ([*MapStruct*], [Optional (recommended if > 5 DTOs)], [Recommended inside each slice (`package-private`)], [*Strongly recommended* in `infrastructure/adapter` (REST & Persistence)]),
    ([*Lombok*], [`@Slf4j`, `@RequiredArgsConstructor` (avoid `@Data` on JPA)], [`@Slf4j`, `@RequiredArgsConstructor`], [Only in `infrastructure/`; *avoid in `domain/`*]),
  )
)

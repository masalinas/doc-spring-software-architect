#import "../theme.typ": *

= Cross-Cutting Principles and Best Practices

Before debating whether a microservice should use horizontal layered, vertical layered, or hexagonal architecture, there is a set of *non-negotiable engineering principles* that govern the maintainability, testability, and resilience of any service built with *Spring Boot 3.5* and *Java 21 LTS*. No architecture can rescue a service that violates these fundamentals.

== Constructor Dependency Injection and Immutability

In modern Spring Boot, mandatory dependencies of any bean should be declared as `private final` fields and injected exclusively through the constructor. Since Spring 4.3, when a class has a single constructor, `@Autowired` is unnecessary.

```java
@Service
public class OrderPricingService {

    private final DiscountPolicy discountPolicy;
    private final TaxCalculator taxCalculator;

    public OrderPricingService(DiscountPolicy discountPolicy,
                               TaxCalculator taxCalculator) {
        this.discountPolicy = discountPolicy;
        this.taxCalculator = taxCalculator;
    }
}
```

#why-it-matters[
  + *Immutability and thread safety*: `final` fields guarantee safe publication across threads (especially relevant with *Virtual Threads*).
  + *Container-free testability*: you can instantiate the class with `new OrderPricingService(mock1, mock2)` in milliseconds without reflection or `@SpringBootTest`.
  + *Early detection of poor design*: a constructor with 8–10 parameters immediately exposes a violation of the Single Responsibility Principle (SRP).
  + *Cycle prevention*: constructor injection fails fast at startup (`BeanCurrentlyInCreationException`) if a circular dependency exists, preventing latent production failures.
]

#anti-pattern(title: "Field Injection with @Autowired")[
  Annotating private fields with `@Autowired` hides the dependency graph, prevents `final` fields, forces reflection in unit tests, and masks "God classes" with dozens of collaborators. It should be explicitly banned via *ArchUnit* rules (Chapter 11).
]

== Strict Model Separation: Transport, Domain, and Persistence

One of the most expensive mistakes in Spring Boot microservices is reusing the JPA entity (`@Entity`) directly as the JSON payload in a `@RestController`.

#tabla-ref(
  columns: (22%, 28%, 50%),
  headers: ("Model Type", "Recommended Representation", "Responsibility and Reason to Change"),
  rows: (
    ([*DTO / API Contract*], [Immutable `record` in Web layer], [Represents the external contract (JSON/OpenAPI). Changes when the public API evolves.]),
    ([*Domain Model*], [Rich class or `record` (Value Object)], [Encapsulates invariants and business rules. Changes when business rules change.]),
    ([*Persistence Entity*], [`@Entity` (JPA) or `@Table` (JDBC)], [Maps SQL tables, columns, indexes, and relations. Changes when the DB schema evolves.]),
  )
)

#why-it-matters[
  Exposing an `@Entity` directly on the API couples the external contract to table columns, opens *Mass Assignment* vulnerabilities (a malicious client injecting fields like `status=PAID` or `discount=100`), triggers `LazyInitializationException` during Jackson serialization outside transactions, and causes accidental *N+1* queries.
]

== Typed, Externalized Configuration and Fail-Fast Validation

Spring Boot 3.5 favors `@ConfigurationProperties` bound to Java `record` types combined with Bean Validation (`@Validated`), instead of scattering `@Value("${...}")` annotations across the codebase.

```java
@Validated
@ConfigurationProperties(prefix = "orders.inventory")
public record InventoryClientProperties(
    @NotBlank String baseUrl,
    @NotNull Duration connectTimeout,
    @NotNull Duration readTimeout
) {}
```

#best-practice(title: "Fail-Fast at Startup")[
  Registering `@ConfigurationPropertiesScan` and annotating property records with `@Validated` guarantees that if an environment variable is missing or a timeout is invalid in Kubernetes, the container fails immediately on startup instead of throwing a `NullPointerException` half an hour later under live traffic.
]

== Boundary Validation vs. Defensive Domain Invariants

Validation operates at two distinct levels that should never be conflated:

+ *Syntactic validation (Boundary / Transport)*: executed in the controller with `@Valid` on the input DTO (`@NotBlank`, `@Positive`, `@NotEmpty`, `@Size`). Rejects malformed requests with HTTP `400 Bad Request` before reaching business logic.
+ *Semantic validation / Invariants (Domain)*: enforces business rules ("a cancelled order cannot be confirmed", "total amount cannot exceed the customer's credit limit"). Lives inside the domain or business service, never in Jackson annotations or controller Bean Validation.

== Explicit Contracts for Time, Money, and Identifiers

#best-practice(title: "Explicit Types over Primitives (Avoid Primitive Obsession)")[
  - *Money*: always use `BigDecimal` (or a `Money(BigDecimal amount, Currency currency)` Value Object), never `double` or `float` due to binary floating-point rounding errors.
  - *Dates and time*: use `Instant` (UTC) in persistence and events, `OffsetDateTime` in REST APIs (ISO-8601), and inject `java.time.Clock` as a Spring bean so any time-dependent logic is 100% deterministic in tests.
  - *Identifiers*: prefer `UUID` (or time-ordered UUIDv7) over sequential `Long` IDs exposed in public APIs to avoid resource enumeration and support distributed generation.
]

== Principle of Least Visibility (Package-Private)

Marking every Java class `public` out of habit destroys modular encapsulation. In Spring Boot 3.5, beans (`@Service`, `@Repository`, `@Component`, `@Configuration`) and `@Bean` methods *do not need to be `public`* unless referenced from other packages. Defaulting to *package-private* visibility allows a vertical slice or adapter to expose only its public contract while hiding internal implementation details from the rest of the microservice.

== Summary of Cross-Cutting Rules

#tabla-ref(
  columns: (30%, 35%, 35%),
  headers: ("Principle", "Recommended Practice", "Consequence of Ignoring It"),
  rows: (
    ([Dependency injection], [Constructor + `private final`], [Slow tests, hidden dependencies, cycles]),
    ([Separated models], [DTO `record` ≠ Domain ≠ `@Entity`], [Mass Assignment, `LazyInitializationException`, API-DB coupling]),
    ([Configuration], [`@ConfigurationProperties` + `record` + `@Validated`], [Runtime failures from missing properties]),
    ([Time and Money], [`Clock`, `Instant`, `BigDecimal` / `Money`], [Flaky tests, financial rounding bugs]),
    ([Visibility], [`package-private` by default], [Accidental coupling across internal modules]),
    ([HTTP errors], [RFC 9457 `ProblemDetail` + `@RestControllerAdvice`], [Inconsistent error payloads and leaked stack traces]),
  )
)

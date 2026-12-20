#import "../theme.typ": *

= Testing Strategy and Architecture Governance

A clean architecture without automated tests backing it inevitably erodes within months under delivery pressure. This final chapter closes the loop by showing how the testing pyramid shifts between Layered and Hexagonal architectures, how to run realistic integration tests with *Testcontainers*, and how to turn the architectural rules in this guide into *executable CI tests with ArchUnit*.

== Testing Pyramid by Architecture

#tabla-ref(
  columns: (22%, 38%, 40%),
  headers: ("Test Level", "Layered (Horizontal / Vertical)", "Hexagonal (Ports & Adapters)"),
  rows: (
    ([*Pure Unit Tests (JUnit 5, no Spring)*], [Test `OrderService` logic while mocking `OrderRepository` and `InventoryGateway`.], [Test `Order`, `Money` (zero mocks), and `CreateOrderService` with *fakes* or port mocks in < 50 ms.]),
    ([*Spring Test Slices (`@WebMvcTest`, `@DataJpaTest`)*], [Verify JSON serialization, `@Valid`, `ProblemDetail`, and JPA queries in the slice.], [Test each adapter in isolation: `OrderRestController` and `OrderJpaAdapter`.]),
    ([*Integration Tests with Testcontainers*], [Boots real PostgreSQL + WireMock for `inventory-service` verifying end-to-end flows.], [Verifies full wiring (`OrderUseCaseConfig`), Flyway, transactions, and Outbox against real PostgreSQL.]),
    ([*Architecture Governance (ArchUnit)*], [Ensures `controller` never bypasses `service` to hit `repository` and vertical slices stay isolated.], [Ensures `domain` and `application` have *zero* imports from Spring, JPA, or `infrastructure`.]),
  )
)

== Pure Domain Unit Tests (Hexagonal)

The greatest payoff of a rich, framework-free domain model is that business invariants execute instantaneously and read like executable specifications:

```java
class OrderTest {

    @Test
    void shouldCalculateTotalAndConfirmPendingOrder() {
        var items = List.of(
            new OrderItem("SKU-1", 2, new Money(new BigDecimal("50.00"), "EUR")),
            new OrderItem("SKU-2", 1, new Money(new BigDecimal("25.50"), "EUR"))
        );

        Order order = Order.create(UUID.randomUUID(), items, Instant.parse("2026-05-01T10:00:00Z"));
        order.confirm();

        assertThat(order.getTotalAmount()).isEqualTo(new Money(new BigDecimal("125.50"), "EUR"));
        assertThat(order.getStatus()).isEqualTo(OrderStatus.CONFIRMED);
    }

    @Test
    void shouldRejectConfirmationWhenOrderIsAlreadyCancelled() {
        Order order = Order.create(UUID.randomUUID(),
            List.of(new OrderItem("SKU-1", 1, new Money(BigDecimal.TEN, "EUR"))),
            Instant.now());
        order.cancel("Customer changed mind");

        assertThatThrownBy(order::confirm)
            .isInstanceOf(InvalidOrderStateException.class);
    }
}
```

== Realistic Integration Tests with Testcontainers & `@ServiceConnection`

In Spring Boot 3.5, *`@ServiceConnection`* completely eliminates manual `@DynamicPropertySource` boilerplate: Spring detects the PostgreSQL container, wires `spring.datasource.*` automatically, and executes your real Flyway migrations.

```java
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Testcontainers
class OrderIntegrationTest {

    @Container
    @ServiceConnection
    static PostgreSQLContainer<?> postgres = new PostgreSQLContainer<>("postgres:16-alpine");

    @Autowired
    private TestRestTemplate restTemplate;

    @MockitoBean // Replaces @MockBean (deprecated in Spring Boot 3.4+)
    private InventoryClientPort inventoryClient;

    @Test
    void shouldCreateOrderAndPersistInPostgres() {
        var request = new CreateOrderHttpRequest(
            UUID.randomUUID(),
            List.of(new CreateOrderHttpRequest.OrderLineRequest("SKU-1", 2, new BigDecimal("49.90")))
        );

        ResponseEntity<OrderHttpResponse> response =
            restTemplate.postForEntity("/api/v1/orders", request, OrderHttpResponse.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(response.getBody()).isNotNull();
        assertThat(response.getBody().totalAmount()).isEqualByComparingTo("99.80");
    }
}
```

#best-practice(title: "Do Not Use H2 to Test PostgreSQL; Use Testcontainers")[
  H2 diverges from PostgreSQL on critical SQL features (`JSONB`, `FOR UPDATE SKIP LOCKED`, date functions, constraints). With *Testcontainers* + `@ServiceConnection`, you test real Flyway migrations and queries against the exact production engine. Also remember that Spring Boot 3.4/3.5 replaces `@MockBean` with *`@MockitoBean`*.
]

== Automated Architecture Governance with ArchUnit

PDF reference guides and human code reviews are essential, yet insufficient on their own: *critical architectural rules should run as automated unit tests in CI* using *ArchUnit* (*Fitness Functions*). If a developer imports `jakarta.persistence.Entity` inside `domain/`, the pipeline fails immediately.

=== ArchUnit Rules for Hexagonal Architecture and Best Practices

```java
@AnalyzeClasses(
    packages = "com.acme.orderservice",
    importOptions = ImportOption.DoNotIncludeTests.class
)
class ArchitectureFitnessTest {

    @ArchTest
    static final ArchRule domain_must_be_free_of_frameworks =
        noClasses().that().resideInAPackage("..domain..")
            .should().dependOnClassesThat().resideInAnyPackage(
                "org.springframework..",
                "jakarta.persistence..",
                "com.fasterxml.jackson..",
                "..application..",
                "..infrastructure.."
            );

    @ArchTest
    static final ArchRule application_must_not_depend_on_infrastructure =
        noClasses().that().resideInAPackage("..application..")
            .should().dependOnClassesThat().resideInAnyPackage(
                "..infrastructure..",
                "org.springframework.web..",
                "jakarta.persistence.."
            );

    @ArchTest
    static final ArchRule no_field_injection_anywhere =
        GeneralCodingRules.NO_CLASSES_SHOULD_USE_FIELD_INJECTION;

    @ArchTest
    static final ArchRule no_standard_streams_for_logging =
        GeneralCodingRules.NO_CLASSES_SHOULD_ACCESS_STANDARD_STREAMS;

    @ArchTest
    static final ArchRule no_package_cycles =
        SlicesRuleDefinition.slices()
            .matching("com.acme.orderservice.(*)..")
            .should().beFreeOfCycles();
}
```

=== Equivalent Rule for Layered Architecture

```java
@ArchTest
static final ArchRule layered_architecture_is_respected =
    Architectures.layeredArchitecture()
        .consideringAllDependencies()
        .layer("Controller").definedBy("..controller..")
        .layer("Service").definedBy("..service..")
        .layer("Repository").definedBy("..repository..")
        .whereLayer("Controller").mayNotBeAccessedByAnyLayer()
        .whereLayer("Service").mayOnlyBeAccessedByLayers("Controller")
        .whereLayer("Repository").mayOnlyBeAccessedByLayers("Service");
```

#why-it-matters[
  Turning this guide into *ArchUnit* rules elevates architectural decisions from "recommendations in a document" to *verifiable guarantees on every commit*. The full ArchUnit suite typically executes in under 2 seconds, delivering an extraordinary return on investment across the microservice's entire lifecycle.
]

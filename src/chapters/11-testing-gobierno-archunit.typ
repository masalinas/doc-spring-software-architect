#import "../theme.typ": *

= Estrategia de Testing y Gobierno de Arquitectura

Una arquitectura limpia sin pruebas automatizadas que la respalden se degrada inevitablemente en cuestión de meses bajo la presión de las entregas. En este capítulo cerramos el círculo mostrando cómo cambia la pirámide de *testing* entre Capas y Hexagonal, cómo probar integraciones reales con *Testcontainers* y cómo convertir las reglas arquitectónicas de esta guía en *tests ejecutables con ArchUnit*.

== Pirámide de Testing según la Arquitectura

#tabla-ref(
  columns: (22%, 38%, 40%),
  headers: ("Nivel de Test", "Capas (Horizontal / Vertical)", "Hexagonal (Puertos y Adaptadores)"),
  rows: (
    ([*Unitarios Puros (JUnit 5 sin Spring)*], [Testean lógica de `OrderService` mockeando `OrderRepository` y `InventoryGateway`.], [Testean `Order`, `Money` (sin mocks) y `CreateOrderService` con *fakes* o mocks de puertos en < 50 ms.]),
    ([*Slices de Spring (`@WebMvcTest`, `@DataJpaTest`)*], [Validan serialización JSON, `@Valid`, `ProblemDetail` y consultas JPA del slice.], [Testean cada adaptador de forma aislada: `OrderRestController` y `OrderJpaAdapter`.]),
    ([*Integración con Testcontainers*], [Levanta PostgreSQL real + WireMock para `inventory-service` verificando flujos end-to-end.], [Verifica el cableado completo (`OrderUseCaseConfig`), Flyway, transacciones y Outbox contra PostgreSQL real.]),
    ([*Gobierno (ArchUnit)*], [Garantiza que `controller` no salte a `repository` y que las slices verticales respeten fronteras.], [Garantiza que `domain` y `application` tengan *cero* imports de Spring, JPA o `infrastructure`.]),
  )
)

== Tests Unitarios Puros del Dominio (Hexagonal)

La mayor ventaja de un modelo rico sin anotaciones de infraestructura es que sus invariantes se verifican de forma instantánea y legible:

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
        order.cancel("Cliente desistió");

        assertThatThrownBy(order::confirm)
            .isInstanceOf(InvalidOrderStateException.class);
    }
}
```

== Tests de Integración Reales con Testcontainers y `@ServiceConnection`

En Spring Boot 3.5, *`@ServiceConnection`* elimina por completo la configuración manual con `@DynamicPropertySource`: Spring detecta el contenedor de PostgreSQL y configura automáticamente `spring.datasource.*` y ejecuta las migraciones reales de Flyway.

```java
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Testcontainers
class OrderIntegrationTest {

    @Container
    @ServiceConnection
    static PostgreSQLContainer<?> postgres = new PostgreSQLContainer<>("postgres:16-alpine");

    @Autowired
    private TestRestTemplate restTemplate;

    @MockitoBean // Reemplaza a @MockBean (deprecado en Spring Boot 3.4+)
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

#buena-practica(title: "No uses H2 para testear PostgreSQL; usa Testcontainers")[
  H2 tiene diferencias críticas de dialecto SQL con PostgreSQL (tipos `JSONB`, `FOR UPDATE SKIP LOCKED`, funciones de fecha, constraints). Con *Testcontainers* + `@ServiceConnection`, pruebas tus migraciones reales de Flyway y tus consultas SQL sobre el motor exacto de producción. Además, recuerda que en Spring Boot 3.4/3.5 `@MockBean` fue reemplazado por *`@MockitoBean`*.
]

== Gobierno Automatizado de Arquitectura con ArchUnit

Las guías en PDF y las revisiones de código humanas son necesarias, pero insuficientes: *las reglas arquitectónicas críticas deben ejecutarse como tests unitarios en CI* mediante *ArchUnit* (*Fitness Functions*). Si un desarrollador importa `jakarta.persistence.Entity` dentro de `domain/`, el pipeline falla automáticamente.

=== Reglas ArchUnit para Arquitectura Hexagonal y Buenas Prácticas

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

=== Regla equivalente para Arquitectura por Capas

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

#por-que[
  Convertir esta guía en reglas de *ArchUnit* transforma las decisiones del arquitecto de "recomendaciones en un documento" en *garantías verificables en cada commit*. El tiempo de ejecución de toda la suite de ArchUnit suele ser inferior a 2 segundos, con un retorno de inversión extraordinario a lo largo de la vida del microservicio.
]

#import "../theme.typ": *

= Arquitectura por Capas: Horizontal vs. Vertical

La arquitectura por capas es el estilo más extendido en el ecosistema Spring Boot por su baja fricción inicial y su alineación natural con los estereotipos del framework. Sin embargo, existe una decisión estructural crítica que muchos equipos pasan por alto al iniciar un proyecto: *organizar los paquetes por capa técnica (Horizontal)* u *organizarlos por capacidad de negocio (Vertical / Vertical Slice)*.

#diagrama(
  "/diagrams/build/01-capas-horizontal-vs-vertical.svg",
  caption: "Comparativa estructural entre Arquitectura por Capas Horizontal (package-by-layer) y Vertical (package-by-feature) en order-service.",
  width: 98%,
)

== Cuándo elegir Capas Horizontal vs. Capas Vertical

=== Cuándo utilizar Capas Horizontal (`package-by-layer`)

La organización horizontal agrupa clases por su rol técnico (`controller/`, `service/`, `repository/`, `entity/`, `dto/`). Es apropiada únicamente cuando:

- El microservicio es *pequeño y altamente cohesionado* en torno a un único agregado o recurso (1 a 3 entidades, menos de ~25 clases).
- La lógica es mayoritariamente *CRUD*, BFF (*Backend for Frontend*) ligero o servicio adaptador sin reglas de negocio complejas.
- El equipo es reducido (1–3 personas) y la prioridad es máxima familiaridad inmediata.

#antipatron(title: "Mantener Capas Horizontal cuando el servicio crece")[
  En cuanto el microservicio supera las 4–5 capacidades de negocio, el paquete `service/` se convierte en un cajón de sastre con 20 clases `public` que se inyectan unas a otras. Cada nueva funcionalidad obliga a saltar entre 5 paquetes distintos (*Shotgun Surgery*) y resulta imposible restringir visibilidad con `package-private`, porque todo debe ser `public` para ser visible entre capas.
]

=== Cuándo utilizar Capas Vertical (`package-by-feature` / Vertical Slice)

La organización vertical agrupa todos los artefactos de una misma funcionalidad o subdominio dentro de un mismo paquete (`orders/`, `payments/`, `shipping/`), manteniendo las capas *lógicas* dentro de cada slice (controlador -> servicio -> repositorio). Es la opción superior en la mayoría de microservicios por capas cuando:

- El microservicio gestiona *múltiples capacidades de negocio* o varios agregados relacionados.
- Se busca *alta cohesión por caso de uso*: todo lo necesario para entender o modificar `orders` está en un único directorio.
- Se desea *encapsulamiento real en Java*: `OrderService` y `OrderRepository` pueden declararse `package-private`, impidiendo que `payments` acceda directamente a las tablas o repositorios de `orders`.
- Se contempla una *evolución futura*: extraer una slice vertical a un microservicio independiente o migrarla a Arquitectura Hexagonal es drásticamente más sencillo que desenredar capas horizontales.

#buena-practica(title: "Por defecto, prefiere Vertical sobre Horizontal")[
  Incluso si eliges arquitectura por capas por pragmatismo, *Capas Vertical ofrece mejor encapsulamiento sin añadir complejidad conceptual*. Si usas además *Spring Modulith*, puedes verificar formalmente las fronteras entre paquetes verticales en tiempo de compilación/test.
]

== Scaffolding completo para `order-service`

=== Variante A: Scaffolding Horizontal (`package-by-layer`)

```text
com.acme.orderservice
├── OrderServiceApplication.java
├── config/
│   ├── InventoryClientConfig.java       # @Configuration: RestClient bean
│   └── ClockConfig.java                 # @Configuration: Clock UTC bean
├── controller/
│   ├── OrderController.java             # @RestController (público)
│   └── GlobalExceptionHandler.java      # @RestControllerAdvice (ProblemDetail)
├── dto/
│   ├── CreateOrderRequest.java          # record con @Valid
│   └── OrderResponse.java               # record de salida
├── service/
│   ├── OrderService.java                # Interfaz (opcional si 1 impl)
│   ├── OrderServiceImpl.java            # @Service + @Transactional
│   └── AbstractOrderValidator.java      # Clase abstracta (Template Method)
├── repository/
│   └── OrderRepository.java             # interface extends JpaRepository
├── entity/
│   ├── AuditableEntity.java             # @MappedSuperclass (clase abstracta)
│   ├── OrderEntity.java                 # @Entity JPA
│   └── OrderItemEntity.java             # @Entity JPA
├── client/
│   └── InventoryRestClient.java         # @Component: llamada HTTP externa
└── exception/
    ├── OrderNotFoundException.java      # Excepción de negocio
    └── InsufficientStockException.java
```

=== Variante B: Scaffolding Vertical (`package-by-feature`)

```text
com.acme.orderservice
├── OrderServiceApplication.java
├── order/                               # <-- Vertical Slice principal
│   ├── OrderController.java             # public @RestController
│   ├── CreateOrderRequest.java          # package-private record
│   ├── OrderResponse.java               # package-private record
│   ├── OrderService.java                # package-private @Service
│   ├── OrderRepository.java             # package-private JpaRepository
│   ├── OrderEntity.java                 # package-private @Entity
│   ├── OrderItemEntity.java             # package-private @Entity
│   ├── OrderMapper.java                 # package-private @Mapper (MapStruct)
│   └── OrderNotFoundException.java      # public (si la maneja Advice global)
├── inventory/                           # <-- Slice de integración inventario
│   ├── InventoryGateway.java            # public interface (contrato interno)
│   ├── InventoryRestClient.java         # package-private @Component
│   └── StockReservationDto.java         # package-private record
└── shared/                              # <-- Solo infraestructura transversal
    ├── api/GlobalExceptionHandler.java  # @RestControllerAdvice
    ├── persistence/AuditableEntity.java # @MappedSuperclass
    └── config/ClockConfig.java          # @Configuration
```

#por-que[
  Observa en la variante vertical cómo `OrderRepository` y `OrderEntity` son *package-private*. Ninguna otra slice (`inventory`, `billing`, etc.) puede hacer consultas directas sobre las tablas de pedidos. Si otra slice necesita información, debe pasar por la interfaz pública explícita del módulo. Esto elimina el acoplamiento oculto a nivel de compilador Java.
]

== Catálogo de artefactos: clases, interfaces y clases abstractas

Una pregunta recurrente entre arquitectos es *qué artefacto Java usar en cada capa y cómo interactúa con Spring Boot 3.5*. La siguiente tabla sintetiza la taxonomía completa:

#tabla-ref(
  columns: (20%, 16%, 32%, 32%),
  headers: ("Artefacto", "Tipo Java", "Misión", "Integración con Spring Boot 3.5"),
  rows: (
    ([*Controller*], [`class`], [Recibe HTTP, valida sintaxis DTO, delega al servicio y devuelve `ResponseEntity` + códigos HTTP.], [`@RestController`, `@RequestMapping`, `@Valid`. Registrado en `DispatcherServlet`.]),
    ([*DTO Request / Response*], [`record`], [Contrato inmutable de entrada/salida JSON, aislado del modelo interno.], [Serialización/deserialización automática con Jackson; validación con Jakarta Bean Validation.]),
    ([*Service (Contrato)*], [`interface`], [Define el contrato de negocio *solo si existen múltiples implementaciones* o se expone entre slices.], [Spring inyecta el bean por tipo de interfaz; si hay varias impls, usar `@Qualifier` o `@Primary`.]),
    ([*Service (Impl)*], [`class`], [Orquesta reglas de negocio, transacciones, llamadas a repositorios y clientes externos.], [`@Service`, `@Transactional`. Spring crea proxy CGLIB/JDK para AOP y transacciones.]),
    ([*Base / Template*], [`abstract class`], [Comparte comportamiento común o patrón *Template Method* (ej. validadores, auditoría JPA).], [`@MappedSuperclass` en persistencia; *no* anotar con `@Service` una clase abstracta directamente.]),
    ([*Repository*], [`interface`], [Define operaciones de acceso a datos sobre entidades de persistencia.], [`extends JpaRepository<OrderEntity, UUID>`. Spring Data genera el proxy dinámicamente y traduce excepciones SQL a `DataAccessException`.]),
    ([*Entity*], [`class`], [Representa filas/relaciones de BD. Requiere constructor sin argumentos para JPA.], [`@Entity`, `@Table`. Gestionada por Hibernate/EntityManager, *no* es un bean de Spring.]),
    ([*External Client*], [`class` / `interface`], [Encapsula llamadas HTTP a otros microservicios (`inventory-service`).], [`@Component` con `RestClient`, o interfaz declarativa con `@HttpExchange`.]),
    ([*Exception Handler*], [`class`], [Centraliza traducción de excepciones a respuestas RFC 9457 `ProblemDetail`.], [`@RestControllerAdvice` + `@ExceptionHandler`. Intercepta todos los controladores.]),
    ([*Config*], [`class`], [Declara beans de terceros o configuración programática (`RestClient`, `Clock`).], [`@Configuration(proxyBeanMethods = false)` + `@Bean`.]),
  )
)

#nota-arquitectura(title: "¿Cuándo crear interfaz `*Service` + `*ServiceImpl` en Arquitectura por Capas?")[
  Crear mecánicamente `OrderService` + `OrderServiceImpl` cuando solo existe una única implementación es una herencia innecesaria de los tiempos de Spring 2.x (proxies JDK dinámicos). Desde Spring Boot 2.x/3.x, Spring usa proxies CGLIB por defecto: *una clase concreta `OrderService` anotada con `@Service` funciona perfectamente con `@Transactional`, `@Async` y Mockito*. Crea una interfaz únicamente cuando: (1) existan múltiples estrategias/implementaciones (ej. `PaymentStrategy`), o (2) quieras exponer un contrato público desde una slice vertical manteniendo la implementación `package-private`.
]

== Ejemplos de código en Java 21 + Spring Boot 3.5 (Capas Vertical)

=== Clase abstracta de auditoría (`@MappedSuperclass`)

Un uso legítimo y limpio de una *clase abstracta* en arquitectura por capas es centralizar metadatos de auditoría de persistencia:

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

=== Controlador, DTOs (`record`) y Servicio (`package-private`)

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
        // 1. Validación de stock contra inventory-service (fuera de lógica JPA)
        inventoryGateway.reserveStock(request.items());

        // 2. Construcción de entidad y persistencia
        OrderEntity entity = orderMapper.toEntity(request);
        entity.calculateTotal();
        OrderEntity saved = orderRepository.save(entity);

        return orderMapper.toResponse(saved);
    }
}
```

#antipatron(title: "Mantener una transacción de BD abierta durante llamadas HTTP")[
  En el ejemplo anterior, `inventoryGateway.reserveStock(...)` se ejecuta dentro de `@Transactional`. En producción de alta carga, *esto es un riesgo grave*: si `inventory-service` tarda 3 segundos, la conexión de HikariCP queda retenida durante 3 segundos, pudiendo agotar el pool de conexiones de toda la aplicación. En el Capítulo 6 veremos cómo acotar la transacción solo a la operación de base de datos o usar `TransactionTemplate`.
]

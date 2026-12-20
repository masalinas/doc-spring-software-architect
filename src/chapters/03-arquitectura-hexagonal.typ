#import "../theme.typ": *

= Arquitectura Hexagonal (Puertos y Adaptadores)

Propuesta por Alistair Cockburn, la *Arquitectura Hexagonal* (*Ports and Adapters*) resuelve el principal talón de Aquiles de la arquitectura por capas: *el acoplamiento del negocio a la infraestructura*. En una arquitectura por capas tradicional, el servicio de negocio acaba dependiendo transitivamente de JPA, Hibernate, Spring Web o clientes HTTP. En Hexagonal, *todas las dependencias apuntan hacia adentro*: el núcleo de negocio desconoce por completo qué base de datos, framework web o broker de mensajería existe en el exterior.

#diagrama(
  "/diagrams/build/02-arquitectura-hexagonal.svg",
  caption: "Arquitectura Hexagonal en order-service: los adaptadores primarios invocan puertos de entrada y los adaptadores secundarios implementan puertos de salida (Inversión de Dependencias).",
  width: 98%,
)

== Filosofía y Regla de Dependencia

La regla de oro es absoluta y verificable automáticamente con *ArchUnit*:

- *`domain`*: cero dependencias de frameworks (`org.springframework.*`, `jakarta.persistence.*`, Jackson). Solo Java 21 estándar.
- *`application`*: depende únicamente de `domain`. Define casos de uso (puertos de entrada), puertos de salida e implementaciones de orquestación.
- *`infrastructure`*: depende de `application` y `domain`. Aquí viven Spring Boot, `@RestController`, `@Entity`, Spring Data JPA, `RestClient`, Kafka, MapStruct y las clases `@Configuration` que ensamblan el grafo de beans.

#por-que[
  + *Longevidad tecnológica*: migrar de JPA a jOOQ, de RabbitMQ a Kafka, o actualizar versiones mayores de Spring no toca una sola línea de reglas de negocio.
  + *Velocidad y pureza de testing*: el 80% de la lógica crítica se testea con JUnit 5 puro en milisegundos, sin arrancar el `ApplicationContext` de Spring.
  + *Claridad de casos de uso*: cada operación del sistema es un artefacto explícito (`CreateOrderUseCase`), evitando servicios monolíticos de 1.500 líneas.
]

== Scaffolding completo para `order-service`

```text
com.acme.orderservice
├── OrderServiceApplication.java
├── domain/                                  # <-- 100% JAVA PURO (cero Spring/JPA)
│   ├── model/
│   │   ├── Order.java                       # Entidad Rica (no anémica) / Agregado
│   │   ├── OrderItem.java                   # Value Object (record)
│   │   ├── OrderId.java                     # Value Object tipado (record)
│   │   ├── Money.java                       # Value Object (record con invariantes)
│   │   └── OrderStatus.java                 # Enum con transiciones válidas
│   ├── event/
│   │   └── OrderCreatedEvent.java           # Evento de dominio (record)
│   └── exception/
│       ├── DomainException.java             # Base sellada o abstracta
│       ├── InvalidOrderStateException.java
│       └── InsufficientStockException.java
├── application/                             # <-- ORQUESTACIÓN Y CONTRATOS
│   ├── port/
│   │   ├── in/                              # Puertos Primarios (Driving)
│   │   │   ├── CreateOrderUseCase.java      # Interfaz de Caso de Uso
│   │   │   ├── CreateOrderCommand.java      # Comando inmutable (record)
│   │   │   └── GetOrderQuery.java           # Separación CQRS ligera (lectura)
│   │   └── out/                             # Puertos Secundarios (Driven)
│   │       ├── OrderRepositoryPort.java     # Interfaz de persistencia
│   │       ├── InventoryClientPort.java     # Interfaz de reserva de stock
│   │       └── OrderEventPublisherPort.java # Interfaz de publicación de eventos
│   └── service/
│       ├── CreateOrderService.java          # Implementa CreateOrderUseCase
│       └── GetOrderService.java             # Implementa GetOrderQuery
└── infrastructure/                          # <-- TODO SPRING BOOT VIVE AQUÍ
    ├── adapter/
    │   ├── in/                              # Adaptadores Primarios
    │   │   ├── rest/
    │   │   │   ├── OrderRestController.java # @RestController
    │   │   │   ├── dto/
    │   │   │   │   ├── CreateOrderHttpRequest.java   # record (@Valid)
    │   │   │   │   └── OrderHttpResponse.java        # record
    │   │   │   ├── mapper/OrderRestMapper.java       # @Mapper MapStruct
    │   │   │   └── GlobalExceptionHandler.java       # @RestControllerAdvice
    │   │   └── messaging/
    │   │       └── PaymentEventListener.java         # @KafkaListener
    │   └── out/                             # Adaptadores Secundarios
    │       ├── persistence/
    │       │   ├── OrderJpaAdapter.java     # Implementa OrderRepositoryPort
    │       │   ├── SpringDataOrderRepo.java # extends JpaRepository
    │       │   ├── OrderJpaEntity.java      # @Entity (separada del dominio)
    │       │   ├── OrderItemJpaEntity.java  # @Entity
    │       │   └── OrderPersistenceMapper.java # @Mapper MapStruct
    │       ├── inventory/
    │       │   └── InventoryRestAdapter.java # RestClient -> InventoryClientPort
    │       └── messaging/
    │           └── OutboxOrderEventAdapter.java # Implementa OrderEventPublisherPort
    └── config/
        ├── OrderUseCaseConfig.java          # @Configuration: cablea beans puros
        └── InventoryClientConfig.java       # @Configuration: RestClient + Resilience
```

== Misión de cada artefacto en Arquitectura Hexagonal

#tabla-ref(
  columns: (22%, 18%, 60%),
  headers: ("Artefacto", "Ubicación", "Misión exacta y reglas de diseño"),
  rows: (
    ([*Entidad Rica / Agregado*], [`domain/model`], [Modela conceptos con identidad y ciclo de vida (`Order`). Encapsula estado privado y expone *métodos de comportamiento* (`confirm()`, `cancel()`, `addItem()`) que protegen invariantes. Sin setters públicos ciegos.]),
    ([*Value Object*], [`domain/model`], [Concepto inmutable definido por sus atributos, sin identidad propia (`Money`, `OrderId`, `OrderItem`). En Java 21 se implementa como `record` con constructor compacto que valida invariantes.]),
    ([*Evento de Dominio*], [`domain/event`], [Hecho inmutable ocurrido en el negocio (`OrderCreatedEvent`), expresado en pasado como `record`.]),
    ([*Puerto de Entrada (Use Case / Query)*], [`application/port/in`], [Interfaz que expresa *qué puede hacer* la aplicación desde el punto de vista del negocio (`CreateOrderUseCase`). Define comandos/queries inmutables (`record`).]),
    ([*Servicio de Aplicación*], [`application/service`], [Implementa uno o varios puertos de entrada. Coordina la llamada a puertos de salida y delega la lógica de negocio al dominio. *No contiene reglas de dominio complejas ni detalles HTTP/SQL*.]),
    ([*Puerto de Salida*], [`application/port/out`], [Interfaz definida *por y para el núcleo* (`OrderRepositoryPort`, `InventoryClientPort`). Declara qué necesita la aplicación del exterior usando tipos del dominio, jamás `@Entity` ni DTOs HTTP.]),
    ([*Adaptador Primario*], [`infrastructure/adapter/in`], [Traduce un protocolo externo (HTTP REST, gRPC, Kafka, CLI, Scheduler) a una llamada al Puerto de Entrada y mapea el resultado de vuelta al protocolo.]),
    ([*Adaptador Secundario*], [`infrastructure/adapter/out`], [Implementa un Puerto de Salida usando una tecnología concreta (JPA/PostgreSQL, `RestClient`, Kafka/Outbox). Traduce entre modelos del dominio y modelos de infraestructura.]),
    ([*Wiring Config*], [`infrastructure/config`], [Clases `@Configuration` de Spring Boot que instancian los servicios de aplicación como `@Bean`, evitando contaminar `application/` con `@Service`.]),
  )
)

== Modelos de dominio: `record` vs. Modelos Ricos (No Anémicos)

Uno de los errores más frecuentes al implementar Hexagonal en Java 21 es caer en dos extremos opuestos: crear un *modelo anémico* (clases llenas de getters/setters donde toda la lógica vive en servicios procedurales) o intentar forzar *todo* a ser un `record`.

=== Cuándo usar `record` en Arquitectura Hexagonal

Los `record` de Java 21 son ideales para artefactos *inmutables sin ciclo de vida mutable*:
- *Value Objects*: `Money`, `OrderId`, `OrderItem`, `CustomerId`.
- *Comandos y Queries*: `CreateOrderCommand`, `GetOrderQuery`.
- *Eventos de Dominio*: `OrderCreatedEvent`.
- *DTOs en adaptadores*: `CreateOrderHttpRequest`, `OrderHttpResponse`.

```java
// domain/model/Money.java — Value Object inmutable con invariantes en constructor compacto
public record Money(BigDecimal amount, String currency) {

    public static final Money ZERO_EUR = new Money(BigDecimal.ZERO, "EUR");

    public Money {
        Objects.requireNonNull(amount, "El importe no puede ser nulo");
        Objects.requireNonNull(currency, "La moneda no puede ser nula");
        if (amount.compareTo(BigDecimal.ZERO) < 0) {
            throw new IllegalArgumentException("El importe no puede ser negativo");
        }
        amount = amount.setScale(2, RoundingMode.HALF_UP);
    }

    public Money add(Money other) {
        if (!this.currency.equals(other.currency)) {
            throw new IllegalArgumentException("No se pueden sumar monedas distintas");
        }
        return new Money(this.amount.add(other.amount), this.currency);
    }

    public Money multiply(int factor) {
        return new Money(this.amount.multiply(BigDecimal.valueOf(factor)), this.currency);
    }
}
```

=== Cuándo usar Modelos Ricos (No Anémicos)

Cuando un concepto tiene *identidad persistente, estado que evoluciona y reglas de transición* (como el agregado `Order`), utiliza una *clase Java normal rica en comportamiento*, con constructores estáticos de fábrica (`create`, `reconstitute`) y sin setters públicos:

```java
// domain/model/Order.java — Entidad Rica (cero anotaciones de Spring o JPA)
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
            throw new IllegalArgumentException("Un pedido debe tener al menos una línea");
        }
        this.id = Objects.requireNonNull(id);
        this.customerId = Objects.requireNonNull(customerId);
        this.items = List.copyOf(items); // Inmutabilidad defensiva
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
                "Solo se puede confirmar un pedido PENDING; estado actual: " + status);
        }
        this.status = OrderStatus.CONFIRMED;
    }

    public void cancel(String reason) {
        if (this.status == OrderStatus.SHIPPED || this.status == OrderStatus.CANCELLED) {
            throw new InvalidOrderStateException("No se puede cancelar en estado: " + status);
        }
        this.status = OrderStatus.CANCELLED;
    }

    // Solo getters de lectura, nunca setters públicos
    public OrderId getId() { return id; }
    public UUID getCustomerId() { return customerId; }
    public List<OrderItem> getItems() { return items; }
    public Money getTotalAmount() { return totalAmount; }
    public OrderStatus getStatus() { return status; }
    public Instant getCreatedAt() { return createdAt; }
}
```

#buena-practica(title: "Separar fábrica create() de reconstitute()")[
  El método `Order.create(...)` aplica todas las reglas de creación de un pedido nuevo (estado inicial `PENDING`, generación de `OrderId`), mientras que `Order.reconstitute(...)` permite al adaptador de persistencia reconstruir un pedido histórico desde PostgreSQL sin re-ejecutar efectos secundarios ni alterar fechas originales.
]

== Casos de uso, Puertos y Adaptadores en acción

=== Puertos de entrada, salida y Servicio de Aplicación (Sin Spring)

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

// application/service/CreateOrderService.java — SIN @Service ni @Transactional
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

=== Integración limpia con Spring Boot (`@Configuration`)

Para mantener `application/` y `domain/` libres de Spring, el cableado (*wiring*) se realiza explícitamente en `infrastructure/config/`:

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

#nota-arquitectura(title: "Pureza estricta vs. Hexagonal Pragmática con Spring")[
  Algunos equipos optan por anotar `CreateOrderService` con una meta-anotación propia `@UseCase` (que internamente no depende de Spring, escaneada con `@ComponentScan(includeFilters = ...)`), o directamente con `@Service` si consideran que Spring es una decisión permanente del stack. *Ambas opciones son válidas siempre que `domain/` permanezca 100% libre de Spring y JPA*. La configuración explícita con `@Bean` en `infrastructure/config` es la más limpia y transparente para arquitecturas de referencia.
]

#antipatron(title: "Falsa Arquitectura Hexagonal (Anemic + JPA en el Dominio)")[
  Renombrar `controller/` a `adapter/in/` y `repository/` a `adapter/out/` mientras se mantienen `@Entity` de JPA dentro de `domain/model/` *no es Arquitectura Hexagonal*: es arquitectura por capas disfrazada con más carpetas y mayor sobrecoste sin ninguno de sus beneficios de aislamiento.
]

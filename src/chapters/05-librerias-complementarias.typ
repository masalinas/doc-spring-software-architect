#import "../theme.typ": *

= Librerías Complementarias por Arquitectura

En proyectos Java con Spring Boot, dos librerías aparecen casi siempre sobre la mesa del arquitecto: *Lombok* (reducción de boilerplate) y *MapStruct* (mapeo tipado entre modelos). Su utilidad real varía drásticamente entre Capas y Hexagonal, y más aún desde la llegada de los `record` de Java 21.

== Lombok en la era de Java 21

Lombok genera código en tiempo de compilación mediante *annotation processing* (`@Getter`, `@RequiredArgsConstructor`, `@Builder`, `@Slf4j`). Con Java 21, su necesidad se ha reducido notablemente y su mal uso introduce riesgos reales.

=== Cuándo SÍ aporta valor Lombok

- `@Slf4j`: evita declarar `private static final Logger log = LoggerFactory.getLogger(...)` en adaptadores, controladores y servicios.
- `@RequiredArgsConstructor`: reduce el constructor repetitivo en servicios/adaptadores con 3–5 dependencias `private final` (aunque los IDEs modernos también lo generan al instante).
- `@Builder`: útil en DTOs con muchos campos opcionales o *builders* de fixtures en tests.

=== Cuándo NO debe usarse Lombok

#antipatron(title: "Nunca uses @Data en entidades JPA (@Entity)")[
  `@Data` genera `equals()`, `hashCode()` y `toString()` usando *todos los campos*:
  + `equals`/`hashCode` mutables rompen `Set`/`Map` cuando Hibernate asigna el `@Id` tras el `persist()`.
  + `toString()` dispara relaciones `@OneToMany` / `@ManyToOne` *LAZY*, provocando `LazyInitializationException` o tormentas de consultas *N+1* al loguear una entidad.
  En entidades JPA usa únicamente `@Getter`, `@Setter` (cuando haga falta) y un `equals`/`hashCode` explícito basado en clave natural o patrón seguro de Hibernate.
]

#buena-practica(title: "Java 21 record reemplaza a @Value / @Data en DTOs y Value Objects")[
  Para DTOs (`CreateOrderRequest`), Comandos (`CreateOrderCommand`), Eventos (`OrderCreatedEvent`) y Value Objects (`Money`), utiliza *siempre `record` nativo de Java 21* en lugar de `@Value` de Lombok. Es estándar del lenguaje, funciona sin plugins de IDE y garantiza inmutabilidad real.
]

#nota-arquitectura(title: "Lombok en el dominio de Arquitectura Hexagonal")[
  En *Arquitectura Hexagonal estricta*, se recomienda *no usar Lombok dentro de `domain/`*: los Value Objects son `record` nativos y las entidades ricas (`Order`) exponen métodos de negocio explícitos en lugar de getters/setters masivos. Así `domain/` no tiene ni siquiera dependencias de compilación externas. En `infrastructure/`, `@Slf4j` o `@RequiredArgsConstructor` son perfectamente aceptables.
]

== MapStruct: mapeo seguro y sin reflexión

A diferencia de librerías basadas en reflexión en tiempo de ejecución (como ModelMapper o Dozer), *MapStruct* genera implementaciones Java puras en tiempo de compilación (`*MapperImpl`).

#por-que[
  + *Rendimiento nativo*: el código generado son simples llamadas `new` y `getter`/`setter`, sin penalización de CPU ni memoria por reflexión.
  + *Seguridad en compilación*: si renombras un campo en `Order` o `OrderJpaEntity` y olvidas actualizar el mapeo, *la compilación Maven/Gradle falla* (con `unmappedTargetPolicy = ReportingPolicy.ERROR`), evitando bugs silenciosos en producción.
  + *Compatibilidad con `record` y Spring*: soporta Java 21 `record` de forma nativa e inyección por constructor con `componentModel = MappingConstants.ComponentModel.SPRING`.
]

=== Ejemplo en `order-service` (Adaptador REST en Hexagonal)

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

=== Ejemplo en `order-service` (Adaptador de Persistencia -> Dominio Rico)

Cuando el destino es una *Entidad Rica* (`Order`) sin setters públicos y con método de fábrica `Order.reconstitute(...)`, usa un método `default` en el propio mapper de MapStruct para mantener el dominio intacto:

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

    OrderJpaEntity toEntity(Order order); // implementado con helper o @Mapping explícito
}
```

#buena-practica(title: "Orden de annotation processors en Maven/Gradle")[
  Si combinas Lombok y MapStruct en el mismo módulo, declara siempre `lombok`, `lombok-mapstruct-binding` y `mapstruct-processor` en el bloque `annotationProcessorPaths` de `maven-compiler-plugin` (o `annotationProcessor` en Gradle). Sin `lombok-mapstruct-binding`, MapStruct no verá los getters generados por Lombok.
]

== Matriz de adopción por arquitectura

#tabla-ref(
  columns: (24%, 25%, 25%, 26%),
  headers: ("Librería / Recurso", "Capas Horizontal", "Capas Vertical", "Hexagonal"),
  rows: (
    ([*Java 21 `record`*], [DTOs Request/Response], [DTOs Request/Response], [Value Objects, Comandos, Eventos, DTOs]),
    ([*MapStruct*], [Opcional (recomendado si hay > 5 DTOs)], [Recomendado dentro de cada slice (`package-private`)], [*Muy recomendado* en `infrastructure/adapter` (REST y Persistencia)]),
    ([*Lombok*], [`@Slf4j`, `@RequiredArgsConstructor` (evitar `@Data` en JPA)], [`@Slf4j`, `@RequiredArgsConstructor`], [Solo en `infrastructure/`; *evitar en `domain/`*]),
  )
)

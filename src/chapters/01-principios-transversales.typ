#import "../theme.typ": *

= Principios Transversales y Buenas Prácticas

Antes de debatir si un microservicio debe construirse con arquitectura por capas horizontal, vertical o hexagonal, existe un conjunto de *principios de ingeniería innegociables* que determinan la mantenibilidad, testabilidad y resiliencia de cualquier servicio en *Spring Boot 3.5* y *Java 21 LTS*. Ninguna arquitectura salva a un servicio que viola estos fundamentos.

== Inyección de dependencias por constructor e inmutabilidad

En Spring Boot moderno, las dependencias obligatorias de cualquier bean deben declararse como campos `private final` e inyectarse exclusivamente a través del constructor. Desde Spring 4.3, si una clase tiene un único constructor, ni siquiera es necesario añadir `@Autowired`.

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

#por-que[
  + *Inmutabilidad y seguridad en concurrencia*: los campos `final` garantizan publicación segura entre hilos (especialmente relevante con *Virtual Threads*).
  + *Testabilidad sin contenedor*: puedes instanciar la clase con `new OrderPricingService(mock1, mock2)` en milisegundos sin reflexión ni `@SpringBootTest`.
  + *Detección temprana de mal diseño*: un constructor con 8 o 10 parámetros hace visible de inmediato una violación del Principio de Responsabilidad Única (SRP).
  + *Prevención de ciclos*: la inyección por constructor falla en tiempo de arranque (`BeanCurrentlyInCreationException`) si existe una dependencia circular, evitando fallos latentes en producción.
]

#antipatron(title: "Field Injection con @Autowired")[
  Anotar campos privados con `@Autowired` oculta el grafo de dependencias, impide declarar campos `final`, obliga a usar reflexión en tests unitarios y enmascara clases "Dios" con decenas de colaboradores. Debe prohibirse explícitamente mediante reglas de *ArchUnit* (Capítulo 11).
]

== Separación estricta de modelos: Transporte, Dominio y Persistencia

Uno de los errores más costosos en microservicios Spring Boot es reutilizar la entidad JPA (`@Entity`) directamente como payload JSON en el `@RestController`.

#tabla-ref(
  columns: (22%, 28%, 50%),
  headers: ("Tipo de Modelo", "Representación recomendada", "Responsabilidad y razón de cambio"),
  rows: (
    ([*DTO / Contrato API*], [`record` inmutable en capa Web], [Representa el contrato externo (JSON/OpenAPI). Cambia cuando evoluciona la API pública.]),
    ([*Modelo de Dominio*], [Clase rica o `record` (Value Object)], [Encapsula invariantes y reglas de negocio. Cambia cuando cambia el negocio.]),
    ([*Entidad de Persistencia*], [`@Entity` (JPA) o `@Table` (JDBC)], [Mapea tablas, columnas, índices y relaciones SQL. Cambia cuando evoluciona el esquema de BD.]),
  )
)

#por-que[
  Exponer una `@Entity` en la API acopla el contrato externo a la estructura de tablas, abre vulnerabilidades de *Mass Assignment* (un cliente malicioso inyectando campos como `status=PAID` o `discount=100`), provoca `LazyInitializationException` al serializar con Jackson fuera de la transacción y dispara consultas *N+1* accidentales.
]

== Configuración tipada, externalizada y validación Fail-Fast

Spring Boot 3.5 favorece el uso de `@ConfigurationProperties` sobre Java `record` combinado con Bean Validation (`@Validated`), en lugar de dispersar anotaciones `@Value("${...}")` por toda la base de código.

```java
@Validated
@ConfigurationProperties(prefix = "orders.inventory")
public record InventoryClientProperties(
    @NotBlank String baseUrl,
    @NotNull Duration connectTimeout,
    @NotNull Duration readTimeout
) {}
```

#buena-practica(title: "Fail-Fast en el arranque")[
  Registrar `@ConfigurationPropertiesScan` y anotar los `record` de propiedades con `@Validated` garantiza que, si falta una variable de entorno o un timeout es inválido en Kubernetes, el contenedor falle inmediatamente al arrancar en lugar de lanzar un `NullPointerException` media hora después con tráfico real.
]

== Validación en la frontera y dominio defensivo

La validación tiene dos niveles distintos que no deben confundirse:

+ *Validación sintáctica (Frontera / Transporte)*: se ejecuta en el controlador con `@Valid` sobre el DTO de entrada (`@NotBlank`, `@Positive`, `@NotEmpty`, `@Size`). Rechaza peticiones malformadas con HTTP `400 Bad Request` antes de tocar el negocio.
+ *Validación semántica / Invariantes (Dominio)*: verifica reglas de negocio ("un pedido cancelado no puede confirmarse", "el importe total no puede superar el límite de crédito del cliente"). Vive en el dominio o servicio de negocio, nunca en anotaciones de Jackson o Bean Validation del controlador.

== Contratos explícitos de tiempo, moneda e identificadores

#buena-practica(title: "Tipos explícitos frente a tipos primitivos (Evitar Primitive Obsession)")[
  - *Dinero*: usar siempre `BigDecimal` (o un Value Object `Money(BigDecimal amount, Currency currency)`), jamás `double` o `float` por errores de redondeo en punto flotante.
  - *Fechas y tiempo*: usar `Instant` (UTC) en persistencia y eventos, `OffsetDateTime` en APIs REST (ISO-8601), e inyectar un `java.time.Clock` como bean de Spring para que cualquier lógica dependiente de la fecha sea 100% determinista en tests.
  - *Identificadores*: preferir `UUID` (o UUIDv7 ordenable temporalmente) frente a secuencias `Long` expuestas en APIs públicas para evitar enumeración de recursos y facilitar la generación distribuida.
]

== Principio de mínimo privilegio de visibilidad (Package-Private)

En Java, marcar todas las clases como `public` por inercia destruye el encapsulamiento modular. En Spring Boot 3.5, los beans (`@Service`, `@Repository`, `@Component`, `@Configuration`) y los métodos `@Bean` *no necesitan ser `public`* (salvo si deben invocarse desde otros paquetes). Aprovechar la visibilidad *package-private* (sin modificador) permite que un paquete vertical o un adaptador exponga únicamente su contrato público y oculte sus detalles internos al resto del microservicio.

== Resumen de reglas transversales

#tabla-ref(
  columns: (30%, 35%, 35%),
  headers: ("Principio", "Práctica Recomendada", "Consecuencia de Ignorarlo"),
  rows: (
    ([Inyección de dependencias], [Constructor + `private final`], [Tests lentos, dependencias ocultas, ciclos]),
    ([Modelos separados], [DTO `record` ≠ Dominio ≠ `@Entity`], [Mass Assignment, `LazyInitializationException`, acoplamiento API-BD]),
    ([Configuración], [`@ConfigurationProperties` + `record` + `@Validated`], [Fallos en caliente por propiedades faltantes]),
    ([Tiempo y Dinero], [`Clock`, `Instant`, `BigDecimal` / `Money`], [Tests flaky, errores de redondeo financiero]),
    ([Visibilidad], [`package-private` por defecto], [Acoplamiento accidental entre módulos internos]),
    ([Errores HTTP], [RFC 9457 `ProblemDetail` + `@RestControllerAdvice`], [Respuestas inconsistentes y fuga de stacktraces]),
  )
)

#import "../theme.typ": *

= Documentación de APIs con OpenAPI 3

En una arquitectura de microservicios, la especificación *OpenAPI 3* no es un adorno posterior al desarrollo: es el *contrato técnico vivo* entre productores, consumidores (frontends, BFFs, otros microservicios) y herramientas de *API Gateway*.

== Contract-First vs. Code-First

#tabla-ref(
  columns: (22%, 39%, 39%),
  headers: ("Enfoque", "Ventajas", "Cuándo elegirlo"),
  rows: (
    ([*Contract-First* (`openapi.yaml` -> genera interfaces con `openapi-generator`)], [Permite trabajo paralelo entre frontend y backend; evita cambios *breaking* accidentales; facilita revisión de API antes de picar código.], [APIs públicas externas, ecosistemas con muchos consumidores independientes o plataformas con fuerte gobierno de contratos.]),
    ([*Code-First* (Controladores + Springdoc -> genera `/v3/api-docs`)], [Cero duplicidad entre código y YAML; alta velocidad de iteración; documentación siempre sincronizada con los DTOs reales.], [Microservicios internos con ciclos rápidos, equipos *full-stack* o servicios donde el productor controla el ritmo de evolución.]),
  )
)

== Integración de Springdoc OpenAPI en Spring Boot 3.5

Añade el starter `org.springdoc:springdoc-openapi-starter-webmvc-ui` (versión 2.8.x compatible con Spring Boot 3.5). Para WebFlux, utiliza `springdoc-openapi-starter-webflux-ui`.

=== Configuración global (`OpenApiConfig` y `application.yml`)

```yaml
springdoc:
  api-docs:
    path: /v3/api-docs
    enabled: true
  swagger-ui:
    path: /swagger-ui.html
    operations-sorter: method
    tags-sorter: alpha
    try-it-out-enabled: true
```

```java
// infrastructure/config/OpenApiConfig.java
@Configuration(proxyBeanMethods = false)
public class OpenApiConfig {

    @Bean
    OpenAPI orderServiceOpenApi() {
        return new OpenAPI()
            .info(new Info()
                .title("Order Service API")
                .version("1.0.0")
                .description("API de gestión de pedidos y reservas de stock."))
            .addSecurityItem(new SecurityRequirement().addList("bearer-jwt"))
            .components(new Components()
                .addSecuritySchemes("bearer-jwt", new SecurityScheme()
                    .type(SecurityScheme.Type.HTTP)
                    .scheme("bearer")
                    .bearerFormat("JWT")));
    }
}
```

#buena-practica(title: "Mantén el dominio y los controladores limpios de ruido Swagger")[
  Uno de los peores hábitos en Springdoc es llenar los controladores con 40 líneas de anotaciones `@Operation`, `@ApiResponses`, `@Content` y `@ExampleObject` encima de cada método, haciendo ilegible el código HTTP. *Solución*: extrae el contrato documentado a una *interfaz Java `OrderApi`* que el `@RestController` implementa, y documenta únicamente los DTOs de la capa web — jamás las entidades del dominio.
]

=== Ejemplo limpio en `order-service` (Interfaz documentada + `ProblemDetail`)

```java
// infrastructure/adapter/in/rest/OrderApi.java
@Tag(name = "Orders", description = "Creación y consulta de pedidos")
public interface OrderApi {

    @Operation(
        summary = "Crear un nuevo pedido",
        description = "Valida stock en inventory-service, persiste el pedido y registra OrderCreated."
    )
    @ApiResponses({
        @ApiResponse(responseCode = "201", description = "Pedido creado correctamente"),
        @ApiResponse(responseCode = "400", description = "Datos de entrada inválidos",
            content = @Content(mediaType = "application/problem+json",
                schema = @Schema(implementation = ProblemDetail.class))),
        @ApiResponse(responseCode = "409", description = "Stock insuficiente",
            content = @Content(mediaType = "application/problem+json",
                schema = @Schema(implementation = ProblemDetail.class))),
        @ApiResponse(responseCode = "503", description = "Dependencia de inventario no disponible",
            content = @Content(mediaType = "application/problem+json",
                schema = @Schema(implementation = ProblemDetail.class)))
    })
    ResponseEntity<OrderHttpResponse> create(@Valid @RequestBody CreateOrderHttpRequest request);
}
```

```java
// infrastructure/adapter/in/rest/dto/CreateOrderHttpRequest.java
@Schema(description = "Solicitud de creación de un pedido")
public record CreateOrderHttpRequest(
    @Schema(description = "Identificador UUID del cliente",
            example = "550e8400-e29b-41d4-a716-446655440000")
    @NotNull UUID customerId,

    @Schema(description = "Líneas de producto del pedido (mínimo 1)")
    @NotEmpty List<@Valid OrderLineRequest> items
) {
    public record OrderLineRequest(
        @Schema(description = "Código SKU del producto", example = "SKU-LAPTOP-14")
        @NotBlank String sku,
        @Schema(description = "Unidades solicitadas", example = "2")
        @Positive int quantity,
        @Schema(description = "Precio unitario en EUR", example = "1299.95")
        @NotNull @Positive BigDecimal unitPrice
    ) {}
}
```

== Buenas prácticas de gobierno de OpenAPI

- *Versionado explícito en la ruta (`/api/v1/orders`)*: incrementa la versión mayor únicamente ante cambios incompatibles (*breaking changes*); añadir campos opcionales de salida es retrocompatible.
- *Desactivar Swagger UI en producción pública*: mantén `springdoc.swagger-ui.enabled=false` en entornos expuestos a Internet (o expón el portal solo en red interna / API Developer Portal).
- *Publicar el artefacto `openapi.json` en CI*: genera la especificación en el pipeline (`springdoc-openapi-maven-plugin`) y ejecuta herramientas de *diff* (como `oasdiff`) para bloquear *Pull Requests* que introduzcan cambios *breaking* no autorizados.

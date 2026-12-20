#import "../theme.typ": *

= API Documentation with OpenAPI 3

In a microservices architecture, the *OpenAPI 3* specification is not an afterthought written after coding: it is the *living technical contract* connecting producers, consumers (frontends, BFFs, peer microservices), and *API Gateway* tooling.

== Contract-First vs. Code-First

#tabla-ref(
  columns: (22%, 39%, 39%),
  headers: ("Approach", "Advantages", "When to Choose It"),
  rows: (
    ([*Contract-First* (`openapi.yaml` -> generates interfaces via `openapi-generator`)], [Enables parallel frontend/backend work; prevents accidental *breaking* changes; supports API design review before writing code.], [Public external APIs, ecosystems with many independent consumers, or platforms with strict contract governance.]),
    ([*Code-First* (Controllers + Springdoc -> generates `/v3/api-docs`)], [Zero duplication between code and YAML; fast iteration cycles; docs stay synchronized with actual DTOs.], [Internal microservices with rapid delivery, full-stack teams, or services where the producer controls API evolution.]),
  )
)

== Integrating Springdoc OpenAPI in Spring Boot 3.5

Add the starter `org.springdoc:springdoc-openapi-starter-webmvc-ui` (version 2.8.x compatible with Spring Boot 3.5). For WebFlux services, use `springdoc-openapi-starter-webflux-ui`.

=== Global Configuration (`OpenApiConfig` and `application.yml`)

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
                .description("Order management and inventory reservation API."))
            .addSecurityItem(new SecurityRequirement().addList("bearer-jwt"))
            .components(new Components()
                .addSecuritySchemes("bearer-jwt", new SecurityScheme()
                    .type(SecurityScheme.Type.HTTP)
                    .scheme("bearer")
                    .bearerFormat("JWT")));
    }
}
```

#best-practice(title: "Keep Domain and Controllers Free of Swagger Noise")[
  One of the worst habits with Springdoc is piling 40 lines of `@Operation`, `@ApiResponses`, `@Content`, and `@ExampleObject` annotations directly onto controller methods, making HTTP code unreadable. *Solution*: extract the documented contract into a Java *`OrderApi` interface* implemented by your `@RestController`, and annotate only web-layer DTOs—never domain entities.
]

=== Clean Example in `order-service` (Documented Interface + `ProblemDetail`)

```java
// infrastructure/adapter/in/rest/OrderApi.java
@Tag(name = "Orders", description = "Order creation and retrieval")
public interface OrderApi {

    @Operation(
        summary = "Create a new order",
        description = "Reserves stock in inventory-service, persists the order, and records OrderCreated."
    )
    @ApiResponses({
        @ApiResponse(responseCode = "201", description = "Order created successfully"),
        @ApiResponse(responseCode = "400", description = "Invalid input payload",
            content = @Content(mediaType = "application/problem+json",
                schema = @Schema(implementation = ProblemDetail.class))),
        @ApiResponse(responseCode = "409", description = "Insufficient stock",
            content = @Content(mediaType = "application/problem+json",
                schema = @Schema(implementation = ProblemDetail.class))),
        @ApiResponse(responseCode = "503", description = "Inventory dependency unavailable",
            content = @Content(mediaType = "application/problem+json",
                schema = @Schema(implementation = ProblemDetail.class)))
    })
    ResponseEntity<OrderHttpResponse> create(@Valid @RequestBody CreateOrderHttpRequest request);
}
```

```java
// infrastructure/adapter/in/rest/dto/CreateOrderHttpRequest.java
@Schema(description = "Request payload to create a new order")
public record CreateOrderHttpRequest(
    @Schema(description = "Customer UUID identifier",
            example = "550e8400-e29b-41d4-a716-446655440000")
    @NotNull UUID customerId,

    @Schema(description = "Order line items (at least 1)")
    @NotEmpty List<@Valid OrderLineRequest> items
) {
    public record OrderLineRequest(
        @Schema(description = "Product SKU code", example = "SKU-LAPTOP-14")
        @NotBlank String sku,
        @Schema(description = "Requested quantity", example = "2")
        @Positive int quantity,
        @Schema(description = "Unit price in EUR", example = "1299.95")
        @NotNull @Positive BigDecimal unitPrice
    ) {}
}
```

== OpenAPI Governance Best Practices

- *Explicit URI versioning (`/api/v1/orders`)*: bump the major version only for breaking changes; adding optional response fields is backward-compatible.
- *Disable Swagger UI on public production endpoints*: set `springdoc.swagger-ui.enabled=false` on internet-facing deployments (expose docs through an internal Developer Portal instead).
- *Publish `openapi.json` in CI*: generate the spec during the build (`springdoc-openapi-maven-plugin`) and run automated *diff* checks (e.g., `oasdiff`) to fail Pull Requests introducing unauthorized breaking changes.

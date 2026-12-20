#import "../theme.typ": *

#heading(level: 1, numbering: none, outlined: true, bookmarked: true)[Resumen Ejecutivo]

Esta guía de referencia está diseñada para *arquitectos de software, tech leads y desarrolladores senior* que diseñan, revisan y gobiernan microservicios sobre *Java 21 LTS* y *Spring Boot 3.5*. Su propósito no es ser un tutorial introductorio de Spring, sino un manual de decisión y estandarización que explique *qué arquitectura y patrón elegir, dónde colocar cada artefacto, cómo se integra limpiamente con Spring Boot y por qué* cada buena práctica reduce el riesgo operativo y evolutivo a largo plazo.

== Qué cubre esta guía

El documento se estructura en dos grandes bloques complementarios:

+ *Bloque I — Arquitectura Interna y Diseño (Capítulos 1 a 6)*:
  - Principios transversales independientes de la arquitectura y el razonamiento detrás de cada uno.
  - Comparativa en profundidad de *Arquitectura por Capas Horizontal*, *Arquitectura por Capas Vertical (Vertical Slice)* y *Arquitectura Hexagonal (Puertos y Adaptadores)*: cuándo aplicar cada una, catálogo completo de artefactos (clases, interfaces, clases abstractas, `record`, entidades ricas no anémicas), *scaffolding* e integración con Spring Boot 3.5.
  - Matriz de decisión arquitectónica, uso criterioso de *Lombok* y *MapStruct*, y gestión de persistencia y transacciones (`@Transactional`, JPA vs. JDBC, Flyway).
+ *Bloque II — Ingeniería de Microservicios Distribuidos (Capítulos 7 a 11)*:
  - Comunicación síncrona bloqueante, no bloqueante y asíncrona: `RestClient` vs. `WebClient`, `@EnableAsync` / `@Async`, *Virtual Threads* de Java 21, resiliencia con *Resilience4j*, estandarización de errores con `ProblemDetail` (RFC 9457) y mensajería *Event-Driven* (Kafka/RabbitMQ, idempotencia, *Transactional Outbox*, DLQ).
  - Documentación de APIs con *OpenAPI 3 / Springdoc*, seguridad con *OAuth2 Resource Server / JWT* y securización de Actuator.
  - Observabilidad y trazas distribuidas con *Spring Boot Actuator*, *Micrometer* y *OpenTelemetry*, cerrando con la estrategia de *testing* (Testcontainers) y gobierno automatizado con *ArchUnit*.

== Dominio hilo conductor: `order-service`

Para evitar comparaciones abstractas, todos los capítulos trabajan sobre un único microservicio realista: *`order-service`* (Gestión de Pedidos). Su flujo principal — *Crear Pedido (`CreateOrder`)* — abarca los retos reales de producción:

- Recibe una petición HTTP `POST /api/v1/orders` con cliente y líneas de pedido.
- Valida reglas de negocio (invariantes de dominio, importes mínimos, estados válidos).
- Consulta y reserva stock de forma síncrona frente a `inventory-service` vía HTTP.
- Persiste el pedido de forma transaccional en PostgreSQL.
- Publica de forma fiable el evento `OrderCreated` hacia un broker de mensajería para facturación y notificaciones.

Ver exactamente el mismo caso de uso resuelto en Capas Horizontal, Capas Vertical y Hexagonal permite apreciar con claridad dónde cambia la complejidad, qué problemas resuelve cada enfoque y qué coste introduce.

#nota-arquitectura(title: "Navegación del documento")[
  Este PDF incluye dos índices sincronizados: el *Índice de Contenidos interno* en las páginas siguientes (con enlaces clicables a cada sección) y el *Índice externo (Marcadores / Bookmarks)* accesible desde el panel lateral de tu lector de PDF para saltar directamente a cualquier capítulo o subsección.
]

# Tasks

## 1. Publishing Pipeline & Editorial Theme

- [x] 1.1 Install `typst` CLI (via Homebrew) and verify `typst --version` and `dot -V` succeed
- [x] 1.2 Create `src/theme.typ` defining page geometry (A4), typography, color palette, running headers/footers, styled tables, code block formatting, and reusable callout components (`buena-practica`, `antipatron`, `por-que`, `nota-arquitectura`), plus a `cover-page` component; verify syntax by compiling a minimal smoke document
- [x] 1.3 Create `src/main.typ`, `src/chapters/00-resumen-ejecutivo.typ`, and `Makefile` (`make diagrams`, `make pdf`, `make clean`, `make check`) configuring document metadata, cover page, executive summary, internal Table of Contents (`#outline`), and chapter includes; verify `make pdf` produces `dist/guia-arquitectura-microservicios-springboot-3.5.pdf` with exit code 0

## 2. Vector Diagrams (Graphviz)

- [x] 2.1 Author Graphviz `.dot` diagrams in `diagrams/` with a unified visual palette for: Horizontal vs. Vertical Layered architecture, Hexagonal Ports & Adapters dependency inversion, Architectural Decision Flowchart, Sync/Non-Blocking/Async & Resilience4j flow, Transactional Outbox + Event-Driven flow, and OpenTelemetry Distributed Tracing propagation; verify `make diagrams` renders all SVGs cleanly with zero warnings

## 3. Architectural Reference Chapters (Chapters 1–6)

- [x] 3.1 Write `src/chapters/01-principios-transversales.typ` covering architecture-agnostic best practices (constructor injection, immutability, explicit boundaries, fail-fast validation, configuration externalization, model separation) with "por qué" rationale and anti-patterns; verify `make pdf` compiles cleanly
- [x] 3.2 Write `src/chapters/02-arquitectura-capas.typ` covering Horizontal vs. Vertical Layered architecture, selection criteria, full `order-service` scaffolding for both variants, artifact catalog (classes, interfaces, abstract classes), Spring Boot 3.5 integration, diagrams, and Java 21 examples; verify `make pdf` compiles cleanly
- [x] 3.3 Write `src/chapters/03-arquitectura-hexagonal.typ` covering Hexagonal Architecture for `order-service`, complete scaffolding (`domain`, `application`, `infrastructure`), `record` vs. rich non-anemic domain models, Use Cases, Input/Output Ports, Primary/Secondary Adapters, framework-free domain wiring with Spring `@Configuration`, diagrams, and Java 21 examples; verify `make pdf` compiles cleanly
- [x] 3.4 Write `src/chapters/04-matriz-decision.typ` with the side-by-side comparison matrix (Horizontal vs. Vertical vs. Hexagonal), embedded decision flowchart SVG, and concrete scenario recommendations; verify `make pdf` compiles cleanly
- [x] 3.5 Write `src/chapters/05-librerias-complementarias.typ` covering Lombok and MapStruct across all three architectures, trade-offs with Java 21 `record`, JPA `@Data` pitfalls, pure domain constraints, and `order-service` mapper examples; verify `make pdf` compiles cleanly
- [x] 3.6 Write `src/chapters/06-persistencia-transacciones.typ` covering `@Transactional` placement in Layered vs. Hexagonal (keeping domain pure), `readOnly = true`, Spring Data JPA vs. Spring Data JDBC, and Flyway versioned migrations for `order-service`; verify `make pdf` compiles cleanly

## 4. Microservices Engineering Chapters (Chapters 7–11)

- [x] 4.1 Write `src/chapters/07-comunicacion-resiliencia-eventos.typ` covering blocking sync vs. non-blocking sync vs. async, `RestClient` (+ `@HttpExchange`) vs. `WebClient`, `@EnableAsync`/`@Async`, Java 21 Virtual Threads (and pinning caveats), Resilience4j (timeouts, retries, circuit breaker, bulkhead), RFC 9457 `ProblemDetail` + `@RestControllerAdvice`, and Event-Driven messaging (Kafka/RabbitMQ, idempotency, Transactional Outbox, DLQ) with diagrams and `order-service` examples; verify `make pdf` compiles cleanly
- [x] 4.2 Write `src/chapters/08-documentacion-openapi.typ` covering contract-first vs. code-first OpenAPI 3 with Springdoc in Spring Boot 3.5, versioning, clean controller/DTO annotations, `ProblemDetail` schema docs, security schemes, and `order-service` examples; verify `make pdf` compiles cleanly
- [x] 4.3 Write `src/chapters/09-seguridad-microservicios.typ` covering OAuth2 Resource Server / JWT in Spring Security (Spring Boot 3.5), stateless `SecurityFilterChain`, downstream security context propagation, and securing Actuator endpoints; verify `make pdf` compiles cleanly
- [x] 4.4 Write `src/chapters/10-observabilidad-trazas.typ` covering Spring Boot Actuator (health groups, Kubernetes liveness/readiness probes), Micrometer (custom business metrics, timers, cardinality rules), and distributed tracing with Actuator + Micrometer Tracing / OpenTelemetry (OTLP, W3C Trace Context, structured logs with `traceId`/`spanId`) with diagrams and examples; verify `make pdf` compiles cleanly
- [x] 4.5 Write `src/chapters/11-testing-gobierno-archunit.typ` covering testing strategy per architecture, pure domain unit tests in Hexagonal, Spring Boot slices (`@WebMvcTest`, `@DataJpaTest`), Testcontainers (`@ServiceConnection`), and ArchUnit rules enforcing Layered and Hexagonal boundaries for `order-service`; verify `make pdf` compiles cleanly

## 5. Final Verification & Documentation

- [x] 5.1 Run a clean full build (`make clean && make pdf`) and programmatically verify the output PDF has: valid PDF structure, expected page count, internal Table of Contents, and a populated hierarchical PDF outline (external sidebar bookmarks) covering all 11 chapters and subsections
- [x] 5.2 Add `README.md` documenting prerequisites (`typst`, `graphviz`) and build commands (`make pdf`, `make check`) and verify the documented build command succeeds cleanly

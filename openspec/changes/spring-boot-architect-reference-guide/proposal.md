# Proposal

## Why

Software architects designing Spring Boot microservices frequently face fragmented, opinionated, or outdated guidance when deciding between Horizontal Layered, Vertical Layered, and Hexagonal architectures, as well as when standardizing cross-cutting concerns (communication, resilience, API contracts, security, observability, and architecture governance). This change establishes a comprehensive, reproducible, deep-dive PDF reference guide in Spanish grounded on **Java 21 LTS + Spring Boot 3.5** and unified around a single realistic microservice (`order-service`) so architects can compare trade-offs directly and adopt consistent production standards.

## What Changes

- Create a modular Typst + Graphviz (`dot` -> SVG) documentation project and reproducible build script that compiles into a publication-grade PDF with:
  - Designed cover page and initial executive summary.
  - Internal Table of Contents (TOC) and native PDF outline bookmarks accessible from any PDF reader's sidebar.
  - Consistent visual callouts (Good Practices, Anti-Patterns, Architectural Rationale), syntax-highlighted Java 21 / YAML snippets, and crisp vector diagrams.
- Author 11 deep-dive reference chapters (~50–70 pages) using `order-service` (order creation, HTTP inventory reservation, PostgreSQL persistence, `OrderCreated` event publication) as the unifying domain thread:
  1. Cross-cutting principles and best practices (and *why*).
  2. Layered Architecture: Horizontal vs. Vertical (when to choose each, artifacts — classes, interfaces, abstract classes — responsibilities, scaffolding, and Spring Boot integration).
  3. Hexagonal Architecture (scaffolding, mission of each artifact, Java `record` vs. rich non-anemic domain models, use cases, input/output ports, primary/secondary adapters, and framework-free domain integration with Spring Boot).
  4. Comparative decision matrix and architectural selection guide.
  5. Complementary frameworks and libraries per architecture (Lombok — including trade-offs with `record` and pure domains — and MapStruct for DTO/domain mapping).
  6. Persistence and transactions (`@Transactional` placement in Layered vs. Hexagonal, JPA/JDBC trade-offs, Flyway/Liquibase migrations).
  7. Communication, concurrency, resilience, and event-driven patterns (blocking sync vs. non-blocking sync vs. async; `RestClient` vs. `WebClient`; `@EnableAsync` / `@Async`; Virtual Threads; Resilience4j timeouts, retries, circuit breakers; `ProblemDetail` RFC 9457; Kafka/RabbitMQ, idempotency, Transactional Outbox, DLQ).
  8. API documentation with OpenAPI 3 / Springdoc.
  9. Microservices security (OAuth2 Resource Server / JWT, security context propagation, securing Actuator).
  10. Observability and distributed tracing (Spring Boot Actuator, Micrometer metrics/probes, OpenTelemetry / Micrometer Tracing, log correlation).
  11. Testing strategy and architecture governance (unit testing by architecture, Spring slices, Testcontainers, and ArchUnit fitness functions).

## Capabilities

### New Capabilities

- `pdf-publishing-pipeline`: Reproducible Typst + Graphviz SVG build system generating a styled PDF reference manual with cover page, executive summary, internal TOC, and native PDF sidebar bookmarks.
- `architecture-reference-content`: Architectural reference chapters (Chapters 1–6) covering cross-cutting best practices, Horizontal vs. Vertical Layered architecture, Hexagonal architecture, comparative decision guide, Lombok/MapStruct usage, and persistence/transactions on Java 21 LTS + Spring Boot 3.5 using `order-service`.
- `microservices-engineering-content`: Distributed microservices engineering chapters (Chapters 7–11) covering sync/async communication, Virtual Threads, Resilience4j, `ProblemDetail`, event-driven/Outbox patterns, OpenAPI, OAuth2/JWT security, Actuator/Micrometer/OpenTelemetry observability and tracing, and testing/ArchUnit governance using `order-service`.

### Modified Capabilities

*(None — greenfield repository.)*

## Impact

- Adds modular Typst source files (`src/`), Graphviz diagram sources (`diagrams/`), generated SVG assets, and a build script (`Makefile` / build script) producing the final PDF in `dist/`.
- Requires `typst` CLI (to be installed during implementation via Homebrew) alongside the already-installed `dot` (Graphviz) binary.
- No existing runtime code or external APIs are affected.

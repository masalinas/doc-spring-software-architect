# microservices-engineering-content Specification

## Purpose

Defines the distributed microservices engineering chapters (Chapters 7–11) covering communication, concurrency, resilience, event-driven patterns, API documentation, security, observability, distributed tracing, and testing/architecture governance for Spring Boot 3.5 on Java 21 LTS.

## Requirements

### Requirement: Synchronous, non-blocking, and asynchronous communication models
Chapter 7 SHALL compare blocking synchronous, non-blocking synchronous, and asynchronous communication, contrasting Spring Boot 3.5 `RestClient` (and `@HttpExchange`) vs. `WebClient`, `@EnableAsync`/`@Async`, and Java 21 Virtual Threads (`spring.threads.virtual.enabled=true` and pinning caveats) using `order-service`.

#### Scenario: Architect chooses the right HTTP client and concurrency model
- **WHEN** an architect evaluates `RestClient` + Virtual Threads vs. `WebClient` (WebFlux) vs. `@Async`
- **THEN** Chapter 7 provides a clear decision guide, diagrams, best practices with rationale, and realistic Java 21 / Spring Boot 3.5 examples for each mechanism

### Requirement: Resilience, error standardization, and event-driven reliability
Chapter 7 SHALL explain Resilience4j patterns (timeouts, retries, circuit breaker, bulkhead), RFC 9457 `ProblemDetail` error handling via `@RestControllerAdvice`, and inter-service event-driven messaging (Kafka/RabbitMQ, idempotency, Transactional Outbox, Dead Letter Queues) for `order-service`.

#### Scenario: Error handling and event reliability follow production standards
- **WHEN** an architect configures inter-service calls and event publication for `order-service`
- **THEN** Chapter 7 demonstrates Resilience4j configuration, `@RestControllerAdvice` returning RFC 9457 `ProblemDetail`, and the Transactional Outbox pattern with idempotent consumption

### Requirement: OpenAPI 3 API documentation
Chapter 8 SHALL document contract-first vs. code-first OpenAPI 3 workflows using Springdoc OpenAPI in Spring Boot 3.5, including best practices for versioning, schema annotations, error response documentation (`ProblemDetail`), security schemes, and examples for `order-service`.

#### Scenario: Architect standardizes OpenAPI documentation
- **WHEN** an architect reviews Chapter 8
- **THEN** they find complete Springdoc configuration, annotated controller/DTO examples without cluttering domain models, and API documentation best practices

### Requirement: Microservices security baseline
Chapter 9 SHALL cover OAuth2 Resource Server / JWT validation with Spring Security in Spring Boot 3.5, stateless filter chain configuration, security context propagation across downstream HTTP calls, and securing Spring Boot Actuator endpoints.

#### Scenario: Architect secures REST APIs and Actuator endpoints
- **WHEN** an architect configures security for `order-service`
- **THEN** Chapter 9 provides a stateless `SecurityFilterChain` example, JWT claim/scope mapping, and separation of public health probes from protected management endpoints

### Requirement: Observability and distributed tracing
Chapter 10 SHALL cover the three pillars of observability in Spring Boot 3.5 using Spring Boot Actuator (health groups, Kubernetes liveness/readiness probes, info/metrics endpoints), Micrometer (custom business metrics, timers, cardinality best practices), and distributed tracing with Actuator + Micrometer Tracing / OpenTelemetry (OTLP export, W3C Trace Context propagation, structured log correlation with `traceId`/`spanId`).

#### Scenario: Architect instruments metrics and end-to-end distributed traces
- **WHEN** an architect configures observability for `order-service`
- **THEN** Chapter 10 provides YAML configuration, custom Micrometer meter examples, OpenTelemetry bridge/OTLP setup, a trace propagation diagram across services, and best practices (sampling, high-cardinality avoidance)

### Requirement: Testing strategy and automated architecture governance
Chapter 11 SHALL define the testing pyramid per architecture (pure unit tests without Spring context in Hexagonal vs. service/slice tests in Layered), Spring Boot test slices (`@WebMvcTest`, `@DataJpaTest`), integration testing with Testcontainers (`@ServiceConnection`), and automated architecture enforcement with ArchUnit rules.

#### Scenario: Architect enforces architectural boundaries in CI
- **WHEN** an architect implements automated architecture checks for `order-service`
- **THEN** Chapter 11 provides concrete ArchUnit test examples validating layer dependencies and hexagonal isolation (domain free of Spring/JPA dependencies), plus Testcontainers integration test examples

#import "../theme.typ": *

#heading(level: 1, numbering: none, outlined: true, bookmarked: true)[Executive Summary]

This reference guide is written for *software architects, tech leads, and senior engineers* who design, review, and govern microservices built on *Java 21 LTS* and *Spring Boot 3.5*. Rather than serving as an introductory Spring tutorial, it acts as an architectural decision and standardization manual explaining *which architecture and pattern to choose, where every artifact belongs, how it integrates cleanly with Spring Boot, and why* each best practice reduces long-term operational and evolutionary risk.

== What This Guide Covers

The document is organized into two complementary parts:

+ *Part I — Internal Architecture & Design (Chapters 1 to 6)*:
  - Architecture-agnostic engineering principles and the rationale behind each one.
  - An in-depth comparison of *Horizontal Layered Architecture*, *Vertical Layered Architecture (Vertical Slice)*, and *Hexagonal Architecture (Ports and Adapters)*: when to apply each style, a complete artifact catalog (classes, interfaces, abstract classes, `record` types, rich non-anemic entities), scaffolding, and Spring Boot 3.5 integration.
  - An architectural decision matrix, pragmatic usage of *Lombok* and *MapStruct*, and persistence and transaction management (`@Transactional`, JPA vs. JDBC, Flyway).
+ *Part II — Distributed Microservices Engineering (Chapters 7 to 11)*:
  - Blocking synchronous, non-blocking synchronous, and asynchronous communication: `RestClient` vs. `WebClient`, `@EnableAsync` / `@Async`, Java 21 *Virtual Threads*, resilience with *Resilience4j*, standardized errors with `ProblemDetail` (RFC 9457), and *Event-Driven* messaging (Kafka/RabbitMQ, idempotency, *Transactional Outbox*, DLQ).
  - API documentation with *OpenAPI 3 / Springdoc*, security with *OAuth2 Resource Server / JWT*, and securing Actuator endpoints.
  - Observability and distributed tracing with *Spring Boot Actuator*, *Micrometer*, and *OpenTelemetry*, closing with testing strategy (Testcontainers) and automated architecture governance using *ArchUnit*.

== Unifying Domain Thread: `order-service`

To avoid abstract comparisons, every chapter works through a single realistic microservice: *`order-service`* (Order Management). Its primary workflow — *Create Order (`CreateOrder`)* — exercises real production challenges:

- Accepts an HTTP `POST /api/v1/orders` request with customer and order line items.
- Enforces business rules (domain invariants, valid totals, state transitions).
- Synchronously validates and reserves inventory against `inventory-service` over HTTP.
- Persists the order transactionally in PostgreSQL.
- Reliably publishes an `OrderCreated` event to a message broker for billing and notifications.

Seeing the exact same use case implemented in Horizontal Layered, Vertical Layered, and Hexagonal architectures makes it immediately clear where complexity shifts, which problems each approach solves, and what trade-offs it introduces.

#architecture-note(title: "Document Navigation")[
  This PDF includes two synchronized navigation indices: the *internal Table of Contents* on the following pages (with clickable links to every section) and the *external PDF outline (Bookmarks)* accessible from your PDF viewer's sidebar to jump directly to any chapter or subsection.
]

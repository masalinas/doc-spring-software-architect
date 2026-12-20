# architecture-reference-content Specification

## Purpose

Defines the architectural reference content (Chapters 1–6) that guides software architects in designing Spring Boot 3.5 microservices on Java 21 LTS across Horizontal Layered, Vertical Layered, and Hexagonal architectures using `order-service` as a unified domain example.

## Requirements

### Requirement: Cross-cutting best practices with architectural rationale
Chapter 1 SHALL document architecture-agnostic best practices for Spring Boot 3.5 microservices (constructor injection, immutability, explicit boundaries, configuration externalization, fail-fast validation, separation of transport/domain/persistence models) and explicitly explain *why* each practice matters.

#### Scenario: Every cross-cutting best practice includes rationale
- **WHEN** an architect reads Chapter 1
- **THEN** each best practice is paired with its underlying rationale ("por qué") and contrasted with the corresponding anti-pattern

### Requirement: Horizontal vs. Vertical Layered Architecture guidance
Chapter 2 SHALL explain when to choose Horizontal Layered (package-by-layer) versus Vertical Layered (package-by-feature / vertical slice), enumerate every artifact type (classes, interfaces, abstract classes), define each artifact's mission, show complete scaffolding for `order-service`, and detail how Spring Boot integrates with each artifact.

#### Scenario: Decision criteria and artifact catalog for Layered architectures
- **WHEN** an architect consults Chapter 2 to design a layered microservice
- **THEN** they find explicit selection criteria for horizontal vs. vertical organization, a complete package tree for both variants of `order-service`, the role of classes/interfaces/abstract classes in each layer, Spring Boot stereotypes/annotations (`@RestController`, `@Service`, `@Repository`, etc.), diagrams, and Java 21 code examples

### Requirement: Hexagonal Architecture (Ports and Adapters) deep dive
Chapter 3 SHALL detail Hexagonal Architecture for `order-service`, including complete scaffolding, the mission of every artifact, domain model types (Java `record` for immutable Value Objects/DTOs/Commands vs. rich non-anemic domain entities encapsulating invariants), Use Cases, Input/Output Ports, Primary/Secondary Adapters, and clean wiring with Spring Boot without leaking framework annotations into the domain.

#### Scenario: Framework-free domain and Spring Boot wiring in Hexagonal
- **WHEN** an architect consults Chapter 3
- **THEN** they see the exact package layout (`domain`, `application`, `infrastructure`), clear distinctions between `record` and rich non-anemic models, explicit Port interfaces and Adapter implementations, a Spring `@Configuration` wiring example that keeps the domain pure, and dependency-inversion diagrams

### Requirement: Comparative architectural decision matrix
Chapter 4 SHALL provide a side-by-side comparison matrix and decision flowchart across Horizontal Layered, Vertical Layered, and Hexagonal architectures evaluating complexity, team size, domain richness, testability, onboarding cost, and evolution path.

#### Scenario: Architect selects an architecture based on project constraints
- **WHEN** an architect reviews Chapter 4
- **THEN** they can map concrete project attributes (CRUD vs. complex domain, service lifespan, team topology) to a recommended architecture with documented trade-offs

### Requirement: Complementary libraries per architecture
Chapter 5 SHALL explain when and why to use Lombok and MapStruct across Horizontal Layered, Vertical Layered, and Hexagonal architectures, including trade-offs with Java 21 `record`, JPA entities (`@Data` pitfalls), and pure domain modules.

#### Scenario: Library guidance distinguishes safe usage from anti-patterns
- **WHEN** an architect reviews Chapter 5
- **THEN** they find concrete MapStruct mapper examples for DTO/Domain/Entity conversion, Lombok best practices and pitfalls (e.g., avoiding `@Data` on JPA entities and redundant Lombok on `record`), and a per-architecture adoption table

### Requirement: Persistence and transaction management across architectures
Chapter 6 SHALL specify where `@Transactional` belongs in Layered versus Hexagonal architectures (without coupling the Hexagonal domain to Spring), compare Spring Data JPA vs. Spring Data JDBC, and cover versioned schema migrations with Flyway/Liquibase and best practices.

#### Scenario: Transaction boundaries respect architectural isolation
- **WHEN** an architect implements persistence for `order-service`
- **THEN** Chapter 6 provides concrete transactional boundary patterns for both Layered and Hexagonal architectures, read-only transaction optimization (`readOnly = true`), and Flyway migration structure

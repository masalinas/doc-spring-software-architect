#import "theme.typ": *

#show: apply-theme.with(
  title: "Microservices Architecture in Spring Boot 3.5",
  author: "Miguel Angel Salinas Gancedo",
  version: doc-version,
  lang: "en",
  region: "US",
  header-left: "Reference Guide · Microservices in Spring Boot 3.5",
  footer-left: [Software Architecture · `order-service` Domain],
  page-label: "Page",
  of-label: "of",
  chapter-label: "CHAPTER",
  keywords: (
    "Spring Boot 3.5",
    "Java 21",
    "Microservices",
    "Hexagonal Architecture",
    "Layered Architecture",
    "Virtual Threads",
    "OpenTelemetry",
    "ArchUnit",
  ),
)

// ============================================================================
// COVER PAGE
// ============================================================================
#cover-page(
  title: "Microservices Architecture in Spring Boot 3.5",
  subtitle: "A deep-dive reference guide on horizontal and vertical layered architectures, hexagonal architecture, communication, resilience, observability, and technical governance.",
  edition: "2026 Edition · Technical Reference",
  stack: "Java 21 LTS · Spring Boot 3.5 · OpenAPI 3 · OpenTelemetry",
  domain: "Unified domain: order-service (Orders, Inventory, and Events)",
  author: "Miguel Angel Salinas Gancedo",
  author-email: "masalinas.gancedo@gmail.com",
  badge: "REFERENCE GUIDE FOR SOFTWARE ARCHITECTS",
  scope-heading: "TECHNICAL SCOPE OF THIS GUIDE",
  card-arch-title: "Architectures Compared",
  card-arch-body: "Horizontal Layered, Vertical Layered (Vertical Slice), and Hexagonal Architecture (Ports and Adapters) with a decision matrix.",
  card-eng-title: "Microservices Engineering",
  card-eng-body: "RestClient, WebClient, Virtual Threads, Resilience4j, ProblemDetail, Outbox/Events, OpenAPI, OAuth2/JWT, Actuator, Micrometer, OpenTelemetry, and ArchUnit.",
  card-stack-title: "Technology Baseline",
  card-domain-title: "Unified Example",
)

// ============================================================================
// FRONT MATTER (Roman numerals: i, ii, iii...; unnumbered headings)
// ============================================================================
#set page(numbering: "i")
#set heading(numbering: none)
#counter(page).update(1)

#include "chapters_en/00-executive-summary.typ"

#pagebreak()
#heading(level: 1, numbering: none, outlined: false, bookmarked: true)[Table of Contents]
#outline(
  title: none,
  depth: 3,
  indent: 1.4em,
)

// ============================================================================
// MAIN BODY (Arabic numerals: 1, 2, 3...; numbered chapters)
// ============================================================================
#pagebreak()
#set page(numbering: "1")
#set heading(numbering: "1.1.1")
#counter(page).update(1)
#counter(heading).update(0)

// Chapters will be enabled as they are translated
#include "chapters_en/01-cross-cutting-principles.typ"
#include "chapters_en/02-layered-architecture.typ"
#include "chapters_en/03-hexagonal-architecture.typ"
#include "chapters_en/04-decision-matrix.typ"
#include "chapters_en/05-complementary-libraries.typ"
#include "chapters_en/06-persistence-transactions.typ"
#include "chapters_en/07-communication-resilience-events.typ"
#include "chapters_en/08-openapi-documentation.typ"
#include "chapters_en/09-microservices-security.typ"
#include "chapters_en/10-observability-tracing.typ"
#include "chapters_en/11-testing-governance-archunit.typ"

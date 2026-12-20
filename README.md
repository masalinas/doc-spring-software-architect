!(SpringBoot Image)[./dist/guia-arquitectura-microservicios-springboot-3.5_en.png]


# Software Architect Reference Guide: Microservices in Spring Boot 3.5

*Docs-as-Code* repository for the bilingual technical reference guide (**Spanish** and **English**, v1.2) on designing, developing, and governing microservices with **Java 21 LTS** and **Spring Boot 3.5**.

---

## Mission

Provide software architects and engineering teams with a **practical, rigorous, and reproducible technical reference** for making well-founded decisions when building microservices with Spring Boot 3.5.

Rather than covering patterns in isolation, the entire guide is built around a **unified domain (`order-service`: orders, inventory, and events)** that enables direct, real-code comparison across three architectural styles:

- **Horizontal Layered Architecture** (*package-by-layer*)
- **Vertical Layered Architecture** (*package-by-feature / Vertical Slice*)
- **Hexagonal Architecture** (*Ports and Adapters*)

Beyond structural styles, it covers the full production lifecycle of a microservice: cross-cutting principles, complementary libraries, persistence and transactions, synchronous/asynchronous communication and resilience, OpenAPI 3 contracts, security, distributed observability, and automated architecture governance.

---

## Tech Stack

### Publishing Pipeline (*Docs-as-Code*)

| Component | Technology | Role in the Project |
| :--- | :--- | :--- |
| **Editorial typesetting** | [Typst](https://typst.app/) (`>= 0.12`) | Typesetting of the master documents (`src/main.typ`, `src/main_en.typ`) and shared editorial theme (`src/theme.typ`). |
| **Vector diagrams** | [Graphviz](https://graphviz.org/) (`dot`) | Generation of `.svg` technical vector diagrams from declarative `.dot` sources (in ES and EN). |
| **Build automation** | GNU Make (`Makefile`) | Orchestration of diagram compilation, per-language PDF generation, and validation checks. |
| **Automated validation** | Python 3 (stdlib) | Verification of PDF integrity, page count, and sidebar bookmarks (`/Outlines`) via `scripts/verify_pdf.py`. |
| **Change management** | OpenSpec (`openspec/`) | Structured specification and traceability for the evolution of the guide. |

### Technology Stack Covered by the Guide

- **Language & Framework:** Java 21 LTS, Spring Boot 3.5
- **Mapping & Productivity:** MapStruct, pragmatic Lombok usage alongside Java 21 `record` types
- **Persistence & Data:** Spring Data JPA / Hibernate, transactions (`@Transactional`), Flyway, *Transactional Outbox* pattern
- **Communication & Resilience:** REST / HTTP Clients, event-driven messaging, Resilience4j
- **Contracts & Security:** OpenAPI 3 / SpringDoc, Spring Security, OAuth2 / JWT
- **Observability & Quality:** OpenTelemetry, Micrometer, distributed tracing, Testcontainers, and **ArchUnit**

---

## Deliverables

The project produces two complete, distribution-ready PDF editions, automatically validated via `make check-all`:

| Edition | Generated File | Pages | PDF Bookmarks (`/Outlines`) | Approx. Size |
| :--- | :--- | :---: | :---: | :---: |
| **Spanish (v1.2)** | `dist/guia-arquitectura-microservicios-springboot-3.5.pdf` | 44 | 89 entries | ~980 KB |
| **English (v1.2)** | `dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf` | 43 | 89 entries | ~945 KB |

### What Each Edition Includes

- **12 content modules:** Executive Summary (`00`) + 11 technical chapters (`01` to `11`):
  1. Cross-cutting principles and best practices
  2. Layered architecture: horizontal vs. vertical
  3. Hexagonal architecture (ports and adapters)
  4. Architectural decision matrix
  5. Complementary libraries
  6. Persistence and transactions
  7. Communication, resilience, and events
  8. API documentation with OpenAPI 3
  9. Microservices security
  10. Observability and distributed tracing
  11. Testing and architectural governance with ArchUnit
- **6 SVG vector diagrams per language** (12 `.dot` source files):
  1. Horizontal vs. vertical layers
  2. Hexagonal architecture
  3. Architectural decision flow
  4. Communication and resilience
  5. *Transactional Outbox*
  6. Distributed tracing with OpenTelemetry
- **Professional navigation:** editorial cover page, Roman numerals in front matter and Arabic numerals in the main body, **clickable Table of Contents**, and automatically verified **PDF sidebar bookmarks**.

---

## Requirements and Build

### Prerequisites

- **Typst** (`typst` >= 0.12 in `PATH` or at `./.tools/typst`)
- **Graphviz** (`dot` in `PATH`)
- **Python 3** (only required for validation with `make check`, no external dependencies)

### Commands

```bash
# Build Spanish edition (ES)
make pdf

# Build English edition (EN)
make pdf-en

# Build both editions (ES + EN)
make pdf-all

# Clean, rebuild both editions, and validate PDF structure + bookmarks
make clean && make check-all
```

---

## Project Structure

```text
.
├── Makefile                # Build and verification automation
├── diagrams/               # Graphviz (.dot) sources in Spanish
│   └── en/                 # Graphviz (.dot) sources in English
├── openspec/               # Project specifications and change tracking
├── scripts/
│   └── verify_pdf.py       # Automated validation of PDF pages and bookmarks
└── src/
    ├── main.typ            # Master document (ES)
    ├── main_en.typ         # Master document (EN)
    ├── theme.typ           # Shared editorial theme and version (v1.2)
    ├── chapters/           # Chapters in Spanish (00 to 11)
    └── chapters_en/        # Chapters in English (00 to 11)
```

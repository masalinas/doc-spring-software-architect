# english-edition-publishing Specification

## Purpose

Defines the English-language edition of the Spring Boot 3.5 / Java 21 LTS microservices architecture reference guide, ensuring full translation parity, localized diagrams and PDF chrome, dual navigation indices, and side-by-side coexistence with the Spanish edition.

## Requirements

### Requirement: English PDF output with `_en` suffix alongside Spanish edition
The build system SHALL compile the English edition into `dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf` via a dedicated build command without modifying or overwriting the Spanish PDF (`dist/guia-arquitectura-microservicios-springboot-3.5.pdf`).

#### Scenario: Building both editions produces two independent PDFs
- **WHEN** the Spanish and English PDF build targets are executed
- **THEN** both `dist/guia-arquitectura-microservicios-springboot-3.5.pdf` and `dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf` exist and pass structure and bookmark verification

### Requirement: Complete English localization of front matter, chrome, and navigation
The English PDF SHALL present all cover page elements, Executive Summary, internal Table of Contents, running headers/footers, page numbers ("Page X of Y"), chapter labels ("CHAPTER N"), callout titles, and external PDF sidebar bookmarks in idiomatic technical English with `lang: "en"`.

#### Scenario: PDF sidebar bookmarks and internal TOC are fully in English
- **WHEN** `dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf` is opened in a PDF viewer
- **THEN** the internal Table of Contents and the hierarchical sidebar bookmarks display English titles for the Executive Summary, Table of Contents, and all 11 chapters and subsections

### Requirement: Translated vector diagrams
All 6 architectural and engineering vector diagrams SHALL be translated into English and embedded cleanly into their corresponding English chapters without clipping or text overflow.

#### Scenario: English diagrams render cleanly as SVGs
- **WHEN** the English diagram build target is executed
- **THEN** all 6 English `.dot` diagrams compile to SVG with zero warnings and are embedded in the English PDF

### Requirement: Full chapter translation parity on Java 21 LTS and Spring Boot 3.5
The English edition SHALL faithfully translate the Executive Summary and all 11 chapters (including tables, callouts, and code comments) while preserving all Java 21 / Spring Boot 3.5 technical accuracy, code identifiers, and `order-service` examples.

#### Scenario: All 11 chapters preserve technical parity with the Spanish edition
- **WHEN** an architect reads Chapters 1 through 11 of the English PDF
- **THEN** every architectural pattern, decision matrix, Spring Boot 3.5 configuration, Resilience4j/Outbox/OpenAPI/OAuth2/OTel/ArchUnit example, and rationale callout matches the depth and accuracy of the Spanish edition

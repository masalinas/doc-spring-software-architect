# pdf-header-versioning Specification

## Purpose

Defines the synchronized document version display in the running page header of both the Spanish and English PDF editions of the Spring Boot 3.5 microservices architecture reference guide.

## Requirements

### Requirement: Document version displayed in running PDF header
Both the Spanish PDF (`dist/guia-arquitectura-microservicios-springboot-3.5.pdf`) and the English PDF (`dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf`) SHALL display the document version in the running header of all non-cover pages, initialized to `1.2`.

#### Scenario: Running header shows version 1.2 in both editions
- **WHEN** both PDFs are compiled and any front-matter or body page (excluding the cover page) is inspected
- **THEN** the running header displays `v1.2` alongside the existing header metadata

#### Scenario: Cover page remains free of running header
- **WHEN** page 1 (cover page) of either PDF is inspected
- **THEN** no running header is rendered on the cover page

### Requirement: Single synchronized version across both editions
Both editions SHALL draw their initial version (`1.2`) from a single shared default so Spanish and English PDFs remain synchronized unless explicitly overridden.

#### Scenario: Updating the shared version updates both PDFs
- **WHEN** the shared document version constant is updated and both PDFs are rebuilt
- **THEN** both the Spanish and English PDFs render the updated version in their running headers

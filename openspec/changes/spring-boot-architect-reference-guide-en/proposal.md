# Proposal

## Why

The Spring Boot 3.5 / Java 21 LTS microservices architecture reference guide currently exists only in Spanish (`dist/guia-arquitectura-microservicios-springboot-3.5.pdf`). International engineering teams and English-speaking architects need the exact same deep-dive reference manual, diagrams, and code commentary in English while keeping the original Spanish edition intact and independently buildable.

## What Changes

- Add an English localization layer to the Typst publishing pipeline without breaking or overwriting the Spanish edition:
  - Parameterize `src/theme.typ` (or provide localized defaults for `lang: "en"`, headers, footers, chapter label `CHAPTER`, callout default titles, and cover badge).
  - Create English master document `src/main_en.typ` with English cover page, Executive Summary, internal Table of Contents, and native PDF sidebar bookmarks.
- Translate all 6 Graphviz `.dot` diagrams into English (`diagrams/en/*.dot` -> `diagrams/build/en/*.svg`) preserving the unified visual palette and layout.
- Translate the Executive Summary and all 11 reference chapters into idiomatic technical English under `src/chapters_en/` (`00-executive-summary.typ` through `11-testing-governance-archunit.typ`), translating prose, tables, callouts, and code comments while keeping all Java 21 / Spring Boot 3.5 identifiers, annotations, and `order-service` examples technically identical.
- Extend `Makefile` with `diagrams-en`, `pdf-en`, `check-en`, and `all` targets so `make pdf-en` builds **`dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf`** and `make check-en` validates its page count and hierarchical PDF sidebar bookmarks via `scripts/verify_pdf.py`.
- Update `README.md` to document both Spanish and English build commands and output PDFs.

## Capabilities

### New Capabilities

- `english-edition-publishing`: Complete English-language edition of the Spring Boot 3.5 microservices architecture reference guide, including localized Typst theme chrome, translated Graphviz vector diagrams, translated Executive Summary and Chapters 1–11, and reproducible Makefile build/verification producing `dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf`.

### Modified Capabilities

*(None — the Spanish edition remains unchanged in behavior and output path.)*

## Impact

- Adds `src/main_en.typ`, `src/chapters_en/*.typ`, and `diagrams/en/*.dot`.
- Updates `src/theme.typ` (backward-compatible localization parameters), `Makefile` (new `*-en` targets), and `README.md`.
- Produces a new artifact `dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf` alongside the existing `dist/guia-arquitectura-microservicios-springboot-3.5.pdf`.
- Note on naming: OpenSpec CLI enforces kebab-case without underscores for change directory names (`spring-boot-architect-reference-guide-en`), while the generated PDF artifact uses the requested `_en` suffix (`guia-arquitectura-microservicios-springboot-3.5_en.pdf`).

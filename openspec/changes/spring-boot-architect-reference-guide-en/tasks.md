# Tasks

## 1. Localization of Theme, Master Document & Build Pipeline

- [x] 1.1 Parameterize `src/theme.typ` with backward-compatible localization options (`lang`, `region`, running header/footer labels, `chapter-label`, `page-label`, `of-label`, cover badge/cards) and English callout wrappers (`best-practice`, `anti-pattern`, `why-it-matters`, `architecture-note`); verify Spanish build (`make pdf`) still compiles with zero warnings
- [x] 1.2 Create `src/main_en.typ`, `src/chapters_en/00-executive-summary.typ`, and extend `Makefile` with `diagrams-en`, `pdf-en`, `check-en`, `pdf-all`, and `check-all` targets outputting `dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf`; verify `make pdf-en` compiles the English front matter cleanly

## 2. English Vector Diagrams (Graphviz)

- [x] 2.1 Translate all 6 Graphviz diagrams into `diagrams/en/*.dot` (`01` through `06`) preserving the unified palette and layout; verify `make diagrams-en` renders all 6 SVGs into `diagrams/build/en/` with zero warnings

## 3. English Chapters 1–6 (Architecture Reference)

- [x] 3.1 Translate Chapters 1–3 into `src/chapters_en/01-cross-cutting-principles.typ`, `02-layered-architecture.typ`, and `03-hexagonal-architecture.typ` (including code comments and English SVG diagram references); verify `make pdf-en` compiles cleanly
- [x] 3.2 Translate Chapters 4–6 into `src/chapters_en/04-decision-matrix.typ`, `05-complementary-libraries.typ`, and `06-persistence-transactions.typ`; verify `make pdf-en` compiles cleanly

## 4. English Chapters 7–11 (Microservices Engineering)

- [x] 4.1 Translate Chapters 7–9 into `src/chapters_en/07-communication-resilience-events.typ`, `08-openapi-documentation.typ`, and `09-microservices-security.typ` (referencing English SVG diagrams); verify `make pdf-en` compiles cleanly
- [x] 4.2 Translate Chapters 10–11 into `src/chapters_en/10-observability-tracing.typ` and `11-testing-governance-archunit.typ` (referencing English OTel SVG diagram); verify `make pdf-en` compiles cleanly

## 5. Verification & Documentation

- [x] 5.1 Run `make clean && make check-all` and verify both `dist/guia-arquitectura-microservicios-springboot-3.5.pdf` and `dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf` build cleanly and pass `scripts/verify_pdf.py` with full English sidebar bookmarks on the `_en` PDF
- [x] 5.2 Update `README.md` to document English build targets (`make pdf-en`, `make check-en`, `make check-all`) and verify documented commands execute cleanly

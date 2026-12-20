# Design

## Context

See `proposal.md` for motivation and scope. The repository already contains a complete Spanish edition built with Typst (`src/main.typ`, `src/theme.typ`, `src/chapters/00..11*.typ`), Graphviz diagrams (`diagrams/*.dot`), a `Makefile`, and a PDF verification script (`scripts/verify_pdf.py`).

## Goals / Non-Goals

**Goals:**
- Keep a single shared editorial visual system (`src/theme.typ`) parameterized by language (`lang: "es"` default vs. `lang: "en"`) so typography, colors, callouts, and cover design stay 100% consistent across both editions.
- Keep Spanish and English content sources cleanly separated (`src/chapters/` vs. `src/chapters_en/`, `diagrams/` vs. `diagrams/en/`) so each edition can be built independently or together.
- Produce the English PDF at `dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf` and validate it with the existing `scripts/verify_pdf.py`.

**Non-Goals:**
- Introducing external i18n frameworks or gettext pipelines (plain modular Typst files per language are simpler, cleaner, and easier to edit).
- Changing any Spanish text, Spanish diagram labels, or the Spanish output PDF path.

## Decisions

### 1. Backward-Compatible Localization in `src/theme.typ`
- **Decision**: Add optional localization parameters with Spanish defaults to `apply-theme`, `cover-page`, and callout helpers (or pass localized strings/titles from `src/main_en.typ` and `src/chapters_en/*.typ`):
  - `apply-theme(title: ..., author: ..., lang: "es", region: "ES", header-left: ..., footer-left: ..., page-label: "Página", of-label: "de", chapter-label: "CAPÍTULO", ...)`
  - `cover-page(..., badge: "DOCUMENTO DE REFERENCIA...", scope-heading: "ALCANCE TÉCNICO...", cards: ...)`
  - English callout wrappers in `src/theme.typ` (`best-practice`, `anti-pattern`, `why-it-matters`, `architecture-note`) delegating to `callout(...)`.
- **Rationale**: Zero breaking changes to `src/main.typ` or `src/chapters/*.typ`, and zero duplication of styling rules.

### 2. Directory Layout for the English Edition
```text
doc-spring-software-architect/
├── diagrams/
│   ├── *.dot                       # Spanish diagrams (unchanged)
│   ├── en/*.dot                    # English diagrams (6 files)
│   └── build/
│       ├── *.svg                   # Compiled Spanish SVGs
│       └── en/*.svg                # Compiled English SVGs
├── src/
│   ├── theme.typ                   # Shared visual system (ES default + EN params/wrappers)
│   ├── main.typ                    # Spanish master (unchanged)
│   ├── main_en.typ                 # English master
│   ├── chapters/                   # Spanish chapters (unchanged)
│   └── chapters_en/                # English chapters (00 to 11)
└── dist/
    ├── guia-arquitectura-microservicios-springboot-3.5.pdf
    └── guia-arquitectura-microservicios-springboot-3.5_en.pdf
```

### 3. Makefile Targets
- Keep `make pdf` and `make check` working identically for the Spanish edition.
- Add `make diagrams-en`, `make pdf-en`, `make check-en`, and `make pdf-all` / `make check-all`.

## Risks / Trade-offs

- **[Untranslated Spanish strings leaking into English headers/callouts/diagrams]** -> Parameterize all hardcoded Spanish strings in `src/theme.typ` (cover badge, scope cards, running header/footer, `CAPÍTULO`, `Página X de Y`) and verify generated English PDF bookmarks and text.
- **[Graphviz node text width differences in English]** -> Recompile all 6 `diagrams/en/*.dot` files and verify zero warnings and balanced line breaks (`\n`).

# Proposal

## Why

Readers and architects distributing or printing the Spanish and English PDF reference guides currently cannot see the document version in the running page header, making it hard to verify whether two copies match the same release. Adding a shared document version (`1.2`) to the running header of both PDFs ensures immediate version traceability on every content page.

## What Changes

- Add a `version` parameter (initialized to `"1.2"`) to `apply-theme` in `src/theme.typ` and render it clearly in the running page header (e.g., `v1.2 · Java 21 LTS`) across all non-cover pages.
- Configure the shared initial document version (`1.2`) in both `src/main.typ` (Spanish edition) and `src/main_en.typ` (English edition) so both PDFs always stay aligned on version `1.2`.
- Recompile and verify both PDFs (`dist/guia-arquitectura-microservicios-springboot-3.5.pdf` and `dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf`) using `make check-all`.

## Capabilities

### New Capabilities

- `pdf-header-versioning`: Displays a configurable, synchronized document version (initialized to `1.2`) in the running header of both Spanish and English PDF editions.

### Modified Capabilities

*(None — no main specs exist in `openspec/specs/` yet.)*

## Impact

- Updates `src/theme.typ`, `src/main.typ`, and `src/main_en.typ`.
- Rebuilds `dist/guia-arquitectura-microservicios-springboot-3.5.pdf` and `dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf`.
- No changes to chapters, diagrams, or external dependencies.

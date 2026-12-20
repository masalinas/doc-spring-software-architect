# Design

## Context

See `proposal.md` for motivation and scope. Currently, `src/theme.typ` renders the running page header with `header-left` on the left and `Java 21 LTS` on the right, with no document version indicator. Both `src/main.typ` (Spanish) and `src/main_en.typ` (English) import `src/theme.typ`.

## Goals / Non-Goals

**Goals:**
- Define a single shared version constant (`#let doc-version = "1.2"`) in `src/theme.typ` so both editions stay synchronized at `1.2` by default.
- Render the version (`v1.2`) cleanly in the right-hand side of the running header (`v1.2 · Java 21 LTS`) on all non-cover pages of both PDFs.
- Keep the cover page free of running headers.

**Non-Goals:**
- Changing PDF output filenames to include the version string.
- Adding Git-commit-based dynamic versioning or external build scripts.

## Decisions

### 1. Single Source of Truth in `src/theme.typ`
- **Decision**: Export `#let doc-version = "1.2"` in `src/theme.typ` and accept `version: doc-version` in `apply-theme(...)`. Render `[v#version · Java 21 LTS]` in the right cell of the running header grid.
- **Rationale**: Prevents version drift between `src/main.typ` and `src/main_en.typ` while still allowing an explicit override if ever needed.
- **Alternatives considered**: Hardcoding `"1.2"` separately in `src/main.typ` and `src/main_en.typ` (risk of drift).

## Risks / Trade-offs

- **[Header line wrapping if header-left + right text is too wide]** -> Right cell `[v1.2 · Java 21 LTS]` is short (~18 chars) and fits comfortably on A4 width alongside `header-left` at `8pt`; verify clean compilation with `make check-all`.

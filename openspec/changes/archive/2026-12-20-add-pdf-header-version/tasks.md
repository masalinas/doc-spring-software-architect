# Tasks

## 1. Shared Header Version Implementation

- [x] 1.1 Add `#let doc-version = "1.2"` and `version: doc-version` parameter to `apply-theme` in `src/theme.typ`, rendering `v#version · Java 21 LTS` in the right side of the running page header (excluding cover page); verify `make pdf` compiles cleanly
- [x] 1.2 Pass `version: doc-version` explicitly (or inherit the shared `1.2` default) in `src/main.typ` and `src/main_en.typ` and confirm both editions stay aligned on version `1.2`

## 2. Build & Verification

- [x] 2.1 Run `make clean && make check-all` and verify both `dist/guia-arquitectura-microservicios-springboot-3.5.pdf` and `dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf` build with zero warnings, pass `scripts/verify_pdf.py`, and render `v1.2` in the running header

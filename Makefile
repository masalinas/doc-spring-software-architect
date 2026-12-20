TYPST := $(shell if [ -x ./.tools/typst ]; then echo ./.tools/typst; else command -v typst; fi)
DOT   := $(shell command -v dot)

DIAGRAM_SRC    := $(wildcard diagrams/*.dot)
DIAGRAM_SVG    := $(patsubst diagrams/%.dot,diagrams/build/%.svg,$(DIAGRAM_SRC))

DIAGRAM_EN_SRC := $(wildcard diagrams/en/*.dot)
DIAGRAM_EN_SVG := $(patsubst diagrams/en/%.dot,diagrams/build/en/%.svg,$(DIAGRAM_EN_SRC))

PDF_OUT    := dist/guia-arquitectura-microservicios-springboot-3.5.pdf
PDF_EN_OUT := dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf

.PHONY: all diagrams diagrams-en pdf pdf-en pdf-all clean check check-en check-all

all: pdf-all

diagrams/build:
	@mkdir -p diagrams/build

diagrams/build/en:
	@mkdir -p diagrams/build/en

diagrams/build/en/%.svg: diagrams/en/%.dot | diagrams/build/en
	@echo "[DOT]  $< -> $@"
	@$(DOT) -Tsvg $< -o $@

diagrams/build/%.svg: diagrams/%.dot | diagrams/build
	@echo "[DOT]  $< -> $@"
	@$(DOT) -Tsvg $< -o $@

diagrams: $(DIAGRAM_SVG)

diagrams-en: $(DIAGRAM_EN_SVG)

pdf: diagrams
	@mkdir -p dist
	@echo "[TYPST] Compiling $(PDF_OUT)..."
	@$(TYPST) compile --root . --no-pdf-tags src/main.typ $(PDF_OUT)
	@echo "[OK]   Generated $(PDF_OUT)"

pdf-en: diagrams-en
	@mkdir -p dist
	@echo "[TYPST] Compiling $(PDF_EN_OUT)..."
	@$(TYPST) compile --root . --no-pdf-tags src/main_en.typ $(PDF_EN_OUT)
	@echo "[OK]   Generated $(PDF_EN_OUT)"

pdf-all: pdf pdf-en

check: pdf
	@python3 scripts/verify_pdf.py $(PDF_OUT)

check-en: pdf-en
	@python3 scripts/verify_pdf.py $(PDF_EN_OUT)

check-all: check check-en

clean:
	@rm -rf diagrams/build dist

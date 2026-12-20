# pdf-publishing-pipeline Specification

## Purpose

Defines the reproducible PDF publishing pipeline that compiles modular documentation sources and vector diagrams into a print-ready Spanish reference guide with cover page, executive summary, internal table of contents, and native PDF sidebar bookmarks.

## Requirements

### Requirement: Reproducible PDF build
The publishing pipeline SHALL compile all modular chapter sources and diagram definitions into a single output PDF file via a single reproducible build command without manual post-processing.

#### Scenario: Clean build generates PDF and vector diagrams
- **WHEN** the build command is executed in a workspace with the required build tools installed
- **THEN** all diagram sources are rendered into vector graphics and embedded into the compiled PDF with exit code 0

#### Scenario: Broken diagram or syntax error fails the build
- **WHEN** a chapter source or diagram source contains invalid syntax
- **THEN** the build command exits with a non-zero status code and reports the failing file

### Requirement: Cover page and executive summary
The generated PDF SHALL open with a dedicated cover page (without page number or running header) followed by an executive summary section introducing the guide's scope, target audience, technology baseline (Java 21 LTS and Spring Boot 3.5), and unifying domain (`order-service`).

#### Scenario: Cover page and executive summary appear before Chapter 1
- **WHEN** the compiled PDF is opened from page 1
- **THEN** page 1 displays the title, subtitle, version/stack metadata, and visual cover layout, followed by the executive summary before the main chapters begin

### Requirement: Dual navigation indices (internal TOC and PDF sidebar bookmarks)
The generated PDF SHALL contain both an internal rendered Table of Contents with clickable page links and an external PDF document outline (bookmarks) hierarchically reflecting all chapters and sections so PDF viewers display a navigable sidebar tree.

#### Scenario: Internal Table of Contents links to chapters and sections
- **WHEN** a reader inspects the front matter after the executive summary
- **THEN** an internal Table of Contents lists numbered chapters and subsections with accurate page numbers and clickable internal links

#### Scenario: PDF sidebar displays hierarchical bookmarks
- **WHEN** the PDF is opened in a standard PDF viewer with the outline/bookmarks sidebar enabled
- **THEN** the sidebar displays a collapsible tree matching the document's chapter and section hierarchy

### Requirement: Editorial readability and visual consistency
The generated PDF SHALL use consistent typography, running headers/footers with page numbers on body pages, syntax-highlighted code blocks, non-overflowing tables, and distinct visual callouts for best practices, anti-patterns, and architectural rationale.

#### Scenario: Diagrams and code blocks render cleanly within page margins
- **WHEN** any page containing diagrams, tables, or code snippets is rendered
- **THEN** vector diagrams remain sharp at high zoom and content stays within page margins without clipping

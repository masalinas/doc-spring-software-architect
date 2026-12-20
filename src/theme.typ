// ============================================================================
// Tema editorial para la Guía de Referencia de Microservicios en Spring Boot 3.5
// ============================================================================

#let doc-version = "1.2"

#let navy        = rgb("#1B365D")
#let navy-dark   = rgb("#0F2342")
#let teal        = rgb("#0F766E")
#let teal-bg     = rgb("#F0FDFA")
#let blue-info   = rgb("#1D4ED8")
#let blue-bg     = rgb("#EFF6FF")
#let amber       = rgb("#B45309")
#let amber-bg    = rgb("#FFFBEB")
#let crimson     = rgb("#B91C1C")
#let crimson-bg  = rgb("#FEF2F2")
#let slate-text  = rgb("#1E293B")
#let slate-muted = rgb("#64748B")
#let slate-light = rgb("#F1F5F9")
#let slate-border = rgb("#CBD5E1")
#let code-bg     = rgb("#F8FAFC")

// ----------------------------------------------------------------------------
// Componentes de Callout reutilizables
// ----------------------------------------------------------------------------
#let callout(title, accent, bg, body) = {
  v(0.5em)
  block(
    width: 100%,
    fill: bg,
    stroke: (left: 3.5pt + accent, rest: 0.5pt + accent.lighten(65%)),
    radius: (right: 4pt, left: 0pt),
    inset: (x: 12pt, y: 9pt),
    breakable: true,
    [
      #text(weight: "bold", fill: accent, size: 9.5pt)[#title]
      #v(0.25em)
      #set text(size: 9.2pt, fill: slate-text)
      #body
    ]
  )
  v(0.5em)
}

#let buena-practica(title: "Buena Práctica", body) = {
  callout("✓  " + title, teal, teal-bg, body)
}

#let antipatron(title: "Anti-patrón a evitar", body) = {
  callout("✗  " + title, crimson, crimson-bg, body)
}

#let por-que(title: "¿Por qué importa?", body) = {
  callout("?  " + title, blue-info, blue-bg, body)
}

#let nota-arquitectura(title: "Nota de Arquitectura", body) = {
  callout("!  " + title, amber, amber-bg, body)
}

// English callout wrappers
#let best-practice(title: "Best Practice", body) = {
  callout("✓  " + title, teal, teal-bg, body)
}

#let anti-pattern(title: "Anti-Pattern to Avoid", body) = {
  callout("✗  " + title, crimson, crimson-bg, body)
}

#let why-it-matters(title: "Why It Matters", body) = {
  callout("?  " + title, blue-info, blue-bg, body)
}

#let architecture-note(title: "Architecture Note", body) = {
  callout("!  " + title, amber, amber-bg, body)
}

// ----------------------------------------------------------------------------
// Contenedor de diagramas vectoriales (Graphviz SVG)
// ----------------------------------------------------------------------------
#let diagrama(path, caption: none, width: 96%) = {
  v(0.6em)
  figure(
    block(
      width: 100%,
      fill: white,
      stroke: 0.6pt + slate-border,
      radius: 4pt,
      inset: 10pt,
      align(center, image(path, width: width))
    ),
    caption: if caption != none {
      text(size: 8.8pt, fill: slate-muted, style: "italic")[#caption]
    } else { none },
  )
  v(0.6em)
}

// ----------------------------------------------------------------------------
// Tabla estilizada de referencia
// ----------------------------------------------------------------------------
#let tabla-ref(columns: auto, headers: (), rows: ()) = {
  v(0.4em)
  set text(size: 8.8pt)
  table(
    columns: columns,
    inset: (x: 8pt, y: 6pt),
    align: left + horizon,
    stroke: (x: none, y: 0.5pt + slate-border),
    fill: (_, y) => if y == 0 { navy } else if calc.odd(y) { white } else { slate-light },
    table.header(
      ..headers.map(h => text(fill: white, weight: "bold", size: 8.8pt)[#h])
    ),
    ..rows.flatten()
  )
  v(0.5em)
}

// ----------------------------------------------------------------------------
// Portada profesional (sin numeración ni cabecera)
// ----------------------------------------------------------------------------
#let cover-page(
  title: "",
  subtitle: "",
  edition: "Edición 2026 · Guía de Referencia Técnica",
  stack: "Java 21 LTS · Spring Boot 3.5",
  domain: "Dominio hilo conductor: order-service",
  author: "Guía de Arquitectura de Software",
  author-email: none,
  badge: "DOCUMENTO DE REFERENCIA PARA ARQUITECTOS DE SOFTWARE",
  scope-heading: "ALCANCE TÉCNICO DE ESTA GUÍA",
  card-arch-title: "Arquitecturas Comparadas",
  card-arch-body: "Capas Horizontal, Capas Vertical (Vertical Slice) y Arquitectura Hexagonal (Puertos y Adaptadores) con matriz de decisión.",
  card-eng-title: "Ingeniería de Microservicios",
  card-eng-body: "RestClient, WebClient, Virtual Threads, Resilience4j, ProblemDetail, Outbox/Eventos, OpenAPI, OAuth2/JWT, Actuator, Micrometer, OpenTelemetry y ArchUnit.",
  card-stack-title: "Stack Baseline",
  card-domain-title: "Ejemplo Unificado",
) = {
  page(
    margin: 0pt,
    header: none,
    footer: none,
    numbering: none,
    fill: white,
  )[
    // Banda superior azul marino
    #block(
      width: 100%,
      height: 11.5cm,
      fill: navy-dark,
      inset: (x: 2.2cm, top: 2.2cm, bottom: 1.4cm),
    )[
      #box(
        fill: teal,
        inset: (x: 10pt, y: 5pt),
        radius: 3pt,
        text(fill: white, size: 9pt, weight: "bold", tracking: 1.2pt)[#badge]
      )
      #v(1.0cm)
      #text(fill: white, size: 28pt, weight: "bold", hyphenate: false)[#title]
      #v(0.5cm)
      #text(fill: rgb("#CBD5E1"), size: 13pt)[#subtitle]
      #v(0.7cm)
      #text(fill: white, size: 10.5pt, weight: "bold")[#author]
      #if author-email != none [
        #text(fill: rgb("#94A3B8"), size: 10pt)[ · ]
        #link("mailto:" + author-email)[#text(fill: rgb("#5EEAD4"), size: 10pt)[#author-email]]
      ]
    ]

    // Franja de acento teal
    #block(width: 100%, height: 6pt, fill: teal)[]

    // Cuerpo inferior de portada con tarjetas de metadatos
    #pad(x: 2.2cm, top: 1.6cm, bottom: 1.8cm)[
      #text(fill: navy, size: 11pt, weight: "bold", tracking: 0.6pt)[#scope-heading]
      #v(0.5cm)
      #grid(
        columns: (1fr, 1fr),
        gutter: 14pt,
        block(
          width: 100%,
          fill: slate-light,
          stroke: (left: 3pt + navy),
          inset: 12pt,
          radius: (right: 4pt),
        )[
          #text(fill: navy, weight: "bold", size: 9.5pt)[#card-arch-title]
          #v(0.25em)
          #text(fill: slate-text, size: 9pt)[#card-arch-body]
        ],
        block(
          width: 100%,
          fill: slate-light,
          stroke: (left: 3pt + teal),
          inset: 12pt,
          radius: (right: 4pt),
        )[
          #text(fill: teal, weight: "bold", size: 9.5pt)[#card-eng-title]
          #v(0.25em)
          #text(fill: slate-text, size: 9pt)[#card-eng-body]
        ],
        block(
          width: 100%,
          fill: slate-light,
          stroke: (left: 3pt + blue-info),
          inset: 12pt,
          radius: (right: 4pt),
        )[
          #text(fill: blue-info, weight: "bold", size: 9.5pt)[#card-stack-title]
          #v(0.25em)
          #text(fill: slate-text, size: 9pt)[#stack]
        ],
        block(
          width: 100%,
          fill: slate-light,
          stroke: (left: 3pt + amber),
          inset: 12pt,
          radius: (right: 4pt),
        )[
          #text(fill: amber, weight: "bold", size: 9.5pt)[#card-domain-title]
          #v(0.25em)
          #text(fill: slate-text, size: 9pt)[#domain]
        ],
      )

      #v(1fr)
      #line(length: 100%, stroke: 0.6pt + slate-border)
      #v(0.4cm)
      #grid(
        columns: (1fr, auto),
        align: (left, right + bottom),
        [
          #text(fill: navy, size: 10pt, weight: "bold")[#author]
          #if author-email != none [
            #linebreak()
            #link("mailto:" + author-email)[#text(fill: teal, size: 9pt)[#author-email]]
          ]
        ],
        text(fill: navy, size: 9.5pt, weight: "bold")[#edition],
      )
    ]
  ]
}

// ----------------------------------------------------------------------------
// Regla maestra de documento
// ----------------------------------------------------------------------------
#let apply-theme(
  title: "Arquitectura de Microservicios en Spring Boot 3.5",
  author: "Guía de Arquitectura de Software",
  version: doc-version,
  lang: "es",
  region: "ES",
  header-left: "Guía de Referencia · Microservicios en Spring Boot 3.5",
  footer-left: [Arquitectura de Software · Dominio `order-service`],
  page-label: "Página",
  of-label: "de",
  chapter-label: "CAPÍTULO",
  keywords: (
    "Spring Boot 3.5",
    "Java 21",
    "Microservicios",
    "Arquitectura Hexagonal",
    "Arquitectura por Capas",
    "Virtual Threads",
    "OpenTelemetry",
    "ArchUnit",
  ),
  body,
) = {
  set document(
    title: title,
    author: author,
    keywords: keywords,
  )

  set text(
    font: ("Helvetica Neue", "Libertinus Serif"),
    size: 9.8pt,
    fill: slate-text,
    lang: lang,
    region: region,
  )

  set par(
    leading: 0.65em,
    spacing: 0.85em,
    justify: true,
  )

  set page(
    paper: "a4",
    margin: (top: 2.3cm, bottom: 2.2cm, left: 2.0cm, right: 2.0cm),
    header: context {
      if counter(page).get().first() > 0 {
        set text(size: 8pt, fill: slate-muted)
        grid(
          columns: (1fr, auto),
          align: (left, right),
          [#header-left],
          [v#version],
        )
        v(-0.4em)
        line(length: 100%, stroke: 0.4pt + slate-border)
      }
    },
    footer: context {
      set text(size: 8pt, fill: slate-muted)
      line(length: 100%, stroke: 0.4pt + slate-border)
      v(-0.3em)
      grid(
        columns: (1fr, auto),
        align: (left, right),
        footer-left,
        [#page-label #counter(page).display("1 " + of-label + " 1", both: true)],
      )
    },
  )

  // Numeración jerárquica de títulos (genera bookmarks PDF automáticamente)
  set heading(numbering: "1.1.1", outlined: true, bookmarked: true)

  show heading.where(level: 1): it => {
    pagebreak(weak: true)
    v(0.4cm)
    block(width: 100%, below: 0.8cm)[
      #if it.numbering != none {
        text(size: 9.5pt, weight: "bold", fill: teal, tracking: 1pt)[
          #chapter-label #counter(heading).display("1")
        ]
        v(0.15cm)
      }
      #text(size: 19pt, weight: "bold", fill: navy)[#it.body]
      #v(0.2cm)
      #line(length: 100%, stroke: 1.5pt + navy)
    ]
  }

  show heading.where(level: 2): it => {
    v(0.6cm)
    block(breakable: false, below: 0.35cm)[
      #text(size: 13pt, weight: "bold", fill: navy)[
        #if it.numbering != none {
          text(fill: teal)[#counter(heading).display() ]
        }
        #it.body
      ]
    ]
  }

  show heading.where(level: 3): it => {
    v(0.4cm)
    block(breakable: false, below: 0.25cm)[
      #text(size: 10.8pt, weight: "bold", fill: teal)[
        #if it.numbering != none {
          [#counter(heading).display() ]
        }
        #it.body
      ]
    ]
  }

  // Bloques de código con resaltado y borde izquierdo
  show raw.where(block: true): it => {
    v(0.35em)
    block(
      width: 100%,
      fill: code-bg,
      stroke: (left: 2.5pt + navy, rest: 0.5pt + slate-border),
      radius: (right: 3pt),
      inset: (x: 0pt, y: 8pt),
      outset: (x: 8pt),
      breakable: true,
      {
        set text(font: ("Menlo", "DejaVu Sans Mono"), size: 7.9pt, fill: slate-text)
        set par(leading: 0.5em, justify: false)
        it
      }
    )
    v(0.35em)
  }

  // Código inline
  show raw.where(block: false): it => {
    box(
      fill: slate-light,
      inset: (x: 3pt, y: 0pt),
      outset: (y: 2pt),
      radius: 2pt,
      text(font: ("Menlo", "DejaVu Sans Mono"), size: 8.5pt, fill: navy)[#it]
    )
  }

  // Estilo de listas
  set list(indent: 10pt, body-indent: 6pt, marker: text(fill: teal)[•])
  set enum(indent: 10pt, body-indent: 6pt)

  // Índice interno (Tabla de Contenidos)
  show outline.entry.where(level: 1): it => {
    v(6pt, weak: true)
    strong(text(fill: navy, size: 10pt)[#it])
  }
  show outline.entry.where(level: 2): it => {
    text(fill: slate-text, size: 9.2pt)[#it]
  }
  show outline.entry.where(level: 3): it => {
    text(fill: slate-muted, size: 8.6pt)[#it]
  }

  body
}

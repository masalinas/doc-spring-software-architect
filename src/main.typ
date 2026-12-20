#import "theme.typ": *

#show: apply-theme.with(
  title: "Arquitectura de Microservicios en Spring Boot 3.5",
  author: "Miguel Angel Salinas Gancedo",
  version: doc-version,
)

// ============================================================================
// PORTADA
// ============================================================================
#cover-page(
  title: "Arquitectura de Microservicios en Spring Boot 3.5",
  subtitle: "Guía de referencia profunda sobre arquitecturas por capas (horizontal y vertical), arquitectura hexagonal, comunicación, resiliencia, observabilidad y gobierno técnico.",
  edition: "Edición 2026 · Referencia Técnica",
  stack: "Java 21 LTS · Spring Boot 3.5 · OpenAPI 3 · OpenTelemetry",
  domain: "Dominio unificado: order-service (Pedidos, Inventario y Eventos)",
  author: "Miguel Angel Salinas Gancedo",
  author-email: "masalinas.gancedo@gmail.com",
)

// ============================================================================
// PRELIMINARES (Numeración romana: i, ii, iii...; títulos sin numeración)
// ============================================================================
#set page(numbering: "i")
#set heading(numbering: none)
#counter(page).update(1)

#include "chapters/00-resumen-ejecutivo.typ"

#pagebreak()
#heading(level: 1, numbering: none, outlined: false, bookmarked: true)[Índice de Contenidos]
#outline(
  title: none,
  depth: 3,
  indent: 1.4em,
)

// ============================================================================
// CUERPO PRINCIPAL (Numeración arábiga: 1, 2, 3...; capítulos numerados)
// ============================================================================
#pagebreak()
#set page(numbering: "1")
#set heading(numbering: "1.1.1")
#counter(page).update(1)
#counter(heading).update(0)

// Los capítulos se irán descomentando / incluyendo conforme se redactan
#include "chapters/01-principios-transversales.typ"
#include "chapters/02-arquitectura-capas.typ"
#include "chapters/03-arquitectura-hexagonal.typ"
#include "chapters/04-matriz-decision.typ"
#include "chapters/05-librerias-complementarias.typ"
#include "chapters/06-persistencia-transacciones.typ"
#include "chapters/07-comunicacion-resiliencia-eventos.typ"
#include "chapters/08-documentacion-openapi.typ"
#include "chapters/09-seguridad-microservicios.typ"
#include "chapters/10-observabilidad-trazas.typ"
#include "chapters/11-testing-gobierno-archunit.typ"

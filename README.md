# Guía de Referencia para Arquitectos: Microservicios en Spring Boot 3.5

Repositorio *Docs-as-Code* de la guía técnica de referencia bilingüe (**español** e **inglés**, v1.2) sobre diseño, desarrollo y gobierno de microservicios con **Java 21 LTS** y **Spring Boot 3.5**.

---

## Misión

Proporcionar a arquitectos de software y equipos de ingeniería una **referencia técnica práctica, rigurosa y reproducible** para tomar decisiones fundamentadas en la construcción de microservicios con Spring Boot 3.5.

En lugar de abordar los patrones de forma aislada, toda la guía se articula sobre un **dominio unificado (`order-service`: pedidos, inventario y eventos)** que permite comparar de manera directa y con código real tres estilos arquitectónicos:

- **Arquitectura por Capas Horizontal** (*package-by-layer*)
- **Arquitectura por Capas Vertical** (*package-by-feature / Vertical Slice*)
- **Arquitectura Hexagonal** (*Puertos y Adaptadores*)

Además de los estilos estructurales, cubre el ciclo de vida completo de un microservicio en producción: principios transversales, librerías complementarias, persistencia y transacciones, comunicación síncrona/asíncrona y resiliencia, contratos OpenAPI 3, seguridad, observabilidad distribuida y gobierno automático de la arquitectura.

---

## Tech Stack

### Pipeline de publicación (*Docs-as-Code*)

| Componente | Tecnología | Uso en el proyecto |
| :--- | :--- | :--- |
| **Maquetación editorial** | [Typst](https://typst.app/) (`>= 0.12`) | Composición tipográfica de los documentos maestros (`src/main.typ`, `src/main_en.typ`) y tema editorial compartido (`src/theme.typ`). |
| **Diagramas vectoriales** | [Graphviz](https://graphviz.org/) (`dot`) | Generación de diagramas técnicos vectoriales `.svg` a partir de fuentes declarativas `.dot` (en ES y EN). |
| **Automatización de build** | GNU Make (`Makefile`) | Orquestación de compilación de diagramas, generación de PDFs por idioma y ejecución de validaciones. |
| **Validación automática** | Python 3 (stdlib) | Verificación de integridad de PDF, conteo de páginas y presencia de marcadores laterales (`/Outlines`) vía `scripts/verify_pdf.py`. |
| **Gestión de cambios** | OpenSpec (`openspec/`) | Especificación estructurada y trazabilidad de la evolución de la guía. |

### Stack técnico cubierto por la guía

- **Lenguaje y Framework:** Java 21 LTS, Spring Boot 3.5
- **Mapeo y productividad:** MapStruct, criterio de uso de Lombok con `record` en Java 21
- **Persistencia y datos:** Spring Data JPA / Hibernate, transacciones (`@Transactional`), Flyway, patrón *Transactional Outbox*
- **Comunicación y resiliencia:** REST / HTTP Clients, mensajería orientada a eventos, Resilience4j
- **Contratos y seguridad:** OpenAPI 3 / SpringDoc, Spring Security, OAuth2 / JWT
- **Observabilidad y calidad:** OpenTelemetry, Micrometer, trazas distribuidas, Testcontainers y **ArchUnit**

---

## Resultados

El proyecto genera dos ediciones completas en PDF listas para distribución, validadas automáticamente mediante `make check-all`:

| Edición | Archivo generado | Páginas | Marcadores PDF (`/Outlines`) | Tamaño aprox. |
| :--- | :--- | :---: | :---: | :---: |
| **Español (v1.2)** | `dist/guia-arquitectura-microservicios-springboot-3.5.pdf` | 44 | 89 entradas | ~980 KB |
| **Inglés (v1.2)** | `dist/guia-arquitectura-microservicios-springboot-3.5_en.pdf` | 43 | 89 entradas | ~945 KB |

### Qué incluye cada edición

- **12 módulos de contenido:** Resumen Ejecutivo (`00`) + 11 capítulos técnicos (`01` a `11`):
  1. Principios transversales y buenas prácticas
  2. Arquitectura por capas: horizontal vs. vertical
  3. Arquitectura hexagonal (puertos y adaptadores)
  4. Matriz de decisión arquitectónica
  5. Librerías complementarias
  6. Persistencia y transacciones
  7. Comunicación, resiliencia y eventos
  8. Documentación con OpenAPI 3
  9. Seguridad en microservicios
  10. Observabilidad y trazas distribuidas
  11. Testing y gobierno arquitectónico con ArchUnit
- **6 diagramas vectoriales SVG por idioma** (12 archivos `.dot` fuente):
  1. Capas horizontal vs. vertical
  2. Arquitectura hexagonal
  3. Flujo de decisión arquitectónica
  4. Comunicación y resiliencia
  5. *Transactional Outbox*
  6. Trazas distribuidas con OpenTelemetry
- **Navegación profesional:** portada editorial, numeración romana en preliminares y arábiga en el cuerpo, **Índice de Contenidos clicable** y **marcadores laterales PDF** verificados automáticamente.

---

## Requisitos y compilación

### Requisitos previos

- **Typst** (`typst` >= 0.12 en `PATH` o en `./.tools/typst`)
- **Graphviz** (`dot` en `PATH`)
- **Python 3** (solo para validación con `make check`, sin dependencias externas)

### Comandos

```bash
# Compilar edición en español (ES)
make pdf

# Compilar edición en inglés (EN)
make pdf-en

# Compilar ambas ediciones (ES + EN)
make pdf-all

# Limpiar, recompilar ambas ediciones y validar estructura + marcadores PDF
make clean && make check-all
```

---

## Estructura del proyecto

```text
.
├── Makefile                # Automatización de compilación y verificación
├── diagrams/               # Fuentes Graphviz (.dot) en español
│   └── en/                 # Fuentes Graphviz (.dot) en inglés
├── openspec/               # Especificaciones y cambios del proyecto
├── scripts/
│   └── verify_pdf.py       # Validación automática de páginas y marcadores PDF
└── src/
    ├── main.typ            # Documento maestro (ES)
    ├── main_en.typ         # Documento maestro (EN)
    ├── theme.typ           # Tema editorial compartido y versión (v1.2)
    ├── chapters/           # Capítulos en español (00 a 11)
    └── chapters_en/        # Capítulos en inglés (00 a 11)
```

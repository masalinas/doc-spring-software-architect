#import "../theme.typ": *

= Matriz de Decisión: Horizontal vs. Vertical vs. Hexagonal

Ninguna arquitectura es universalmente superior. El error más costoso de un arquitecto es aplicar *Arquitectura Hexagonal* a un CRUD trivial de catálogo (sobreingeniería y fricción innecesaria) o, a la inversa, construir el *core* financiero de una compañía en *Capas Horizontal* (deuda técnica irreversible en 12 meses).

#diagrama(
  "/diagrams/build/03-flujo-decision-arquitectura.svg",
  caption: "Árbol de decisión arquitectónica para elegir entre Capas Horizontal, Capas Vertical y Arquitectura Hexagonal en un nuevo microservicio Spring Boot 3.5.",
  width: 92%,
)

== Matriz comparativa detallada

#tabla-ref(
  columns: (22%, 26%, 26%, 26%),
  headers: ("Criterio", "Capas Horizontal", "Capas Vertical", "Hexagonal"),
  rows: (
    ([*Complejidad inicial*], [Muy baja], [Baja], [Media-Alta (más clases y mappers)]),
    ([*Encapsulamiento*], [Bajo (casi todo `public`)], [Alto (`package-private` por slice)], [Máximo (fronteras estrictas por puerto)]),
    ([*Acoplamiento a Spring/JPA*], [Alto], [Medio (contenido dentro de cada slice)], [Nulo en `domain` y `application`]),
    ([*Velocidad de testing unitario*], [Media (frecuente uso de Mockito/Spring)], [Media-Alta], [Muy alta (dominio 100% JUnit puro)]),
    ([*Resistencia al cambio de BD / broker*], [Baja], [Media], [Muy alta (solo cambia un adaptador)]),
    ([*Coste de mapeo (boilerplate)*], [Bajo (DTO ↔ Entity)], [Bajo-Medio], [Medio-Alto (DTO ↔ Dominio ↔ Entity)]),
    ([*Onboarding de perfiles junior*], [Inmediato], [Rápido], [Requiere formación y disciplina]),
    ([*Facilidad de división futura*], [Difícil (*Shotgun Surgery*)], [Fácil (mover 1 paquete = 1 servicio)], [Muy fácil (puertos ya desacoplados)]),
    ([*Caso de uso ideal*], [CRUD simple, BFF ligero, servicio pequeño (1–3 entidades)], [Microservicios medianos, múltiples features, equipo pragmático], [Dominios *core* complejos, alta criticidad, múltiples integraciones, vida > 3 años]),
  )
)

== Ruta de evolución incremental (Sin reescrituras traumáticas)

Una buena decisión arquitectónica contempla *cómo evolucionará el servicio* si el negocio crece más de lo esperado:

#buena-practica(title: "Evolución recomendada: Vertical -> Hexagonal selectiva")[
  Comenzar un microservicio nuevo en *Capas Vertical* te permite arrancar rápido y, si una slice concreta (`order/`) acumula reglas de negocio críticas o integraciones complejas (ej. cálculo de precios, reservas y eventos), *promover solo esa slice a Arquitectura Hexagonal* sin tener que reescribir el resto del servicio.
]

#nota-arquitectura(title: "Convivencia en un ecosistema de microservicios")[
  En una plataforma con 30 microservicios, es completamente normal y sano que 10 servicios auxiliares usen *Capas Vertical* y los 6 servicios *core* (pedidos, pagos, facturación, inventario) usen *Arquitectura Hexagonal*. Estandarizar no significa imponer una única talla para todos, sino establecer *criterios objetivos de selección* y plantillas aprobadas para cada categoría.
]

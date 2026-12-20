#import "../theme.typ": *

= Decision Matrix: Horizontal vs. Vertical vs. Hexagonal

No architecture is universally superior. The most expensive mistake an architect can make is applying *Hexagonal Architecture* to a trivial catalog CRUD service (over-engineering and unnecessary friction) or, conversely, building a company's financial *core* in *Horizontal Layered* (irreversible technical debt within 12 months).

#diagrama(
  "/diagrams/build/en/03-flujo-decision-arquitectura.svg",
  caption: "Architectural decision flowchart for selecting Horizontal Layered, Vertical Layered, or Hexagonal Architecture in a new Spring Boot 3.5 microservice.",
  width: 92%,
)

== Detailed Comparison Matrix

#tabla-ref(
  columns: (22%, 26%, 26%, 26%),
  headers: ("Criterion", "Horizontal Layered", "Vertical Layered", "Hexagonal"),
  rows: (
    ([*Initial complexity*], [Very low], [Low], [Medium-High (more classes & mappers)]),
    ([*Encapsulation*], [Low (almost everything `public`)], [High (`package-private` per slice)], [Maximum (strict port boundaries)]),
    ([*Spring/JPA coupling*], [High], [Medium (contained per slice)], [Zero in `domain` and `application`]),
    ([*Unit testing speed*], [Medium (frequent Mockito/Spring)], [Medium-High], [Very high (domain 100% pure JUnit)]),
    ([*Resistance to DB / broker change*], [Low], [Medium], [Very high (only one adapter changes)]),
    ([*Mapping overhead (boilerplate)*], [Low (DTO ↔ Entity)], [Low-Medium], [Medium-High (DTO ↔ Domain ↔ Entity)]),
    ([*Junior onboarding*], [Immediate], [Fast], [Requires mentoring and discipline]),
    ([*Ease of future split*], [Hard (*Shotgun Surgery*)], [Easy (move 1 package = 1 service)], [Very easy (ports already decoupled)]),
    ([*Ideal use case*], [Simple CRUD, light BFF, small service (1–3 entities)], [Medium microservices, multiple features, pragmatic teams], [Complex *core* domains, high criticality, multiple integrations, lifespan > 3 years]),
  )
)

== Incremental Evolution Path (Without Traumatic Rewrites)

A sound architectural decision anticipates *how the service will evolve* if business complexity outgrows initial expectations:

#best-practice(title: "Recommended Evolution: Vertical -> Selective Hexagonal")[
  Starting a new microservice in *Vertical Layered* lets you move quickly and, if a specific slice (`order/`) accumulates critical business rules or complex integrations (pricing, reservations, events), *promote only that slice to Hexagonal Architecture* without rewriting the rest of the service.
]

#architecture-note(title: "Coexistence Across a Microservices Platform")[
  In a 30-microservice platform, it is completely healthy for 10 auxiliary services to use *Vertical Layered* while the 6 *core* domain services (orders, payments, billing, inventory) use *Hexagonal Architecture*. Standardization does not mean one-size-fits-all; it means establishing *objective selection criteria* and approved blueprints for each category.
]

#import "../theme.typ": *

= Seguridad en Microservicios (OAuth2 / JWT y Actuator)

En una arquitectura de microservicios moderna, la autenticación no se gestiona con sesiones HTTP en memoria (`JSESSIONID`) ni formularios de login por servicio. Cada microservicio actúa como un *OAuth2 Resource Server stateless* que valida tokens *JWT* emitidos por un *Authorization Server* central (Keycloak, Auth0, Okta, Cognito o Spring Authorization Server).

== Configuración de Resource Server Stateless en Spring Boot 3.5

Añade `spring-boot-starter-oauth2-resource-server` y configura el emisor OIDC en `application.yml`:

```yaml
spring:
  security:
    oauth2:
      resourceserver:
        jwt:
          issuer-uri: https://auth.acme.com/realms/ecommerce
```

```java
// infrastructure/config/SecurityConfig.java
@Configuration(proxyBeanMethods = false)
@EnableMethodSecurity
public class SecurityConfig {

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        return http
            // API stateless con Bearer JWT: no usa cookies de sesión -> CSRF no aplica
            .csrf(AbstractHttpConfigurer::disable)
            .sessionManagement(sm ->
                sm.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(auth -> auth
                // Probes de Kubernetes abiertos (solo liveness/readiness)
                .requestMatchers("/actuator/health/liveness", "/actuator/health/readiness").permitAll()
                // Métricas y resto de Actuator restringidos
                .requestMatchers("/actuator/**").hasRole("OBSERVABILITY")
                // Reglas de negocio por scope/rol
                .requestMatchers(HttpMethod.POST, "/api/v1/orders").hasAuthority("SCOPE_orders:write")
                .requestMatchers(HttpMethod.GET, "/api/v1/orders/**").hasAuthority("SCOPE_orders:read")
                .anyRequest().authenticated()
            )
            .oauth2ResourceServer(oauth2 -> oauth2.jwt(Customizer.withDefaults()))
            .build();
    }
}
```

#por-que[
  + *`SessionCreationPolicy.STATELESS`*: impide que Spring Security cree `HttpSession`, garantizando escalado horizontal puro sin *sticky sessions*.
  + *Principio de denegación por defecto*: terminar siempre con `.anyRequest().authenticated()` evita que un nuevo endpoint olvidado quede expuesto públicamente por accidente.
  + *Validación criptográfica local*: Spring Security descarga y cachea las claves públicas (*JWKS*) del `issuer-uri`, validando firma, expiración (`exp`) y emisor (`iss`) en microsegundos sin hacer una llamada HTTP por cada petición.
]

== Propagación de identidad y autenticación máquina a máquina (M2M)

Cuando `order-service` invoca a `inventory-service`, existen dos patrones estándar según la naturaleza de la llamada:

+ *Propagación del token del usuario (Token Relay)*: cuando el servicio downstream necesita conocer qué usuario inició la acción (auditoría o autorización por propietario). Se implementa con un `ClientHttpRequestInterceptor` en `RestClient` que lee el `JwtAuthenticationToken` actual del `SecurityContextHolder` y añade la cabecera `Authorization: Bearer <token>`.
+ *Client Credentials (M2M)*: cuando `order-service` actúa con identidad propia de servicio (por ejemplo, en un *Outbox Relay* o tarea programada donde no hay usuario). Spring Security ofrece `OAuth2ClientHttpRequestInterceptor` integrado directamente con `RestClient`.

#nota-arquitectura(title: "Seguridad en Arquitectura Hexagonal")[
  El dominio (`domain/`) *nunca* debe importar `SecurityContextHolder` ni `Jwt`. El adaptador primario (`OrderRestController`) extrae el identificador del usuario autenticado (`@AuthenticationPrincipal Jwt jwt -> UUID.fromString(jwt.getSubject())`) y lo pasa como un dato explícito dentro del `CreateOrderCommand`. Así, el caso de uso sigue siendo 100% testeable sin simular contextos de Spring Security.
]

== Securización de Spring Boot Actuator

Exponer endpoints de Actuator sin protección es una de las vulnerabilidades más graves en producción (`/actuator/env`, `/actuator/heapdump` o `/actuator/beans` pueden filtrar secretos, tokens o topología interna).

#buena-practica(title: "Defensa en profundidad para Actuator")[
  + *Expón solo lo estrictamente necesario*: `management.endpoints.web.exposure.include: health,info,prometheus` (jamás `*` en producción).
  + *Separa el puerto de gestión* (`management.server.port: 8081`): el *Ingress* / *API Gateway* solo publica el puerto `8080` de la API; el puerto `8081` solo es accesible desde la red interna del clúster (Kubernetes kubelet para probes y Prometheus para scraping).
  + *Oculta detalles de salud a anónimos*: `management.endpoint.health.show-details: when-authorized`.
]

#antipatron(title: "Exponer management.endpoints.web.exposure.include: '*' en producción")[
  Dejar todos los endpoints de Actuator abiertos en el mismo puerto público `8080` permite a cualquier atacante descargar un *heapdump* de la JVM con contraseñas en memoria o inspeccionar propiedades de entorno. Combina siempre lista blanca mínima + puerto de gestión aislado + políticas de red (*NetworkPolicy* en Kubernetes).
]

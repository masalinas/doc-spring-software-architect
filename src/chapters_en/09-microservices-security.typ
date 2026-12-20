#import "../theme.typ": *

= Microservices Security (OAuth2 / JWT and Actuator)

In a modern microservices architecture, authentication is not handled via in-memory HTTP sessions (`JSESSIONID`) or per-service login forms. Each microservice acts as a *stateless OAuth2 Resource Server* validating *JWT* access tokens issued by a central *Authorization Server* (Keycloak, Auth0, Okta, Cognito, or Spring Authorization Server).

== Stateless Resource Server Setup in Spring Boot 3.5

Add `spring-boot-starter-oauth2-resource-server` and configure the OIDC issuer in `application.yml`:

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
            // Stateless Bearer JWT API: no session cookies -> CSRF does not apply
            .csrf(AbstractHttpConfigurer::disable)
            .sessionManagement(sm ->
                sm.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(auth -> auth
                // Kubernetes probes open (liveness/readiness only)
                .requestMatchers("/actuator/health/liveness", "/actuator/health/readiness").permitAll()
                // Metrics and other Actuator endpoints restricted
                .requestMatchers("/actuator/**").hasRole("OBSERVABILITY")
                // Business rules by OAuth2 scope/role
                .requestMatchers(HttpMethod.POST, "/api/v1/orders").hasAuthority("SCOPE_orders:write")
                .requestMatchers(HttpMethod.GET, "/api/v1/orders/**").hasAuthority("SCOPE_orders:read")
                .anyRequest().authenticated()
            )
            .oauth2ResourceServer(oauth2 -> oauth2.jwt(Customizer.withDefaults()))
            .build();
    }
}
```

#why-it-matters[
  + *`SessionCreationPolicy.STATELESS`*: prevents Spring Security from creating `HttpSession` objects, enabling pure horizontal scaling without *sticky sessions*.
  + *Deny-by-default posture*: always ending with `.anyRequest().authenticated()` ensures newly added endpoints are never accidentally exposed to anonymous traffic.
  + *Local cryptographic validation*: Spring Security downloads and caches public signing keys (*JWKS*) from `issuer-uri`, validating signature, expiration (`exp`), and issuer (`iss`) in microseconds without calling the Authorization Server on every request.
]

== Identity Propagation and Machine-to-Machine (M2M) Authentication

When `order-service` calls `inventory-service`, two standard patterns apply depending on call context:

+ *User Token Propagation (Token Relay)*: when the downstream service needs to know which end user initiated the action (auditing or ownership checks). Implemented via a `RestClient` `ClientHttpRequestInterceptor` reading the current `JwtAuthenticationToken` from `SecurityContextHolder` and attaching `Authorization: Bearer <token>`.
+ *Client Credentials (M2M)*: when `order-service` acts under its own service identity (e.g., an *Outbox Relay* or scheduled job with no end user). Spring Security provides `OAuth2ClientHttpRequestInterceptor` integrated directly with `RestClient`.

#architecture-note(title: "Security in Hexagonal Architecture")[
  The domain (`domain/`) must *never* import `SecurityContextHolder` or `Jwt`. The primary adapter (`OrderRestController`) extracts the authenticated user identifier (`@AuthenticationPrincipal Jwt jwt -> UUID.fromString(jwt.getSubject())`) and passes it explicitly inside `CreateOrderCommand`. That keeps the use case 100% testable without mocking Spring Security contexts.
]

== Securing Spring Boot Actuator

Exposing Actuator endpoints without protection is one of the highest-impact production vulnerabilities (`/actuator/env`, `/actuator/heapdump`, or `/actuator/beans` can leak secrets, tokens, or internal topology).

#best-practice(title: "Defense in Depth for Actuator")[
  + *Expose only the strict minimum*: `management.endpoints.web.exposure.include: health,info,prometheus` (never `*` in production).
  + *Isolate the management port* (`management.server.port: 8081`): the *Ingress* / *API Gateway* publishes only port `8080`; port `8081` stays internal to the cluster (Kubernetes kubelet probes and Prometheus scraping).
  + *Hide health details from anonymous callers*: `management.endpoint.health.show-details: when-authorized`.
]

#anti-pattern(title: "Exposing management.endpoints.web.exposure.include: '*' in Production")[
  Leaving all Actuator endpoints open on public port `8080` lets an attacker download a JVM *heapdump* containing in-memory credentials or inspect runtime environment properties. Always combine minimal allow-listing + dedicated management port + Kubernetes *NetworkPolicy*.
]

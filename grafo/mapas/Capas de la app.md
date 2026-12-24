---
tags: [mapa]
---
# Dos aplicaciones, un repositorio

El gestor (sitio estático) y la app del negocio (web-NN) están separados a propósito: si uno se ve comprometido, no entrega el control del otro. El repositorio trae dos carpetas (`app-aws/` y `gestor/`):

| | [[Capa de enfoque]] | [[Capa de informe]] |
|---|---|---|
| Qué es | App del negocio ([[Patrón de negocio]]) | Gestión, planificación y PDF |
| Dónde | web-NN + bd-NN (AWS) | plansec-NN.pages.dev |
| Código | `plantillas/app-caso/` → `app-aws/` | `plantillas/sistema/` → `gestor/` |
| Datos | BD con las tablas del negocio, usuarios, tokens y límites, [[Auditoría de la app]] | `data/proyecto-NN.json`, [[Diccionario]] |
| Seguridad | [[Roles de la app]], [[Sesión segura]], [[CSRF y CSP]], [[TLS web→bd]] | [[Borrador precargado]], [[Revisión de secretos]] |

El gestor lee la app en vivo con un [[Token del gestor]] de solo lectura y aplica el [[Paquete de evidencia]] (sin compartir código, sesión ni base de datos).

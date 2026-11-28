---
tags: [mapa]
---
# Dos aplicaciones, un repositorio

La pauta exige que el sistema de gestión (Cloudflare Pages) y la app del caso (web-NN) sean **distintos**. Por eso el repositorio trae dos aplicaciones en carpetas separadas (`app-aws/` y `gestor/`):

| | [[Capa de enfoque]] | [[Capa de informe]] |
|---|---|---|
| Qué es | App del negocio ([[Patrón de negocio]]) | Gestión, planificación y PDF |
| Dónde | web-NN + bd-NN (AWS) | ti3062-NN.pages.dev |
| Código | `plantillas/app-caso/` → `app-aws/` | `plantillas/sistema/` → `gestor/` |
| Datos | BD con 5 tablas (incluye tokens_gestor), [[Auditoría de la app]] | `data/proyecto-NN.json`, [[Diccionario]] |
| Seguridad | [[Roles de la app]], [[Sesión segura]], [[CSRF y CSP]], [[TLS web→bd]] | [[Borrador precargado]], [[Revisión de secretos]] |

El gestor lee la app en vivo con un [[Token del gestor]] de solo lectura y aplica el [[Paquete de evidencia]] (sin compartir código, sesión ni base de datos).

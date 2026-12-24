---
tags: [codigo, instalador]
archivo: plantillas/instalador/verificar-secretos.sh
---
# verificar-secretos.sh

Revisa el repositorio plansec-{{NN}} antes de cada push: bloquea llaves privadas, secretos TOTP, credenciales de BD, tokens del gestor y otros archivos sensibles. Lo ejecuta .githooks/pre-push y se puede correr a mano. Uso (desde la raíz del repositorio): bash app-aws/instalador/verificar-secretos.sh

[Abrir el archivo](<../../../../plantillas/instalador/verificar-secretos.sh>)

## Usa

- [[pre-push]]
- [[config (env)]]

## Lo usan

- [[README (md) · generador]]
- [[generar]]
- [[generar_grafo (py)]]
- [[PASO-A-PASO (md)]]
- [[README (md) · documentos]]
- [[pre-push]]
- [[80-capas (sh)]]

## Conceptos

[[CA del proyecto]] · [[Capa de enfoque]] · [[Configuración del despliegue]] · [[MFA TOTP]] · [[Patrón de negocio]] · [[Revisión de secretos]]

Capa: [[Arquitectura]] · instalador

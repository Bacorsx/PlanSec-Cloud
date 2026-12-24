---
tags: [codigo, instalador]
archivo: plantillas/instalador/comun/99-cerrar-ubuntu.sh
---
# 99-cerrar-ubuntu.sh

Deja la instancia con un máximo de 3 usuarios interactivos (bloquea la cuenta inicial "ubuntu") y vuelve obligatorio el TOTP del administrador (quita "nullok" de PAM). Ejecutar SOLO después de comprobar que el administrador entra con llave + TOTP y puede usar sudo. Uso: sudo bash 99-cerrar-ubuntu.sh

[Abrir el archivo](<../../../../../plantillas/instalador/comun/99-cerrar-ubuntu.sh>)

## Usa

- [[config (env)]]

## Lo usan

- [[PASO-A-PASO (md)]]
- [[01-hardening (sh)]]
- [[30-hardening (sh)]]
- [[40-mfa-pam (py)]]
- [[70-generador (sh)]]

## Conceptos

[[Configuración del despliegue]] · [[Endurecimiento del SO]] · [[MFA TOTP]]

Capa: [[Arquitectura]] · instalador

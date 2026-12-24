---
tags: [codigo, pruebas]
archivo: pruebas/LEEME.md
---
# LEEME.md

# Pruebas `60` y `75` trabajan en una carpeta temporal y puertos altos de `127.0.0.1`: no cambian el equipo. `40` necesita root, pero usa una copia de la configuración de PAM. > Las pruebas manuales **sí modifican el sistema**: instalan configuración, crean usuarios, cambian SSH y el firewall y usan LUKS. Córrelas solo en una máquina desechable con Ubuntu 24.04. En WSL, `auditd` no arranca. ```bas

[Abrir el archivo](<../../../pruebas/LEEME.md>)

## Usa

- [[01-hardening (sh)]]
- [[20-luks-respaldo (sh)]]
- [[30-hardening (sh)]]
- [[40-mfa-pam (py)]]
- [[50-app (sh)]]
- [[55-matriz (sh)]]
- [[60-app-local (sh)]]
- [[70-generador (sh)]]
- [[75-instalador-aws (sh)]]
- [[80-capas (sh)]]
- [[90-todo (sh)]]
- [[probar-api (py)]]

## Conceptos

[[Cifrado EBS e IMDSv2]] · [[Diccionario]] · [[Endurecimiento del SO]] · [[Firewall de host]] · [[HTTPS]] · [[LUKS]] · [[MFA TOTP]] · [[Respaldo cifrado]] · [[Roles de la app]] · [[auditd]]

Capa: [[Arquitectura]] · pruebas

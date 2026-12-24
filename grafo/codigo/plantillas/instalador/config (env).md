---
tags: [codigo, instalador]
archivo: plantillas/instalador/config.env
---
# config.env

Configuración generada para {{EMPRESA}} — despliegue {{NN}}. La usan todos los scripts del instalador.

[Abrir el archivo](<../../../../plantillas/instalador/config.env>)

## Lo usan

- [[Dockerfile]]
- [[bd-iniciar (sh)]]
- [[preparar (sh)]]
- [[01-crear-infra (sh)]]
- [[02-nat-temporal (sh)]]
- [[03-snapshots-y-evidencias (sh)]]
- [[04-cloudtrail (sh)]]
- [[05-respaldo-s3 (sh)]]
- [[01-configurar-bd (sh)]]
- [[02-luks-respaldos (sh)]]
- [[03-respaldo-cron (sh)]]
- [[04-probar-restauracion (sh)]]
- [[05-tras-reinicio (sh)]]
- [[06-copia-s3 (sh)]]
- [[00-paquetes (sh)]]
- [[01-hardening (sh)]]
- [[99-cerrar-ubuntu (sh)]]
- [[capturas (sh)]]
- [[evidencias (sh)]]
- [[revisar-instalador (sh)]]
- [[verificar-secretos (sh)]]
- [[01-instalar-web (sh)]]
- [[20-luks-respaldo (sh)]]
- [[30-hardening (sh)]]
- [[50-app (sh)]]
- [[60-app-local (sh)]]
- [[70-generador (sh)]]
- [[80-capas (sh)]]

## Conceptos

[[Cifrado EBS e IMDSv2]] · [[Firewall de host]] · [[Respaldo cifrado]] · [[VPC y subredes]]

Capa: [[Arquitectura]] · instalador

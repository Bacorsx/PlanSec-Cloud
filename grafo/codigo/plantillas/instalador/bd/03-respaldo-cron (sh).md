---
tags: [codigo, instalador]
archivo: plantillas/instalador/bd/03-respaldo-cron.sh
---
# 03-respaldo-cron.sh

Instala el respaldo automático diario de la BD hacia /respaldos (volumen LUKS) y lo ejecuta una vez. Uso: sudo bash 03-respaldo-cron.sh

[Abrir el archivo](<../../../../../plantillas/instalador/bd/03-respaldo-cron.sh>)

## Usa

- [[config (env)]]

## Lo usan

- [[generar]]
- [[PASO-A-PASO (md)]]
- [[05-tras-reinicio (sh)]]
- [[06-copia-s3 (sh)]]
- [[20-luks-respaldo (sh)]]

## Conceptos

[[Configuración del despliegue]] · [[LUKS]] · [[Respaldo cifrado]]

Capa: [[Arquitectura]] · instalador

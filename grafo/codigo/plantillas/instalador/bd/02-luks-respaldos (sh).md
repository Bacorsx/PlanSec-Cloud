---
tags: [codigo, instalador]
archivo: plantillas/instalador/bd/02-luks-respaldos.sh
---
# 02-luks-respaldos.sh

Cifrado en reposo: volumen LUKS2 montado en /respaldos (destino de los respaldos de la BD). Uso: sudo bash 02-luks-respaldos.sh [dispositivo]      (por defecto detecta el disco extra de 2 GB) sudo bash 02-luks-respaldos.sh abrir | cerrar     (tras un reinicio hay que abrirlo a mano)

[Abrir el archivo](<../../../../../plantillas/instalador/bd/02-luks-respaldos.sh>)

## Usa

- [[05-tras-reinicio (sh)]]
- [[config (env)]]

## Lo usan

- [[generar]]
- [[GUIA-AWS-MANUAL (md)]]
- [[PASO-A-PASO (md)]]
- [[05-tras-reinicio (sh)]]
- [[20-luks-respaldo (sh)]]
- [[80-capas (sh)]]

## Conceptos

[[Capa de enfoque]] · [[Configuración del despliegue]] · [[LUKS]] · [[Respaldo cifrado]]

Capa: [[Arquitectura]] · instalador

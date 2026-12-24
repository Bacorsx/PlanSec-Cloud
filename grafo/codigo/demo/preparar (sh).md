---
tags: [codigo, demo]
archivo: demo/preparar.sh
---
# preparar.sh

Crea lo que en AWS hacen los instaladores: CA propia, certificados y contraseñas aleatorias. Nada viene fijo en la imagen. Cada servidor recibe un volumen con lo suyo: web no ve la llave privada de bd, ni bd la de web.

[Abrir el archivo](<../../../demo/preparar.sh>)

## Usa

- [[config (env)]]

## Lo usan

- [[Dockerfile]]
- [[docker-compose (yml)]]

## Conceptos

[[CA del proyecto]] · [[Configuración del despliegue]] · [[TLS web→bd]]

Capa: [[Arquitectura]] · demo

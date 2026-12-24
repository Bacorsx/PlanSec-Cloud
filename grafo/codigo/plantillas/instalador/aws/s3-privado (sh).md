---
tags: [codigo, instalador]
archivo: plantillas/instalador/aws/s3-privado.sh
---
# s3-privado.sh

Función compartida por 04-cloudtrail.sh y 05-respaldo-s3.sh (se carga con source, no se ejecuta sola). bucket_privado NOMBRE [SENTENCIAS]: crea el bucket si no existe y lo deja privado, cifrado, versionado y solo por TLS. SENTENCIAS: objetos JSON extra para la política, separados por coma.

[Abrir el archivo](<../../../../../plantillas/instalador/aws/s3-privado.sh>)

## Usa

- [[04-cloudtrail (sh)]]
- [[05-respaldo-s3 (sh)]]

## Lo usan

- [[04-cloudtrail (sh)]]
- [[05-respaldo-s3 (sh)]]

## Conceptos

[[CloudTrail]] · [[Copia en S3]] · [[Respaldo cifrado]]

Capa: [[Arquitectura]] · instalador

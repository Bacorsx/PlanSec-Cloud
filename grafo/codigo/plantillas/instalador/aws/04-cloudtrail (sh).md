---
tags: [codigo, instalador]
archivo: plantillas/instalador/aws/04-cloudtrail.sh
---
# 04-cloudtrail.sh

Registro de la cuenta AWS: crea un trail de CloudTrail en todas las regiones, con su bucket S3 privado (AU-2, AU-6, AU-9, AU-12). Sin un trail, AWS conserva solo 90 días de eventos de administración. Uso: bash 04-cloudtrail.sh crear | estado Costo: la primera copia de los eventos de administración en un trail no se cobra; S3 cobra por lo almacenado. Estado: script revisado y probado con una AWS CLI simulada. Aún NO se ha ejecutado en una cuenta real.

[Abrir el archivo](<../../../../../plantillas/instalador/aws/04-cloudtrail.sh>)

## Usa

- [[s3-privado (sh)]]
- [[config (env)]]

## Lo usan

- [[README (md) · generador]]
- [[diccionario]]
- [[GUIA-AWS-MANUAL (md)]]
- [[PASO-A-PASO (md)]]
- [[s3-privado (sh)]]
- [[75-instalador-aws (sh)]]

## Conceptos

[[CloudTrail]] · [[Configuración del despliegue]] · [[Copia en S3]]

## Controles NIST

[[AU-12]] · [[AU-2]] · [[AU-6]] · [[AU-9]]

Capa: [[Arquitectura]] · instalador

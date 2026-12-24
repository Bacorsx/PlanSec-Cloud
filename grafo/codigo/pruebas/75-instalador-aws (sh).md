---
tags: [codigo, pruebas]
archivo: pruebas/75-instalador-aws.sh
---
# 75-instalador-aws.sh

Ejecuta los scripts de instalador/aws con una AWS CLI simulada: no se conecta a ninguna cuenta. Comprueba las llamadas que harían (cifrado, IMDSv2, bucket privado, permisos mínimos) y que repetirlos no duplique recursos. No reemplaza una ejecución real: la CLI simulada acepta cualquier parámetro.

[Abrir el archivo](<../../../pruebas/75-instalador-aws.sh>)

## Usa

- [[generar]]
- [[01-crear-infra (sh)]]
- [[04-cloudtrail (sh)]]
- [[05-respaldo-s3 (sh)]]
- [[capturas-aws (sh)]]

## Lo usan

- [[LEEME (md)]]

## Conceptos

[[Capa de enfoque]] · [[Cifrado EBS e IMDSv2]] · [[CloudTrail]] · [[Copia en S3]] · [[Respaldo cifrado]] · [[VPC y subredes]]

Capa: [[Arquitectura]] · pruebas

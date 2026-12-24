---
tags: [codigo, instalador]
archivo: plantillas/instalador/aws/05-respaldo-s3.sh
---
# 05-respaldo-s3.sh

Opcional: copia de los respaldos de bd-NN en un bucket S3 privado, sin llaves y sin dar salida a Internet a la base (CP-6, CP-9, SC-28). - Bucket privado, cifrado, versionado y solo por TLS; las copias se borran a los 90 días - Endpoint de S3 tipo gateway (sin costo por hora) en la tabla de rutas privada: el tráfico no pasa por Internet - Rol de la instancia con permiso solo para subir: desde bd-NN no se puede leer ni borrar lo ya copiado Uso: bash 05-respaldo-s3.sh crear | estado        (en CloudShell, después de 01-crear-infra.sh) Si la cuenta no deja crear roles: PERFIL_INSTANCIA=LabInstanc

[Abrir el archivo](<../../../../../plantillas/instalador/aws/05-respaldo-s3.sh>)

## Usa

- [[01-crear-infra (sh)]]
- [[s3-privado (sh)]]
- [[06-copia-s3 (sh)]]
- [[config (env)]]

## Lo usan

- [[README (md) · generador]]
- [[GUIA-AWS-MANUAL (md)]]
- [[s3-privado (sh)]]
- [[06-copia-s3 (sh)]]
- [[75-instalador-aws (sh)]]

## Conceptos

[[Configuración del despliegue]] · [[Copia en S3]] · [[Respaldo cifrado]] · [[Roles de la app]] · [[VPC y subredes]]

## Controles NIST

[[CP-6]] · [[CP-9]] · [[SC-28]]

Capa: [[Arquitectura]] · instalador

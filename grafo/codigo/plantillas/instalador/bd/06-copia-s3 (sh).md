---
tags: [codigo, instalador]
archivo: plantillas/instalador/bd/06-copia-s3.sh
---
# 06-copia-s3.sh

Opcional: después de cada respaldo diario, sube a S3 el archivo más reciente y su SHA-256 con el rol de la instancia (sin llaves). Requiere aws/05-respaldo-s3.sh y AWS CLI v2 en bd-NN (instálala mientras exista la NAT temporal: sudo snap install aws-cli --classic). Uso: sudo bash 06-copia-s3.sh s3://BUCKET Estado: NO desplegado en una cuenta real todavía.

[Abrir el archivo](<../../../../../plantillas/instalador/bd/06-copia-s3.sh>)

## Usa

- [[05-respaldo-s3 (sh)]]
- [[03-respaldo-cron (sh)]]
- [[config (env)]]

## Lo usan

- [[GUIA-AWS-MANUAL (md)]]
- [[05-respaldo-s3 (sh)]]

## Conceptos

[[Configuración del despliegue]] · [[Copia en S3]] · [[NAT temporal]] · [[Respaldo cifrado]]

Capa: [[Arquitectura]] · instalador

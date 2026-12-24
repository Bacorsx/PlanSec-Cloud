---
tags: [codigo, generador]
archivo: docker-compose.yml
---
# docker-compose.yml

Demo local de PlanSec-Cloud con una ferretería ficticia. docker compose up --build          App: https://localhost:8443 · Gestor: http://localhost:8080 docker compose logs app            muestra las credenciales, que se crean al azar en el primer arranque docker compose down -v             borra todo Reproduce la app, la base con TLS y el gestor. No reproduce la VPC, los Security Groups, el hardening de Ubuntu ni LUKS.

[Abrir el archivo](<../../docker-compose.yml>)

## Usa

- [[Dockerfile]]
- [[pg_hba (conf)]]
- [[preparar (sh)]]

## Lo usan

- [[README (md) · generador]]

## Conceptos

[[API v1]] · [[HTTPS]] · [[LUKS]] · [[Security Groups]] · [[VPC y subredes]]

Capa: [[Arquitectura]] · generador

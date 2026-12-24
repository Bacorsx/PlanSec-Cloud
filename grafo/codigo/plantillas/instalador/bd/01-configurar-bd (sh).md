---
tags: [codigo, instalador]
archivo: plantillas/instalador/bd/01-configurar-bd.sh
---
# 01-configurar-bd.sh

Configura el motor de BD en bd-NN: - escucha solo en la IP privada y exige TLS (certificado de bd firmado por una CA propia del proyecto, SC-8) - base plansec_NN con las tablas del negocio, usuarios, auditoría, tokens y límites - usuario exclusivo de la app solo desde la IP de web-NN, sin ALL, sin DELETE, y auditoría solo INSERT/SELECT (AU-9) Uso: sudo bash 01-configurar-bd.sh

[Abrir el archivo](<../../../../../plantillas/instalador/bd/01-configurar-bd.sh>)

## Usa

- [[pg_hba (conf)]]
- [[config (env)]]
- [[01-instalar-web (sh)]]

## Lo usan

- [[bd-iniciar (sh)]]
- [[generar]]
- [[PASO-A-PASO (md)]]
- [[50-app (sh)]]
- [[60-app-local (sh)]]

## Conceptos

[[Auditoría de la app]] · [[CA del proyecto]] · [[Configuración del despliegue]] · [[Límite de peticiones]] · [[Roles de la app]] · [[TLS web→bd]] · [[Token del gestor]]

## Controles NIST

[[AU-9]] · [[SC-8]]

Capa: [[Arquitectura]] · instalador

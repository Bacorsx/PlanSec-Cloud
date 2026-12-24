---
tags: [codigo, informe]
archivo: plantillas/sistema/app.js
---
# app.js

Sistema de gestión, planificación y generación del informe — PlanSec Todo el contenido vive en el objeto `datos` (IndexedDB del navegador + JSON exportable; localStorage solo de respaldo). El PDF se arma SOLO desde `datos`: no hay textos del informe fijos en el código.

[Abrir el archivo](<../../../../plantillas/sistema/app.js>)

## Lo usan

- [[index (html)]]

## Conceptos

[[API v1]] · [[Bloqueo por intentos]] · [[Borrador precargado]] · [[Capa de enfoque]] · [[Capa de informe]] · [[Cloudflare Pages]] · [[Diccionario]] · [[Firewall de host]] · [[HTTPS]] · [[IP elástica]] · [[LUKS]] · [[PDF desde los datos]] · [[Paquete de evidencia]] · [[Pruebas P1–P13]] · [[Respaldo cifrado]] · [[Roles de la app]] · [[Security Groups]] · [[TLS web→bd]] · [[Token del gestor]] · [[VPC y subredes]] · [[auditd]]

## Controles NIST

[[AC-3]] · [[AC-7]] · [[AU-9]] · [[SC-8]]

Capa: [[Arquitectura]] · informe

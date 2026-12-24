---
tags: [codigo, enfoque]
archivo: plantillas/app-caso/privado/nucleo.php
---
# nucleo.php

Núcleo de la aplicación · PlanSec {{NN}} Vive FUERA del webroot (/var/www/plansec). Contiene conexión a la BD con TLS verificado, sesión segura, autenticación con bloqueo por intentos, control de acceso por rol, CSRF, validación y auditoría. Las credenciales NO están en el código: se leen de /etc/plansec/db.ini (640 root:www-data).

[Abrir el archivo](<../../../../../plantillas/app-caso/privado/nucleo.php>)

## Lo usan

- [[README (md) · generador]]
- [[semilla (php)]]
- [[crear-usuario (php)]]
- [[api-v1 (php)]]
- [[api (php)]]
- [[index (php)]]
- [[evidencias (sh)]]
- [[01-instalar-web (sh)]]
- [[50-app (sh)]]

## Conceptos

[[API v1]] · [[Auditoría de la app]] · [[Bloqueo por intentos]] · [[CSRF y CSP]] · [[HTTPS]] · [[Límite de peticiones]] · [[Roles de la app]] · [[Sesión segura]] · [[TLS web→bd]] · [[Token del gestor]]

## Controles NIST

[[AC-12]] · [[AC-2]] · [[AC-3]] · [[AC-7]] · [[AU-2]] · [[AU-3]] · [[AU-9]] · [[IA-2]] · [[IA-5]] · [[SC-23]] · [[SC-5]] · [[SC-8]] · [[SI-10]] · [[SI-11]]

Capa: [[Arquitectura]] · enfoque

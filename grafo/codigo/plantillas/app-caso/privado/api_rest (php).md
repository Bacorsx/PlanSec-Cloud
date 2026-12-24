---
tags: [codigo, enfoque]
archivo: plantillas/app-caso/privado/api_rest.php
---
# api_rest.php

API REST /api/v1 de la aplicación (PlanSec {{NN}}): única puerta para que OTRO sistema lea o modifique la app. Vive fuera del webroot; el webroot solo tiene api-v1.php, que incluye este archivo. Dos credenciales con alcances distintos: tk_ sesión personal: login con un usuario de la app; opera con el rol de esa persona. Vence a los 15 min sin uso y a las 8 h tg_ token de servicio: lo crea un administrador para el gestor; solo GET de evidencia, indicadores y canal. Vence en 30 a 365 días Controles (NIST SP 800-53 Rev. 5) SC-8 solo HTTPS (Apache redirige el puerto 80) y HSTS IA-2 / IA-5 en la ba

[Abrir el archivo](<../../../../../plantillas/app-caso/privado/api_rest.php>)

## Usa

- [[evidencia (php)]]
- [[api-v1 (php)]]
- [[probar-api (py)]]

## Lo usan

- [[README (md) · generador]]
- [[api-v1 (php)]]

## Conceptos

[[API v1]] · [[Auditoría de la app]] · [[HTTPS]] · [[Límite de peticiones]] · [[Paquete de evidencia]] · [[Patrón de negocio]] · [[Roles de la app]] · [[Sesión segura]] · [[TLS web→bd]] · [[Token del gestor]]

## Controles NIST

[[AC-12]] · [[AC-3]] · [[AC-6]] · [[AC-7]] · [[AU-12]] · [[AU-2]] · [[AU-9]] · [[IA-2]] · [[IA-5]] · [[SC-5]] · [[SC-7]] · [[SC-8]] · [[SI-10]] · [[SI-11]]

Capa: [[Arquitectura]] · enfoque

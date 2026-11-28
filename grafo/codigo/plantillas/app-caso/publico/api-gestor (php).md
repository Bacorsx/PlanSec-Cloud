---
tags: [codigo, enfoque]
archivo: plantillas/app-caso/publico/api-gestor.php
---
# api-gestor.php

API de SOLO LECTURA para el gestor del proyecto (TI3062 NN {{NN}}). El gestor (otra aplicación, en Cloudflare Pages) lee aquí la evidencia medida en esta app. - Autenticación: «Authorization: Bearer tg_<prefijo>_<secreto>» (token creado por un administrador; se guarda solo su hash). - CORS: solo los orígenes definidos en /etc/ti3062/app.ini (gestor_origen), p. ej. https://ti3062-{{NN}}.pages.dev - Sin sesión ni cookies; no devuelve contraseñas, hashes ni datos personales de los registros.

[Abrir el archivo](<file:///C:/Users/Darcu/OneDrive/Desktop/seguridad/generador-ti3062/plantillas/app-caso/publico/api-gestor.php>)

## Usa

- [[evidencia (php)]]
- [[nucleo (php)]]
- [[patrones (php)]]

## Lo usan

- [[LEEME (md) · generador]]
- [[README (md) · generador]]
- [[generar_grafo (py)]]
- [[PASO-A-PASO (md)]]
- [[README-APP (md)]]
- [[README (md) · estudiante]]
- [[evidencia (php)]]
- [[index (php)]]
- [[01-instalar-web (sh)]]
- [[app (js) · informe]]
- [[50-app (sh)]]

## Conceptos

[[Auditoría de la app]] · [[Cloudflare Pages]] · [[HTTPS]] · [[Paquete de evidencia]] · [[Token del gestor]]

Capa: [[Arquitectura]] · enfoque

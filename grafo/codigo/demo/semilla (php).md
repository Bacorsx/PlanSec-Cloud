---
tags: [codigo, demo]
archivo: demo/semilla.php
---
# semilla.php

Datos ficticios de la demo (ferretería). Se ejecuta por consola y pasa por las mismas funciones que la app: valida, abre transacciones y audita. Crea un usuario por rol con contraseña aleatoria y un token de servicio de 30 días. Uso: PLANSEC_CREDENCIALES=<archivo> php semilla.php No hace nada si ya hay usuarios.

[Abrir el archivo](<../../../demo/semilla.php>)

## Usa

- [[nucleo (php)]]
- [[patrones (php)]]

## Lo usan

- [[Dockerfile]]
- [[app-iniciar (sh)]]
- [[60-app-local (sh)]]
- [[probar-api (py)]]

## Conceptos

[[Auditoría de la app]] · [[Roles de la app]] · [[Token del gestor]]

Capa: [[Arquitectura]] · demo

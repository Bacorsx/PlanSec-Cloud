---
tags: [codigo, pruebas]
archivo: pruebas/60-app-local.sh
---
# 60-app-local.sh

Levanta la app generada con su base y TLS en una carpeta temporal y le corre probar-api.py. No toca el sistema: puertos altos en 127.0.0.1, sin systemd, sin /etc y sin contraseñas fijas. Al terminar borra todo. Usa los GRANT del instalador real, la configuración de Apache de la demo y sus datos ficticios. Uso: bash 60-app-local.sh [tema] [postgresql|mariadb]        (por defecto: ferreteria postgresql) EXPLORAR=1 bash 60-app-local.sh    deja la app abierta para usarla en el navegador, hasta Ctrl+C Requiere: python3, openssl, apache2 con PHP 8.3 (pdo_pgsql, pdo_mysql, mbstring) y PostgreSQL o Ma

[Abrir el archivo](<../../../pruebas/60-app-local.sh>)

## Usa

- [[apache (conf)]]
- [[pg_hba (conf)]]
- [[semilla (php)]]
- [[generar]]
- [[api-v1 (php)]]
- [[01-configurar-bd (sh)]]
- [[config (env)]]
- [[01-instalar-web (sh)]]
- [[probar-api (py)]]

## Lo usan

- [[LEEME (md)]]

## Conceptos

[[API v1]] · [[Auditoría de la app]] · [[CA del proyecto]] · [[CSRF y CSP]] · [[Capa de enfoque]] · [[Configuración del despliegue]] · [[HTTPS]] · [[TLS web→bd]] · [[Token del gestor]]

Capa: [[Arquitectura]] · pruebas

---
tags: [codigo, pruebas]
archivo: pruebas/probar-api.py
---
# probar-api.py

Prueba de caja negra de /api/v1. Lee /esquema, así que sirve para cualquier rubro. Solo usa la biblioteca estándar. python probar-api.py https://localhost:8443/api/v1 --inseguro --credenciales credenciales.txt El archivo de credenciales es el que crea demo/semilla.php: líneas «ADMIN usuario clave», «OPERADOR …», «AUDITOR …» y «TOKEN_GESTOR tg_…». Crea registros de prueba: no la uses contra una app con datos reales.

[Abrir el archivo](<../../../pruebas/probar-api.py>)

## Usa

- [[semilla (php)]]

## Lo usan

- [[api_rest (php)]]
- [[60-app-local (sh)]]
- [[LEEME (md)]]

## Conceptos

[[API v1]] · [[CSRF y CSP]] · [[HTTPS]] · [[Paquete de evidencia]] · [[Patrón de negocio]] · [[Roles de la app]] · [[TLS web→bd]]

Capa: [[Arquitectura]] · pruebas

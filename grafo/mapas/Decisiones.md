---
tags: [mapa]
---
# Decisiones y por qué

- **Dos aplicaciones separadas en un repositorio** ([[Capas de la app]]): el gestor solo puede leer evidencia; no comparte sesión, base ni permisos con la app.
- **BD en EC2 bd-NN** en vez de RDS: permite controlar el sistema operativo (LUKS, auditd, sudo). A cambio, parches y recuperación quedan a cargo de la empresa.
- **Ubuntu 24.04**: 26.04 trae sudo-rs, que no acepta las directivas de registro de sudo.
- **Llaves ED25519** por usuario y [[MFA TOTP]] para administración: una llave robada no basta para administrar.
- **[[NAT temporal]]**: la subred privada debe quedar sin salida al final.
- **[[IP elástica]]**: la IP automática cambia al detener la instancia.
- **[[TLS web→bd]] con [[CA del proyecto]]** y verificación estricta: SC-8 en tránsito entre instancias.
- **Usuario de BD sin DELETE** y auditoría solo INSERT/SELECT: AC-6 y AU-9.
- **[[Diccionario]] como fuente única** y **[[Borrador precargado]]**: sugerir sin reemplazar la evidencia real.
- **Lectura en vivo con [[Token del gestor]]** (Bearer, CORS por origen, hash en BD, auditada) en vez de compartir sesión: las apps no comparten sesión (SameSite=Strict) ni dominio.
- **Una sola API** ([[API v1]]) con dos credenciales: la personal opera con su rol; la de servicio solo lee.
- **[[Límite de peticiones]]** también sin credenciales: antes, cada petición anónima agregaba una fila a la auditoría.

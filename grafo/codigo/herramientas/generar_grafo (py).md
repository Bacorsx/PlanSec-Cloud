---
tags: [codigo, herramientas]
archivo: herramientas/generar_grafo.py
---
# generar_grafo.py

Genera la bóveda Obsidian `grafo/` con el mapa del proyecto PlanSec-Cloud. Uso (desde la raíz del repositorio): python herramientas/generar_grafo.py - codigo/ una nota por archivo: qué hace, qué usa, quién lo usa, conceptos y controles NIST - conceptos/ conceptos del proyecto, glosario y los 46 controles NIST del diccionario - mapas/ flujo, arquitectura, capas, instalación, pruebas, decisiones y diccionario - notas/ notas propias (pendientes, sesiones): el generador NUNCA las toca Abre `grafo/` como bóveda en Obsidian y usa la vista de grafo (Ctrl+G): los colores son las capas.

[Abrir el archivo](<../../../herramientas/generar_grafo.py>)

## Usa

- [[catalogo]]
- [[diccionario]]
- [[generar]]
- [[pre-push]]
- [[revisar-instalador (sh)]]
- [[verificar-secretos (sh)]]
- [[temas]]

## Conceptos

[[API v1]] · [[Auditoría de la app]] · [[Bloqueo por intentos]] · [[Borrador precargado]] · [[CA del proyecto]] · [[CSRF y CSP]] · [[Capa de enfoque]] · [[Capa de informe]] · [[Cifrado EBS e IMDSv2]] · [[CloudTrail]] · [[Cloudflare Pages]] · [[Configuración del despliegue]] · [[Copia en S3]] · [[Diccionario]] · [[Endurecimiento del SO]] · [[Firewall de host]] · [[HTTPS]] · [[IP elástica]] · [[LUKS]] · [[Límite de peticiones]] · [[MFA TOTP]] · [[Manifiesto de scripts]] · [[NAT temporal]] · [[PDF desde los datos]] · [[Paquete de evidencia]] · [[Patrón de negocio]] · [[Pruebas P1–P13]] · [[Respaldo cifrado]] · [[Revisión de secretos]] · [[Roles de la app]] · [[Security Groups]] · [[Sesión segura]] · [[TLS web→bd]] · [[Token del gestor]] · [[VPC y subredes]] · [[auditd]]

## Controles NIST

[[AC-6]] · [[AC-7]] · [[AU-9]] · [[SC-5]] · [[SC-8]]

Capa: [[Arquitectura]] · herramientas

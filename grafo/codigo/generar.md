---
tags: [codigo, generador]
archivo: generar.py
---
# generar.py

PlanSec-Cloud: kit de despliegue seguro en AWS para pymes. Con los datos de una empresa genera una carpeta plansec-NN con: - app-aws/: aplicación PHP del negocio (usuarios por rol, auditoría, API /api/v1) y su instalador - app-aws/instalador/: scripts para AWS (VPC, SG, EC2, NAT temporal, snapshots, CloudTrail, S3) y para los servidores - gestor/ + data/: sitio estático que registra controles, pruebas y evidencia, y genera el informe en PDF - PASO-A-PASO.md y GUIA-AWS-MANUAL.md con los nombres, IP y comandos de esa empresa El código NN (01 a 99) distingue cada despliegue y define su red: 10.NN

[Abrir el archivo](<../../generar.py>)

## Usa

- [[README (md) · generador]]
- [[catalogo]]
- [[diccionario]]
- [[GUIA-AWS-MANUAL (md)]]
- [[PASO-A-PASO (md)]]
- [[README-APP (md)]]
- [[README-GESTOR (md)]]
- [[crear-usuario (php)]]
- [[pre-push]]
- [[01-crear-infra (sh)]]
- [[02-nat-temporal (sh)]]
- [[03-snapshots-y-evidencias (sh)]]
- [[01-configurar-bd (sh)]]
- [[02-luks-respaldos (sh)]]
- [[03-respaldo-cron (sh)]]
- [[04-probar-restauracion (sh)]]
- [[01-hardening (sh)]]
- [[evidencias (sh)]]
- [[revisar-instalador (sh)]]
- [[verificar-secretos (sh)]]
- [[01-instalar-web (sh)]]
- [[index (html)]]

## Lo usan

- [[README (md) · generador]]
- [[catalogo]]
- [[Dockerfile]]
- [[diccionario]]
- [[generar_grafo (py)]]
- [[50-app (sh)]]
- [[60-app-local (sh)]]
- [[70-generador (sh)]]
- [[75-instalador-aws (sh)]]
- [[run (sh)]]

## Conceptos

[[API v1]] · [[Auditoría de la app]] · [[Bloqueo por intentos]] · [[Borrador precargado]] · [[CA del proyecto]] · [[CSRF y CSP]] · [[Capa de enfoque]] · [[Capa de informe]] · [[Cifrado EBS e IMDSv2]] · [[CloudTrail]] · [[Cloudflare Pages]] · [[Configuración del despliegue]] · [[Diccionario]] · [[Endurecimiento del SO]] · [[Firewall de host]] · [[HTTPS]] · [[IP elástica]] · [[LUKS]] · [[Límite de peticiones]] · [[MFA TOTP]] · [[Manifiesto de scripts]] · [[NAT temporal]] · [[PDF desde los datos]] · [[Patrón de negocio]] · [[Pruebas P1–P13]] · [[Respaldo cifrado]] · [[Revisión de secretos]] · [[Roles de la app]] · [[Security Groups]] · [[Sesión segura]] · [[TLS web→bd]] · [[Token del gestor]] · [[VPC y subredes]] · [[auditd]]

## Controles NIST

[[AC-11]] · [[AC-12]] · [[AC-17]] · [[AC-2]] · [[AC-3]] · [[AC-5]] · [[AC-6]] · [[AC-7]] · [[AC-8]] · [[AU-11]] · [[AU-12]] · [[AU-2]] · [[AU-3]] · [[AU-6]] · [[AU-8]] · [[AU-9]] · [[CM-2]] · [[CM-6]] · [[CM-7]] · [[CP-10]] · [[CP-2]] · [[CP-4]] · [[CP-6]] · [[CP-7]] · [[CP-9]] · [[IA-2]] · [[IA-5]] · [[IR-4]] · [[IR-6]] · [[RA-3]] · [[RA-5]] · [[SC-12]] · [[SC-13]] · [[SC-23]] · [[SC-28]] · [[SC-5]] · [[SC-7]] · [[SC-8]] · [[SI-10]] · [[SI-11]] · [[SI-2]] · [[SI-4]]

Capa: [[Arquitectura]] · generador

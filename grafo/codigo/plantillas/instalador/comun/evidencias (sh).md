---
tags: [codigo, instalador]
archivo: plantillas/instalador/comun/evidencias.sh
---
# evidencias.sh

Muestra en pantalla (con hostname y fecha) la evidencia de cada control para capturar. Uso: sudo bash evidencias.sh [seccion]    secciones: identidad ssh mfa sudo auditd sesiones tls firewall red bd luks respaldo todo

[Abrir el archivo](<../../../../../plantillas/instalador/comun/evidencias.sh>)

## Usa

- [[pg_hba (conf)]]
- [[nucleo (php)]]
- [[config (env)]]

## Lo usan

- [[generar]]
- [[GUIA-AWS-MANUAL (md)]]
- [[PASO-A-PASO (md)]]
- [[03-snapshots-y-evidencias (sh)]]
- [[capturas (sh)]]

## Conceptos

[[CA del proyecto]] · [[Configuración del despliegue]] · [[Endurecimiento del SO]] · [[Firewall de host]] · [[HTTPS]] · [[LUKS]] · [[Pruebas P1–P13]] · [[Respaldo cifrado]] · [[TLS web→bd]] · [[auditd]]

## Controles NIST

[[SC-8]]

Capa: [[Arquitectura]] · instalador

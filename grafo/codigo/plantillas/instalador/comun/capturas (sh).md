---
tags: [codigo, instalador]
archivo: plantillas/instalador/comun/capturas.sh
---
# capturas.sh

Capturas automáticas para el gestor: ejecuta las secciones de evidencias.sh en ESTA instancia y entrega su salida real en JSON (host, fecha UTC, comando y sha256 de cada salida). El gestor dibuja cada salida como imagen y la pone en la fila de la bitácora o en la prueba que corresponde; el PDF las incluye solo. Uso (desde tu PC, la salida queda en tu PC y no en el servidor): ssh web-{{NN}} "sudo bash ~/plansec-{{NN}}/app-aws/instalador/comun/capturas.sh" > capturas-web-{{NN}}.json ssh bd-{{NN}}  "sudo bash ~/plansec-{{NN}}/app-aws/instalador/comun/capturas.sh" > capturas-bd-{{NN}}.json Luego, 

[Abrir el archivo](<../../../../../plantillas/instalador/comun/capturas.sh>)

## Usa

- [[evidencias (sh)]]
- [[config (env)]]

## Lo usan

- [[PASO-A-PASO (md)]]
- [[README-GESTOR (md)]]
- [[capturas (js)]]

## Conceptos

[[CA del proyecto]] · [[Capa de enfoque]] · [[Configuración del despliegue]] · [[Endurecimiento del SO]] · [[Firewall de host]] · [[LUKS]] · [[MFA TOTP]] · [[Pruebas P1–P13]] · [[Respaldo cifrado]] · [[auditd]]

## Controles NIST

[[AC-17]] · [[AC-2]] · [[AC-6]] · [[AU-2]] · [[CP-9]] · [[IA-2]] · [[SC-28]] · [[SC-7]] · [[SC-8]]

Capa: [[Arquitectura]] · instalador

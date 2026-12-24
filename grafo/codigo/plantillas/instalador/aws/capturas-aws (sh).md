---
tags: [codigo, instalador]
archivo: plantillas/instalador/aws/capturas-aws.sh
---
# capturas-aws.sh

Capturas automáticas de la consola AWS para el gestor. Se ejecuta en CloudShell (us-east-1) y solo LEE: describe-* y get-trail-status; no crea ni cambia nada. Busca los recursos por su etiqueta Name (VPC-NN, rt-privada-NN, web-NN, bd-NN…), así sirve aunque la infraestructura se haya creado a mano en la consola. Uso en CloudShell: bash capturas-aws.sh > capturas-aws.json        → Acciones → Descargar archivo → capturas-aws.json Luego, en el gestor: Implementación → «Importar capturas automáticas».

[Abrir el archivo](<../../../../../plantillas/instalador/aws/capturas-aws.sh>)

## Lo usan

- [[GUIA-AWS-MANUAL (md)]]
- [[PASO-A-PASO (md)]]
- [[README-GESTOR (md)]]
- [[capturas (js)]]
- [[75-instalador-aws (sh)]]

## Conceptos

[[Cifrado EBS e IMDSv2]] · [[CloudTrail]] · [[Security Groups]] · [[VPC y subredes]]

## Controles NIST

[[AU-11]] · [[AU-2]] · [[AU-9]] · [[CP-9]] · [[SC-7]]

Capa: [[Arquitectura]] · instalador

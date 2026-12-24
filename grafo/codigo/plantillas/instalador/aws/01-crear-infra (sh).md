---
tags: [codigo, instalador]
archivo: plantillas/instalador/aws/01-crear-infra.sh
---
# 01-crear-infra.sh

Crea en AWS (receptor del despliegue) toda la red y las dos instancias del proyecto. Ejecutar en AWS CloudShell o en un PC con AWS CLI y credenciales temporales de tu cuenta. Uso: bash 01-crear-infra.sh <TU_IP_PUBLICA>      (ej: 190.20.30.40)

[Abrir el archivo](<../../../../../plantillas/instalador/aws/01-crear-infra.sh>)

## Usa

- [[02-nat-temporal (sh)]]
- [[config (env)]]

## Lo usan

- [[README (md) · generador]]
- [[generar]]
- [[GUIA-AWS-MANUAL (md)]]
- [[PASO-A-PASO (md)]]
- [[05-respaldo-s3 (sh)]]
- [[revisar-instalador (sh)]]
- [[75-instalador-aws (sh)]]

## Conceptos

[[Cifrado EBS e IMDSv2]] · [[Configuración del despliegue]] · [[HTTPS]] · [[IP elástica]] · [[LUKS]] · [[NAT temporal]] · [[Security Groups]] · [[VPC y subredes]]

## Controles NIST

[[SC-28]]

Capa: [[Arquitectura]] · instalador

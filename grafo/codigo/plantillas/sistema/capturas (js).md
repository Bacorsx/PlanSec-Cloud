---
tags: [codigo, informe]
archivo: plantillas/sistema/capturas.js
---
# capturas.js

Capturas automáticas: el gestor importa la salida real de los comandos de evidencia (JSON de comun/capturas.sh en web-NN y bd-NN, y de aws/capturas-aws.sh en CloudShell), la dibuja como imagen de terminal y la deja en la fila de la bitácora o en la prueba que corresponde. El PDF las incluye igual que una captura subida a mano. Cada imagen dice que fue generada desde la salida del comando, con host, fecha UTC y sha256 de esa salida. El texto de cada salida queda en datos._capturas[clave][host] para volver a dibujar la imagen cuando llega otro host. Nunca cambia el «Resultado» de una prueba: eso

[Abrir el archivo](<../../../../plantillas/sistema/capturas.js>)

## Usa

- [[capturas-aws (sh)]]
- [[capturas (sh)]]

## Lo usan

- [[README (md) · documentos]]
- [[index (html)]]

## Conceptos

[[Capa de enfoque]] · [[Firewall de host]] · [[LUKS]] · [[Pruebas P1–P13]] · [[Respaldo cifrado]] · [[Security Groups]] · [[VPC y subredes]]

## Controles NIST

[[CP-10]] · [[CP-9]] · [[IA-2]] · [[SC-28]] · [[SC-7]]

Capa: [[Arquitectura]] · informe

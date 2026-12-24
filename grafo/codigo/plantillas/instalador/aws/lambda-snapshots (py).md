---
tags: [codigo, instalador]
archivo: plantillas/instalador/aws/lambda-snapshots.py
---
# lambda-snapshots.py

Refuerzo opcional: snapshot diario de los volúmenes de web-{{NN}} y bd-{{NN}}. Patrón EventBridge → Lambda. Aquí la base vive en bd-{{NN}} (EC2), así que la Lambda NO toca la base: solo pide a EC2 snapshots de los discos y borra los que creó hace más de RETENCION_DIAS días. No necesita credenciales en el código: usa el rol de ejecución (en una cuenta de laboratorio, LabRole). Consola: Lambda → Crear función → Python 3.12 → rol existente LabRole → pegar este código. Configuración → Variables de entorno: NN={{NN}}, RETENCION_DIAS={{RETENCION}} · Tiempo de espera: 1 min. Programación: EventBridge

[Abrir el archivo](<../../../../../plantillas/instalador/aws/lambda-snapshots.py>)

## Lo usan

- [[GUIA-AWS-MANUAL (md)]]
- [[70-generador (sh)]]

Capa: [[Arquitectura]] · instalador

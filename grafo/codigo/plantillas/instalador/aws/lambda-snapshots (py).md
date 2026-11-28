---
tags: [codigo, instalador]
archivo: plantillas/instalador/aws/lambda-snapshots.py
---
# lambda-snapshots.py

Refuerzo opcional (no lo exige la pauta): snapshot diario de los volúmenes de web-{{NN}} y bd-{{NN}}. Adaptado del patrón EventBridge → Lambda de la evaluación anterior (allí respaldaba RDS en S3). Aquí la base vive en bd-{{NN}} (EC2), así que la Lambda NO toca la base: solo pide a EC2 snapshots de los discos y borra los que creó hace más de RETENCION_DIAS días. No necesita credenciales en el código: usa el rol de ejecución (en AWS Academy, LabRole). Consola: Lambda → Crear función → Python 3.12 → rol existente LabRole → pegar este código. Configuración → Variables de entorno: NN={{NN}}, RETEN

[Abrir el archivo](<file:///C:/Users/Darcu/OneDrive/Desktop/seguridad/generador-ti3062/plantillas/instalador/aws/lambda-snapshots.py>)

## Lo usan

- [[README (md) · generador]]
- [[GUIA-AWS-MANUAL (md)]]
- [[README (md) · estudiante]]
- [[70-generador (sh)]]

## Conceptos

[[AWS Academy]]

Capa: [[Arquitectura]] · instalador

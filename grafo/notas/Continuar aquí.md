---
tags: [nota, continuar]
---
# Continuar aquí

Punto de partida para retomar PlanSec-Cloud. Actualizado el 2026-12-24.

## Qué es
Kit que genera un despliegue seguro en AWS para una pyme: la app del negocio, su instalador, un gestor de controles y evidencia, y la guía [[PASO-A-PASO (md)]]. Ver [[Capas de la app]] y [[Decisiones]].

## Cómo retomar
1. Leer [[00 Inicio]] → [[Flujo]] → [[Decisiones]].
2. Generar un proyecto: `python generar.py --codigo 07 --empresa "Ferretería El Faro SpA" --github usuario --tema ferreteria --forzar`.
3. Probar: `bash pruebas/60-app-local.sh` y `bash pruebas/70-generador.sh`. Ver [[Pruebas]].
4. Tras cambiar código: `python herramientas/generar_grafo.py`.

## Convenciones
- Textos en español de Chile.
- Los scripts muestran evidencia y piden lo secreto sin guardarlo ni imprimirlo.
- Las sugerencias del gestor nunca sobrescriben lo escrito.
- Lo que no se ha probado se dice: ver [[Pendientes]].

## Historial
- 2026-11-25 a 27: generador, app por patrón de negocio, TLS web→bd, diccionario NIST, LUKS y revisión de secretos.
- 2026-12-24: enfoque en pymes, [[API v1]], [[Límite de peticiones]], arreglo de [[MFA TOTP]], [[CloudTrail]], [[Cifrado EBS e IMDSv2]], [[Copia en S3]], demo con Docker y pruebas automáticas.

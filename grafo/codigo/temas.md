---
tags: [codigo, generador]
archivo: temas.py
---
# temas.py

Rubros de la aplicación (la app que corre en web-NN). Cada temática tiene un PATRÓN de negocio que define sus funciones (no es solo un formulario o bitácora): inventario → stock por ítem, movimientos de entrada/salida con validación de stock, stock crítico, valorización reservas → agenda por recurso sin dobles reservas (bloque horario o rango de fechas), disponibilidad, cancelar/completar prestamos → préstamo solo de ítems disponibles, devolución, atrasos, mantención y ranking ordenes → flujo de estados (avanzar), prioridad/severidad, tiempos de cierre, montos o RTO opcionales membresias → pla

[Abrir el archivo](<../../temas.py>)

## Lo usan

- [[README (md) · generador]]
- [[catalogo]]
- [[Dockerfile]]
- [[generar_grafo (py)]]
- [[70-generador (sh)]]

## Conceptos

[[Auditoría de la app]] · [[Patrón de negocio]] · [[Pruebas P1–P13]] · [[Respaldo cifrado]] · [[Roles de la app]]

## Controles NIST

[[AC-3]] · [[AU-2]] · [[SI-10]]

Capa: [[Arquitectura]] · generador

---
tags: [nist]
---
# CP-9 · System Backup

**Familia:** CP · Contingencia · **Capa:** Proveedor

Respaldar la información del sistema.

- **Riesgo que mitiga:** Pérdida de datos por falla o error humano
- **Punto de aplicación (plantilla):** cron diario con dump de la BD hacia /respaldos (LUKS)
- **Evidencia sugerida:** cat /etc/cron.d/plansec-respaldo; ls -lh /respaldos
- **Prueba asociada:** —

## Dónde aparece en el código

- [[05-respaldo-s3 (sh)]]
- [[05-tras-reinicio (sh)]]
- [[capturas (js)]]
- [[capturas (sh)]]
- [[capturas-aws (sh)]]
- [[diccionario]]
- [[generar]]

Ver [[Diccionario del proyecto]]

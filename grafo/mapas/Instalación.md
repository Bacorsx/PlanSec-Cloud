---
tags: [mapa]
---
# Orden de instalación

| Paso | Dónde | Script |
|---|---|---|
| 0 | PC / CloudShell | [[revisar-instalador (sh)]] |
| 1 | CloudShell | [[01-crear-infra (sh)]], [[02-nat-temporal (sh)]] crear y [[04-cloudtrail (sh)]] |
| 2 | bd-NN | [[00-paquetes (sh)]] bd → NAT eliminar → [[01-configurar-bd (sh)]] |
| 3 | web-NN | [[00-paquetes (sh)]] web → [[01-instalar-web (sh)]] |
| 4 | ambas | [[01-hardening (sh)]] → TOTP → [[99-cerrar-ubuntu (sh)]] |
| 5 | bd-NN | [[02-luks-respaldos (sh)]] → [[03-respaldo-cron (sh)]] → [[04-probar-restauracion (sh)]] |
| 6 | CloudShell | [[03-snapshots-y-evidencias (sh)]] (snapshots + AMI) |
| Opcional | CloudShell y bd-NN | [[05-respaldo-s3 (sh)]] → [[06-copia-s3 (sh)]] |
| Siempre | bd-NN | [[05-tras-reinicio (sh)]] tras reiniciar |
| Evidencias | ambas | [[evidencias (sh)]], [[capturas (sh)]] y [[capturas-aws (sh)]] |

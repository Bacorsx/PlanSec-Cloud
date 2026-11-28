---
tags: [mapa]
---
# Flujo: del generador a la defensa

1. [[generar]] lee [[catalogo]], [[temas]] y [[diccionario]] y elige la variante del estudiante ([[Variabilidad por estudiante]]).
2. Escribe el repositorio `ti3062-NN`: dos aplicaciones separadas: la [[Capa de informe]] (gestor) en `gestor/` y la [[Capa de enfoque]] (app de AWS) en `app-aws/` con su instalador, más `data/` (proyecto + diccionario).
3. El repositorio se publica en GitHub ([[Revisión de secretos]] antes de cada push) y la capa de informe en [[Cloudflare Pages]].
4. En AWS ([[AWS Academy]]): [[revisar-instalador (sh)]] → [[01-crear-infra (sh)]] ([[VPC y subredes]], [[Security Groups]], [[IP elástica]]) → [[02-nat-temporal (sh)]].
5. bd-NN: [[00-paquetes (sh)]] → [[01-configurar-bd (sh)]] ([[TLS web→bd]], [[CA del proyecto]]) → [[02-luks-respaldos (sh)]] ([[LUKS]]) → [[03-respaldo-cron (sh)]] → [[04-probar-restauracion (sh)]].
6. web-NN: [[01-instalar-web (sh)]] ([[HTTPS]], primer administrador) → [[01-hardening (sh)]] ([[Endurecimiento del SO]], [[MFA TOTP]], [[auditd]], [[Firewall de host]]).
7. El administrador de la app crea un [[Token del gestor]]; el gestor ([[Capa de informe]]) lee en vivo el [[Paquete de evidencia]] de la app ([[Capa de enfoque]]) por `api-gestor.php`, se revisan los [[Borrador precargado|borradores]] y se genera el PDF ([[PDF desde los datos]]).
8. Tras cada reinicio del laboratorio: [[05-tras-reinicio (sh)]].

Ver [[Arquitectura]] · [[Instalación]] · [[Pruebas]]

---
tags: [codigo, instalador]
archivo: plantillas/instalador/web/01-instalar-web.sh
---
# 01-instalar-web.sh

Despliega en web-NN la aplicación del caso (app-aws). El gestor es OTRA aplicación (Cloudflare Pages) que la lee por api-gestor.php con un token de solo lectura; aquí solo se define desde qué origen puede leerla (/etc/ti3062/app.ini). - Webroot (/var/www/html): solo index.php, api.php, api-gestor.php, app.js y estilo.css - Lógica y configuración fuera del webroot (/var/www/ti3062); credenciales en /etc/ti3062/db.ini (640 root:www-data) - Conexión a bd-NN por TLS verificando el certificado con la CA del proyecto (SC-8); HTTPS con redirección desde HTTP - Crea el primer usuario administrador de 

[Abrir el archivo](<file:///C:/Users/Darcu/OneDrive/Desktop/seguridad/generador-ti3062/plantillas/instalador/web/01-instalar-web.sh>)

## Usa

- [[crear-usuario (php)]]
- [[nucleo (php)]]
- [[api-gestor (php)]]
- [[api (php)]]
- [[estilo (css)]]
- [[index (php)]]
- [[config (env)]]
- [[index (html)]]

## Lo usan

- [[README (md) · generador]]
- [[generar]]
- [[GUIA-AWS-MANUAL (md)]]
- [[PASO-A-PASO (md)]]
- [[README-APP (md)]]
- [[01-configurar-bd (sh)]]
- [[50-app (sh)]]

## Conceptos

[[CA del proyecto]] · [[Capa de enfoque]] · [[Cloudflare Pages]] · [[HTTPS]] · [[IP elástica]] · [[Pruebas P1–P13]] · [[TLS web→bd]] · [[Token del gestor]]

## Controles NIST

[[SC-8]]

Capa: [[Arquitectura]] · instalador

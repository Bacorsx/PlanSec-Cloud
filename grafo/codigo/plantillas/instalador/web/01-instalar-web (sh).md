---
tags: [codigo, instalador]
archivo: plantillas/instalador/web/01-instalar-web.sh
---
# 01-instalar-web.sh

Despliega en web-NN la aplicación del negocio (app-aws). El gestor es OTRA aplicación (Cloudflare Pages) que la lee por /api/v1 con un token de solo lectura; aquí solo se define desde qué origen puede leerla (/etc/plansec/app.ini). - Webroot (/var/www/html): solo index.php, api.php, api-v1.php, app.js y estilo.css - Lógica y configuración fuera del webroot (/var/www/plansec); credenciales en /etc/plansec/db.ini (640 root:www-data) - Conexión a bd-NN por TLS verificando el certificado con la CA del proyecto (SC-8); HTTPS con redirección desde HTTP - Crea el primer usuario administrador de la ap

[Abrir el archivo](<../../../../../plantillas/instalador/web/01-instalar-web.sh>)

## Usa

- [[crear-usuario (php)]]
- [[nucleo (php)]]
- [[api-v1 (php)]]
- [[api (php)]]
- [[estilo (css)]]
- [[index (php)]]
- [[config (env)]]
- [[index (html)]]

## Lo usan

- [[apache (conf)]]
- [[generar]]
- [[PASO-A-PASO (md)]]
- [[01-configurar-bd (sh)]]
- [[50-app (sh)]]
- [[60-app-local (sh)]]

## Conceptos

[[API v1]] · [[CA del proyecto]] · [[Capa de enfoque]] · [[Cloudflare Pages]] · [[Configuración del despliegue]] · [[HTTPS]] · [[IP elástica]] · [[Pruebas P1–P13]] · [[TLS web→bd]]

## Controles NIST

[[SC-8]]

Capa: [[Arquitectura]] · instalador

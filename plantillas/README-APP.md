# app-aws · {{APP_CASO}} (web-{{NN}})

Aplicación del caso **{{TEMA_TITULO}}** que se despliega en AWS. Es una aplicación distinta del gestor del proyecto (`../gestor/`), como exige la pauta.

| | |
|---|---|
| **Servidor web** | web-{{NN}} · 10.{{NNIP}}.1.10 · https://&lt;IP_ELASTICA&gt;/ |
| **Base de datos** | bd-{{NN}} · 10.{{NNIP}}.2.10 · {{MOTOR_NOMBRE}} con TLS obligatorio |
| **Tablas** | `usuarios_app`, `{{TABLA_PADRE}}`, `{{TABLA_HIJO}}`, `auditoria_app`, `tokens_gestor` |

## Carpetas

```
publico/      Webroot (/var/www/html): index.php, api.php, api-gestor.php, app.js, estilo.css
privado/      Lógica fuera del webroot (/var/www/ti3062): núcleo, reglas del tema y evidencia
instalador/   Scripts por servidor (comun/, web/, bd/, aws/), esquema.sql, MANIFIESTO.sha256 y verificadores
```

## Instalación (resumen; detalle en ../PASO-A-PASO.md)

1. `bash instalador/revisar-instalador.sh` antes de instalar.
2. En bd-{{NN}}: `sudo bash instalador/bd/01-configurar-bd.sh` (CA del proyecto, TLS, usuario sin DELETE).
3. En web-{{NN}}: `sudo bash instalador/web/01-instalar-web.sh` (pide la CA y la contraseña de la app, crea el primer administrador y escribe `/etc/ti3062/app.ini`).

## Lectura desde el gestor (api-gestor.php)

- El administrador crea un token en **Usuarios → Acceso del gestor**. Se muestra una sola vez; la base guarda solo su hash SHA-256.
- El gestor envía `Authorization: Bearer <token>` y recibe la evidencia medida: canal TLS web → bd, conteo de tablas, eventos de auditoría y pruebas medidas. No incluye contraseñas, hashes ni registros del negocio.
- Solo responde a los orígenes de `gestor_origen` en `/etc/ti3062/app.ini` (por defecto `https://ti3062-{{NN}}.pages.dev`). Para cambiarlo: `GESTOR_ORIGEN="https://… " sudo -E bash instalador/web/01-instalar-web.sh`.
- Cada lectura queda en `auditoria_app` (`lectura_gestor`, o `token_invalido` si falla). Un token se revoca desde la misma tabla de tokens.

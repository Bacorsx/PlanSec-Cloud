# plansec-{{NN}} · {{EMPRESA}}

Aplicación **{{APP_CASO}}** ({{TEMA_TITULO}}) desplegada en AWS, y un gestor que registra sus controles de seguridad, pruebas y evidencia. Generado con PlanSec-Cloud el {{FECHA}}.

| Aplicación | Qué hace | Dónde corre | Carpeta |
|---|---|---|---|
| **{{APP_CASO}}** | Opera el negocio: usuarios por rol, reglas, reportes, auditoría y API | `web-{{NN}}` en AWS, con la base en `bd-{{NN}}` | [`app-aws/`](app-aws/README.md) |
| **Gestor** | Registra controles NIST, pruebas, hallazgos y riesgos; genera el informe en PDF | Cloudflare Pages o cualquier hosting estático | [`gestor/`](gestor/README.md) y `data/` |

Están separadas a propósito: no comparten código, sesión ni base de datos. El gestor solo puede **leer** la evidencia de la app, por `/api/v1/evidencia` y con un token que vence.

## Por dónde empezar

1. [PASO-A-PASO.md](PASO-A-PASO.md): despliegue completo, con los nombres, IP y comandos de este proyecto.
2. [GUIA-AWS-MANUAL.md](GUIA-AWS-MANUAL.md): la misma red creada a mano en la consola de AWS, y los refuerzos opcionales.

## Estructura

```
gestor/                    Sitio estático: index.html, app.js, capturas.js, config.js, styles.css y vendor/ (jsPDF)
data/                      Datos del proyecto y diccionario de controles, en JSON
_headers                   Cabeceras de seguridad del gestor (CSP) para Cloudflare Pages
app-aws/publico            Webroot mínimo de la app
app-aws/privado            Lógica de la app y de la API, fuera del webroot
app-aws/instalador/aws     Red, instancias, NAT temporal, snapshots, CloudTrail y S3
app-aws/instalador/comun   Paquetes, hardening, evidencia y capturas
app-aws/instalador/bd      Base de datos con TLS, LUKS, respaldo y restauración
app-aws/instalador/web     Apache, HTTPS y publicación de la app
```

## Secretos

El repositorio no debe contener llaves privadas, códigos TOTP, contraseñas ni tokens. `app-aws/instalador/verificar-secretos.sh` lo revisa y el gancho `.githooks/pre-push` lo ejecuta antes de cada push (`git config core.hooksPath .githooks`).

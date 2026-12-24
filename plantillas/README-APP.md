# {{APP_CASO}} · web-{{NN}}

| | |
|---|---|
| **Servidor web** | web-{{NN}} · 10.{{NNIP}}.1.10 · https://&lt;IP_ELASTICA&gt;/ |
| **Base de datos** | bd-{{NN}} · 10.{{NNIP}}.2.10 · {{MOTOR_NOMBRE}} con TLS obligatorio |
| **Tablas del negocio** | `{{TABLA_PADRE}}` → `{{TABLA_HIJO}}` |
| **Tablas de control** | `usuarios_app`, `auditoria_app` (solo inserción), `tokens_gestor`, `tokens_api`, `limites` |

```
publico/      Webroot (/var/www/html): index.php, api.php, api-v1.php, app.js, estilo.css
privado/      Lógica fuera del webroot (/var/www/plansec): núcleo, reglas del rubro, API y evidencia
instalador/   Scripts por servidor, esquema.sql y MANIFIESTO.sha256
```

## Roles

| Rol | Puede |
|---|---|
| Administrador | Todo, más usuarios y tokens |
| Operador | Registrar y operar |
| Auditor | Consultar, ver reportes y auditoría |

La cuenta se bloquea 15 minutos tras 5 intentos fallidos y la sesión vence a los 15 minutos sin uso.

## API `/api/v1`

Responde JSON y solo por HTTPS. Hay dos credenciales, con alcances distintos:

| Credencial | Cómo se obtiene | Alcance | Vence |
|---|---|---|---|
| `tk_…` sesión personal | `POST /sesion` con usuario y clave | El del rol de esa persona | 15 min sin uso, máximo 8 h |
| `tg_…` token de servicio | Un administrador, en *Usuarios → Acceso del gestor* | Solo `GET` de `sesion`, `evidencia`, `kpis` y `canal` | 30, 90, 180 o 365 días |

| Ruta | Métodos |
|---|---|
| `/salud` | `GET`, sin credencial |
| `/sesion` | `POST` (ingresar), `GET`, `DELETE` (salir) |
| `/{{TABLA_PADRE}}[/id]` | `GET`, `POST`, `PUT`, `PATCH`, `DELETE` (borrado lógico) |
| `/{{TABLA_HIJO}}[/id]` | `GET`, `POST`, `PATCH`, `DELETE` (anula, si la regla del rubro lo permite) |
| `/esquema` `/kpis` `/canal` `/evidencia` `/auditoria` | `GET` |

- **Límites**: 120 peticiones por minuto por IP, 60 por sesión, 30 por token de servicio y 10 ingresos por IP. Al superarlos responde `429` con `Retry-After`.
- De los tokens se guarda solo el SHA-256.
- CORS admite solo los orígenes de `gestor_origen` en `/etc/plansec/app.ini`.

```bash
curl -sk https://<IP_ELASTICA>/api/v1/salud
curl -sk -H "Authorization: Bearer $TOKEN" https://<IP_ELASTICA>/api/v1/kpis
```

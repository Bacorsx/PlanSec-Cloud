# PlanSec-Cloud

[![pruebas](https://github.com/Bacorsx/PlanSec-Cloud/actions/workflows/pruebas.yml/badge.svg)](https://github.com/Bacorsx/PlanSec-Cloud/actions/workflows/pruebas.yml)

Kit para que una pyme publique una aplicación interna en AWS con seguridad razonable desde el primer día: red separada, servidores endurecidos, base de datos sin acceso desde Internet, credenciales bien guardadas y evidencia de cada control.

Con un comando genera la aplicación del negocio, sus instaladores para AWS, un gestor de controles y una guía con las IP, los nombres y los comandos ya completados. Está hecho con Python, PHP, Bash y JavaScript.

![Panel de la app de una ferretería ficticia: inventario, ventas y conexión cifrada con la base](docs/app.png)

## Pruébalo en tu equipo

Necesitas Docker. No hace falta una cuenta de AWS.

```bash
git clone https://github.com/Bacorsx/PlanSec-Cloud.git
cd PlanSec-Cloud
docker compose up -d --build
docker compose logs app      # usuarios y contraseñas, creados al azar en el primer arranque
```

- **App:** https://localhost:8443. El certificado es de prueba, así que el navegador mostrará un aviso.
- **Gestor:** http://localhost:8080
- **Para borrar todo:** `docker compose down -v`

La demo usa la «Ferretería El Faro SpA», una empresa ficticia, con tres usuarios: administrador, operador y auditor. Reproduce la app, la base con TLS y el gestor. No reproduce la red de AWS, el endurecimiento de Ubuntu ni LUKS.

## Qué hay y dónde verlo

| Tema | Qué hace | Código |
|---|---|---|
| **Red en AWS** | VPC con subred pública y privada. La base no tiene IP pública y solo acepta conexiones del servidor web | [01-crear-infra.sh](plantillas/instalador/aws/01-crear-infra.sh) |
| **EC2** | Discos EBS cifrados e IMDSv2 obligatorio | [01-crear-infra.sh](plantillas/instalador/aws/01-crear-infra.sh) |
| **Registro de la cuenta** | CloudTrail en todas las regiones, con bucket privado y validación de archivos | [04-cloudtrail.sh](plantillas/instalador/aws/04-cloudtrail.sh) |
| **Hardening de Linux** | SSH sin root ni contraseña, MFA para administración, sudo por rol, auditd y firewall | [01-hardening.sh](plantillas/instalador/comun/01-hardening.sh) |
| **Base de datos** | TLS verificado, usuario sin `DELETE` y respaldo diario en un volumen LUKS con restauración probada | [bd/](plantillas/instalador/bd) |
| **Credenciales** | Fuera del código y del webroot. Los tokens se guardan como hash y vencen. Un hook revisa secretos antes de cada push | [nucleo.php](plantillas/app-caso/privado/nucleo.php) · [verificar-secretos.sh](plantillas/instalador/verificar-secretos.sh) |
| **Desarrollo seguro** | Roles revisados en el servidor, CSRF, CSP, bloqueo por intentos, límite de peticiones y auditoría que la app no puede borrar | [index.php](plantillas/app-caso/publico/index.php) · [nucleo.php](plantillas/app-caso/privado/nucleo.php) |
| **API REST** | `/api/v1` con sesión personal para operar y token de servicio de solo lectura | [api_rest.php](plantillas/app-caso/privado/api_rest.php) |
| **Pruebas** | Se ejecutan en cada push con una base, TLS y PAM reales | [pruebas.yml](.github/workflows/pruebas.yml) · [pruebas/](pruebas) |

## Cómo se conecta

```mermaid
flowchart LR
  U[Personas de la empresa] -->|HTTPS| W
  G[Gestor<br/>sitio estático] -.->|HTTPS, token de solo lectura| W
  A[Administración] -->|SSH con llave y MFA| W
  subgraph VPC[VPC en AWS]
    subgraph PUB[Subred pública]
      W[web<br/>Apache + PHP]
    end
    subgraph PRI[Subred privada, sin salida a Internet]
      B[(bd<br/>PostgreSQL o MariaDB<br/>respaldo en LUKS)]
    end
    W -->|TLS verificado| B
  end
```

La app y el gestor están separados a propósito. El gestor solo puede leer evidencia técnica e indicadores generales: no comparte sesión, base de datos ni permisos con la app. Si alguien obtiene su token, no ve los registros uno a uno ni puede cambiar nada.

![Gestor con los indicadores del despliegue](docs/gestor.png)

## Genera un despliegue para tu empresa

Necesitas Python 3.9 o superior, sin dependencias.

```bash
python generar.py --listar-temas
python generar.py --codigo 07 --empresa "Ferretería El Faro SpA" --github tu-usuario --tema ferreteria
```

El resultado queda en `salida/plansec-07/`. Su `PASO-A-PASO.md` indica qué hacer en la consola de AWS, en tu equipo y en cada servidor. `python generar.py --help` muestra las demás opciones.

Hay 15 rubros sobre cinco formas de trabajo:

| Forma de trabajo | Reglas que aplica | Rubros |
|---|---|---|
| Inventario | No permite stock negativo y avisa el stock crítico | Ferretería, bodega, heladería, banco de alimentos |
| Reservas | No permite dos reservas en el mismo horario | Veterinaria, canchas, clínica dental, hostal |
| Préstamos | Solo presta lo disponible y marca atrasos | Biblioteca, laboratorio |
| Órdenes | Avanza por estados sin retroceder | Taller mecánico, mesa de ayuda, data center, armado de PC |
| Membresías | Calcula la vigencia y avisa vencimientos | Gimnasio |

## API

```bash
# Ingresa con un usuario de la app y consulta los indicadores
curl -sk -X POST https://localhost:8443/api/v1/sesion \
  -H "Content-Type: application/json" -d '{"usuario":"admin07","clave":"..."}'
curl -sk https://localhost:8443/api/v1/kpis -H "Authorization: Bearer tk_..."
```

| Credencial | Para qué | Alcance | Duración |
|---|---|---|---|
| Sesión personal `tk_` | Operar | Lo que permita el rol de la persona | Corta |
| Token de servicio `tg_` | Conectar el gestor | Solo leer evidencia técnica e indicadores generales | De 30 a 365 días, y se puede revocar |

Los límites son 120 peticiones por minuto por IP, 60 por sesión, 30 por token de servicio y 10 intentos de ingreso.

## Decisiones

**¿Por qué la base está en EC2 y no en RDS?** Con EC2 se controla el sistema operativo: LUKS, auditd, sudo y el respaldo. A cambio, la empresa se hace cargo de parches y recuperación, con una sola instancia en una sola zona. RDS ofrece respaldo automático, recuperación a un punto en el tiempo y Multi-AZ, a mayor costo fijo. Conviene RDS si nadie va a mantener el servidor o si unas horas de caída no son aceptables. Este repositorio no usa RDS.

**¿Por qué un certificado autofirmado?** Porque el kit no supone que la empresa tenga un dominio. Con dominio, lo correcto es usar un certificado de una CA pública.

**¿Por qué hay tan pocas dependencias?** El generador y la app no usan paquetes externos, y el gestor incluye jsPDF en el repositorio. Así hay menos que actualizar y no se carga código desde otros sitios.

## Qué está probado y qué falta

| Parte | Estado |
|---|---|
| Generador, con 15 rubros y dos motores | Prueba automática |
| App, API, roles, tokens, límites y TLS con la base | Prueba automática en siete combinaciones |
| MFA de SSH | Prueba automática con PAM y TOTP reales |
| Scripts de AWS | Prueba automática con una AWS CLI **simulada**. Esta versión aún no se ha ejecutado en una cuenta real |
| Copia de respaldos a S3 ([05-respaldo-s3.sh](plantillas/instalador/aws/05-respaldo-s3.sh)) | Opcional y **no desplegada** |
| Hardening completo, LUKS y restauración | Pruebas manuales en Ubuntu 24.04, hechas con una versión anterior |

Limitaciones conocidas:

- Hay un solo servidor web y una sola base, sin alta disponibilidad.
- El volumen LUKS se abre a mano después de cada reinicio.
- jsPDF está en la versión 2.5.1, que tiene avisos de seguridad publicados. Falta actualizarlo.
- El gestor relaciona cada medida con un control de NIST SP 800-53. Es una ayuda para ordenar el trabajo, no una certificación.

## Estructura

```
generar.py, temas.py, catalogo.py, diccionario.py   Generador, rubros, opciones y controles
plantillas/app-caso/      App del negocio y API
plantillas/instalador/    Scripts de AWS, web, base de datos y hardening
plantillas/sistema/       Gestor
demo/, docker-compose.yml Demo local
pruebas/                  Pruebas y cómo ejecutarlas
grafo/                    Mapa del código para Obsidian
```

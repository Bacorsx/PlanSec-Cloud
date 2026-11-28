# Guía de cumplimiento y despliegue manual en AWS — TI3062 · NN {{NN}}

Este documento contrasta la **pauta de la Evaluación 4** con `PASO-A-PASO.md` y detalla la Fase 2 como **procedimiento manual en la consola de AWS** (la vía por scripts, `app-aws/instalador/aws/01-crear-infra.sh`, queda como alternativa). Todo lo que pasa *dentro* de las instancias (BD, app, hardening, LUKS, respaldos) sigue igual con los scripts de `app-aws/instalador/comun`, `bd` y `web`.

> Regla de la pauta: **lo que no esté evidenciado se considera no realizado.** Cada paso de consola termina con su captura (📸) y una fila en la *Bitácora* del sistema con fecha real, responsable y referencia a tarea o control.

## 0. Material de apoyo y qué se toma de cada uno

| Fuente | Qué aporta | Qué **no** copiar |
|---|---|---|
| **pulentoski** · [`Cloud/AWS/VPC con subred pública y subred privada en AWS.md`](https://github.com/pulentoski/repositorio-configuraciones/blob/main/Cloud/AWS/VPC%20con%20subred%20p%C3%BAblica%20y%20subred%20privada%20en%20AWS.md) | Mismo procedimiento manual de la sección 2, con los nombres de la consola **en español**, el *Mapa de recursos* como verificación, errores comunes y la **opción A: AMI** en vez de NAT para instalar en la subred privada | Sus valores de ejemplo (`VPC-LAB`, `10.0.x`, `us-east-1a`): aquí van los de NN {{NN}} |
| **pulentoski** · `Sistemas_Operativos/linux/07-logs-auditoria.md`, `09-backups-recuperacion.md`, `Ciberseguridad/auditoria/Marcos normativos: NIST SP 800-53…` | Respaldo teórico para justificar auditd, respaldos y controles NIST en el sistema | — |
| **Guía y Evaluación N° 2** (taller VPC, AMI, ALB, Auto Scaling) | Crear **AMI** desde una instancia (2.11), **punto de enlace de VPC de S3** tipo *gateway* (sección 3), perfil de instancia **`LabInstanceProfile`** (acceso a AWS sin llaves), *Instance Connect* | El **asistente "VPC y más"** (crea NAT permanente, 4 subredes y nombres que no son NN), Amazon Linux, `t2.micro` sin llave, ALB/ASG con web en subred privada: la topología de la pauta es otra |
| **Diagrama EVA3-4** (S3 + RDS + Lambda + EventBridge) | El patrón **EventBridge a las 23:59 → Lambda → respaldo**, reutilizado como refuerzo (sección 3) | **RDS**: la pauta exige la BD en EC2 `bd-{{NN}}` |
| Proyectos anteriores con S3 (galerías, carruseles) | Experiencia con S3 desde una app | Llaves `AWS_ACCESS_KEY_ID`/`SESSION_TOKEN` en `.env` y buckets públicos: aquí serían una falla de IA-5/SC-28. Usar `LabInstanceProfile` y bucket privado |

---

## 1. Orden real de trabajo (qué va antes y qué después de AWS)

| # | Cuándo | Qué | Por qué en ese orden |
|---|---|---|---|
| 1 | **Día 1, antes de AWS** | Repo público `ti3062-{{NN}}` + push + Cloudflare Pages (`ti3062-{{NN}}.pages.dev`) | web-{{NN}} hace `git clone` del repo público; los commits deben repartirse en ≥3 días distintos desde ya |
| 2 | Día 1–2, antes de AWS | Análisis en el sistema: problemática, características, RF/RNF, comparativa AWS vs {{ALT}} con costos reales, controles NIST | Es diseño: no depende de la infraestructura (tareas T01–T03, hito H1) |
| 3 | Día 2 | **Consola AWS manual** (sección 2 de esta guía): VPC, subredes, IGW, rutas, SG, llave, 2 EC2, IP elástica, NAT temporal | Infra base |
| 4 | Día 2–3 | Dentro de bd-{{NN}}: paquetes (con NAT) → **eliminar NAT** → BD con TLS | bd-{{NN}} no tiene Internet; la NAT es transitoria y su eliminación es evidencia (P4) |
| 5 | Día 3 | Dentro de web-{{NN}}: app {{APP_CASO}} (`web/01-instalar-web.sh`) | Necesita la BD lista y el repo publicado |
| 6 | Día 3 | Hardening + MFA en ambas, luego `99-cerrar-ubuntu.sh` | Va **después** de instalar: si se endurece antes, se complica instalar |
| 7 | Día 3–4 | LUKS, cron de respaldo, restauración probada; **snapshots manuales** | Los snapshots se toman con todo ya configurado |
| 8 | Día 4 | Pruebas P1–P8 (+P9–P13), hallazgos, leer la evidencia de la app desde el gestor (en vivo) | Solo se puede probar lo que ya existe |
| 9 | Día 4 | CIA, riesgos, Gobierno TI, mejoras → Exportar JSON → commit → PDF | El PDF debe reflejar la evidencia real |

Cada fila termina con **commit** (*Exportar JSON* → reemplazar `data/proyecto-{{NN}}.json` → `git commit`). Así se llega a ≥15 commits en ≥3 días sin forzar nada.

---

## 2. Infraestructura manual en la consola de AWS

**Antes de empezar:** AWS Academy → *Start Lab* → consola, región **N. Virginia (us-east-1)**. Averigua tu IP pública **desde tu PC** en https://checkip.amazonaws.com (la llamaremos `TU_IP`).

### 2.1 VPC
VPC → *Your VPCs* → **Create VPC** → *VPC only* (no uses "VPC and more": crea NAT, endpoints y nombres que no son los de la pauta).
- Name tag: `VPC-{{NN}}` · IPv4 CIDR: `10.{{NNIP}}.0.0/16` · sin IPv6 · Tenancy: Default.
- Tras crearla: *Actions* → *Edit VPC settings* → activar **DNS hostnames** (y DNS resolution).

📸 Lista de VPC mostrando `VPC-{{NN}} 10.{{NNIP}}.0.0/16` (no la *default*).

### 2.2 Subredes (ambas en `{{ZONA}}`)
VPC → *Subnets* → **Create subnet** → VPC `VPC-{{NN}}`:

| Name | AZ | CIDR |
|---|---|---|
| `subred-publica-{{NN}}` | {{ZONA}} | `10.{{NNIP}}.1.0/24` |
| `subred-privada-{{NN}}` | {{ZONA}} | `10.{{NNIP}}.2.0/24` |

- `subred-publica-{{NN}}` → *Actions* → *Edit subnet settings* → ✅ **Enable auto-assign public IPv4**.
- `subred-privada-{{NN}}` → *Edit subnet settings* → ⬜ auto-assign **desactivado** (exigido por la pauta).

📸 Tabla de subredes con CIDR, AZ y la columna *Auto-assign public IPv4*.

### 2.3 Internet Gateway
VPC → *Internet gateways* → **Create** → Name `IGW-{{NN}}` → *Actions* → **Attach to VPC** → `VPC-{{NN}}`.

### 2.4 Tablas de rutas (una propia por subred)
VPC → *Route tables* → **Create route table** (dos veces, VPC `VPC-{{NN}}`):
- `rt-publica-{{NN}}` → *Routes* → *Edit routes* → **Add route** `0.0.0.0/0` → Target *Internet Gateway* `IGW-{{NN}}`. → *Subnet associations* → asociar `subred-publica-{{NN}}`.
- `rt-privada-{{NN}}` → **sin** rutas extra (solo `10.{{NNIP}}.0.0/16 local`) → *Subnet associations* → asociar `subred-privada-{{NN}}`.

> No asocies la privada a la tabla *main* de la VPC: la pauta pide **tabla de rutas propia**.

📸 Las dos tablas con sus rutas y asociaciones. Abre también *Resource map* de `VPC-{{NN}}`: es la mejor captura de topología para la sección 5 del PDF.

### 2.5 Security Groups (exactamente la tabla de la pauta)
EC2 → *Security Groups* → **Create security group**, VPC `VPC-{{NN}}`. **Crea primero `sg-web-{{NN}}`**, porque `sg-bd-{{NN}}` lo referencia.

**`sg-web-{{NN}}`** — descripción "Web {{NN}}: 80/443 publico, SSH solo admin"

| Tipo | Puerto | Origen |
|---|---|---|
| HTTP | 80 | `0.0.0.0/0` |
| HTTPS | 443 | `0.0.0.0/0` |
| SSH | 22 | **My IP** → `TU_IP/32` |

**`sg-bd-{{NN}}`** — descripción "BD {{NN}}: motor y SSH solo desde sg-web"

| Tipo | Puerto | Origen |
|---|---|---|
| TCP personalizado ({{MOTOR_NOMBRE}}) | {{DBPORT}} | *Custom* → elegir **`sg-web-{{NN}}`** (el grupo, no `10.{{NNIP}}.1.0/24`) |
| SSH | 22 | *Custom* → **`sg-web-{{NN}}`** (bastión) |

Salida (*outbound*) por defecto en ambos. 📸 Pestaña *Inbound rules* de cada SG: debe verse `sg-…` como origen en bd.

### 2.6 Par de llaves inicial
EC2 → *Key pairs* → **Create key pair** → Name `llave-ti3062-{{NN}}` · Type **ED25519** · formato `.pem`. Se descarga una sola vez: muévela a `~/.ssh/` de tu PC. **Nunca al repo** (el `.gitignore` y el hook ya la bloquean).

### 2.7 Instancia `web-{{NN}}`
EC2 → **Launch instance**:
- Name: `web-{{NN}}`
- AMI: **Ubuntu Server 24.04 LTS** (búscala por nombre; **no** 26.04: usa `sudo-rs` y rompe las reglas de sudo de los scripts).
- Type: `t3.micro` · Key pair: `llave-ti3062-{{NN}}`
- *Network settings* → **Edit**: VPC `VPC-{{NN}}` · Subnet `subred-publica-{{NN}}` · Auto-assign public IP **Enable** · *Select existing security group* → `sg-web-{{NN}}`.
  - *Advanced network configuration* → **Primary IP: `10.{{NNIP}}.1.10`** (los scripts y el acceso de la BD usan esta IP).
- Storage: 8 GiB gp3 (por defecto).
- *Advanced details* → **User data** (deja el hostname correcto desde el primer arranque, para que **todas** las capturas lo muestren):
  ```bash
  #!/bin/bash
  hostnamectl set-hostname web-{{NN}}
  echo "127.0.1.1 web-{{NN}}" >> /etc/hosts
  ```

### 2.8 Instancia `bd-{{NN}}`
Igual que web, con estos cambios:
- Name `bd-{{NN}}` · Subnet `subred-privada-{{NN}}` · Auto-assign public IP **Disable** · SG `sg-bd-{{NN}}` · **Primary IP `10.{{NNIP}}.2.10`**.
- *Configure storage* → **Add new volume**: 2 GiB gp3, device `/dev/sdf`, *Delete on termination* sí. Es el disco que `bd/02-luks-respaldos.sh` cifra con LUKS para `/respaldos`.
- User data con `bd-{{NN}}` en vez de `web-{{NN}}`.

📸 Lista de instancias: `web-{{NN}}` con IP pública y `bd-{{NN}}` **sin** IP pública, ambas en `{{ZONA}}`.

### 2.9 IP elástica para web-{{NN}}
EC2 → *Elastic IPs* → **Allocate** → Name `eip-web-{{NN}}` → *Actions* → **Associate** → instancia `web-{{NN}}`.
AWS Academy apaga las instancias al cerrar la sesión; sin IP elástica la IP pública cambiaría y se rompería SSH, el SG y la URL de la app justo en la defensa.

### 2.10 NAT temporal (solo para instalar paquetes en bd-{{NN}})
1. VPC → *NAT gateways* → **Create** → Name `nat-temporal-{{NN}}` · Subnet **`subred-publica-{{NN}}`** · Connectivity *Public* · **Allocate Elastic IP**. Espera *Available* (1–3 min).
2. `rt-privada-{{NN}}` → *Edit routes* → add `0.0.0.0/0` → *NAT Gateway* `nat-temporal-{{NN}}`.
3. En bd-{{NN}}: `sudo bash comun/00-paquetes.sh bd` (Fase 4 de `PASO-A-PASO.md`).
4. **Retirar la salida** (estado final evaluado):
   - `rt-privada-{{NN}}` → *Edit routes* → **Remove** la ruta `0.0.0.0/0`.
   - *NAT gateways* → `nat-temporal-{{NN}}` → **Delete**.
   - *Elastic IPs* → la IP que usó la NAT → **Release** (no liberes `eip-web-{{NN}}`).

📸 `rt-privada-{{NN}}` solo con `local` + en bd-{{NN}} `ping -c3 8.8.8.8` y `curl -m5 https://example.com` fallando (P4). Registra en la bitácora la creación **y** la eliminación de la NAT: la pauta permite la salida temporal, pero exige demostrar que ya no está.

> **Alternativa sin NAT (opción A de pulentoski):** lanza una Ubuntu temporal en la subred pública, instala ahí los paquetes de BD (`comun/00-paquetes.sh bd`), crea una **AMI** (*Acciones → Imagen y plantillas → Crear imagen*) y lanza `bd-{{NN}}` desde esa AMI en la subred privada (IP `10.{{NNIP}}.2.10`, disco de 2 GiB, user data). Termina la temporal. No cuesta horas de NAT, pero si luego falta un paquete en bd-{{NN}} hay que repetirlo; con la NAT basta volver a crearla unos minutos. **Recomendado: NAT**, porque deja una evidencia más clara de "salida temporal retirada".
>
> Si harás el refuerzo de la sección 3 (respaldo a S3), instala también **AWS CLI v2** en bd-{{NN}} mientras la NAT existe.

### 2.11 Snapshots (al final, con todo configurado)
EC2 → *Volumes* → selecciona cada volumen (8 GiB de web, 8 GiB y 2 GiB de bd) → *Actions* → **Create snapshot** → descripción `ti3062-{{NN}} <host> <fecha>` + tag `Name=snap-<host>-<fecha>`.
Opcional (refuerzo de disponibilidad): *Instances* → instancia → *Actions* → *Image and templates* → **Create image** (`ami-web-{{NN}}`, `ami-bd-{{NN}}`, *No reboot*): permite relanzarlas en minutos.

📸 Lista de snapshots en estado *completed* de ambas instancias.

### 2.12 Hallazgo HZ-01 (CloudTrail)
Abre **CloudTrail** en la consola → 📸 el `AccessDeniedException`. Es la evidencia del hallazgo precargado (sin auditoría centralizada → control compensatorio auditd).

> Los scripts `app-aws/instalador/aws/02-nat-temporal.sh` y `03-snapshots-y-evidencias.sh` leen `app-aws/instalador/aws/infra-{{NN}}.env`, que solo crea `01-crear-infra.sh`. Si haces todo a mano, usa los pasos 2.10 y 2.11 de esta guía en vez de esos scripts.

---

## 3. ¿RDS, S3, EventBridge?

La pauta **no los pide** y uno de ellos la contradice:

| Servicio | Veredicto | Motivo |
|---|---|---|
| **RDS** | ❌ **No usar** | La pauta exige la BD en una **EC2 `bd-{{NN}}` Ubuntu** en la subred privada, con LUKS, auditd, sudoers, SSH y MFA aplicados al SO. Con RDS no hay SO que endurecer, no hay `/respaldos` LUKS ni P8: se pierden puntos del bloque 3 y de P2/P4/P8, y queda una desviación de la topología exigida. |
| **S3** | ⚠ **Refuerzo opcional** (3.1) | Copia del respaldo fuera de la instancia (CP-6, CP-9). bd-{{NN}} llega a S3 por un *punto de enlace de gateway* (lo enseña la Evaluación 2), **sin** ruta `0.0.0.0/0` |
| **EventBridge + Lambda** | ⚠ **Refuerzo opcional** (3.2) | El patrón 23:59 de la EVA3-4, pero para **snapshots diarios** de web-{{NN}} y bd-{{NN}}. El respaldo exigido sigue siendo el **cron** dentro de bd-{{NN}} hacia `/respaldos` |
| ALB / Auto Scaling (EVA2) | ❌ No | La pauta pide una web en la subred pública; queda como **mejora** documentada para el riesgo "punto único de falla / una sola AZ" |

**Regla:** los refuerzos se hacen **solo después** de tener P1–P8 aprobadas y el PDF al día. Suben los indicadores *Disponibilidad* (4.1.4.G.15: "reduce puntos de falla", 5 pts) y *Mejoras* (4.1.6.G.24: "con evidencia de impacto", 5 pts), pero ninguno reemplaza lo exigido. Si AWS Academy bloquea algo (permiso denegado), captura el error y regístralo como **hallazgo tipo riesgo** + mejora: también suma.

### 3.1 Refuerzo: copia del respaldo en S3 sin salida a Internet
1. **S3 → Crear bucket** `ti3062-{{NN}}-respaldos-<algo-único>` (us-east-1): ✅ *Bloquear todo el acceso público* · *Control de versiones* habilitado · cifrado predeterminado **SSE-S3**. No reutilices buckets públicos de proyectos anteriores.
2. **VPC → Puntos de enlace → Crear**: nombre `vpce-s3-{{NN}}` · *Servicios de AWS* · `com.amazonaws.us-east-1.s3` tipo **Gateway** · VPC `VPC-{{NN}}` · tabla **`rt-privada-{{NN}}`**.
   - Política del endpoint: limita a tu bucket (`"Resource": ["arn:aws:s3:::ti3062-{{NN}}-respaldos-…", "arn:aws:s3:::ti3062-{{NN}}-respaldos-…/*"]`).
3. **EC2 → bd-{{NN}} → Acciones → Seguridad → Modificar rol de IAM** → `LabInstanceProfile`. Así bd-{{NN}} usa credenciales temporales del rol: **ninguna llave** en archivos.
4. En bd-{{NN}} (como `{{U_ADMIN}}`), 15 minutos después del respaldo diario (`{{CRON}}`), copia el último archivo y su `.sha256` con `sudo crontab -e` (cambia `MM HH` por esa hora + 15 min):
   ```bash
   MM HH * * * f=$(ls -t /respaldos/ti3062_{{NN}}_*.sql.gz | head -1) && aws s3 cp "$f" s3://ti3062-{{NN}}-respaldos-…/bd-{{NN}}/ --region us-east-1 && aws s3 cp "$f.sha256" s3://ti3062-{{NN}}-respaldos-…/bd-{{NN}}/ --region us-east-1 && logger -t respaldo-s3 "OK $f"
   ```
   Prueba una vez a mano y verifica con `aws s3 ls s3://ti3062-{{NN}}-respaldos-…/bd-{{NN}}/`.
5. 📸 Evidencia: `rt-privada-{{NN}}` muestra `pl-xxxx (com.amazonaws.us-east-1.s3) → vpce-…` **y ninguna** `0.0.0.0/0`; en bd-{{NN}} el `aws s3 ls` funciona mientras `curl -m5 https://example.com` sigue fallando (P4 intacta); objetos con versión en el bucket.

> En la defensa explica: la ruta del endpoint apunta a la **lista de prefijos de S3** dentro de la red de AWS, no a Internet. Por eso P4 sigue fallando. Registra en la bitácora: control SC-7 (límite), CP-9 (respaldo), SC-28 (cifrado en S3).

### 3.2 Refuerzo: snapshots diarios con EventBridge + Lambda (patrón EVA3-4)
Código listo en [`app-aws/instalador/aws/lambda-snapshots.py`](app-aws/instalador/aws/lambda-snapshots.py): toma snapshots de todos los discos de `web-{{NN}}` y `bd-{{NN}}` y borra solo los suyos con más de {{RETENCION}} días (los manuales de la evidencia no se tocan).
1. **Lambda → Crear función** `snapshots-ti3062-{{NN}}` · Python 3.12 · *Usar un rol existente* → **`LabRole`** · pegar el código · *Implementar*.
2. *Configuración → Variables de entorno*: `NN={{NN}}`, `RETENCION_DIAS={{RETENCION}}` · *Configuración general → Tiempo de espera*: 1 min.
3. **Probar** con un evento vacío `{}` → 📸 la respuesta con los `snap-…` creados y el registro en CloudWatch Logs.
4. **EventBridge → Scheduler → Crear programación** `snapshots-diarios-{{NN}}` · *Recurrente* · cron `59 23 * * ? *` · zona **America/Santiago** · destino *AWS Lambda Invoke* → `snapshots-ti3062-{{NN}}` · rol de ejecución `LabRole`.
5. 📸 La programación activa y, al día siguiente, los snapshots `auto-web-{{NN}}-…` / `auto-bd-{{NN}}-…`.

Controles: CP-9 (respaldo del sistema), CP-10 (recuperación con AMI/snapshots), AU-12 (cada ejecución queda en CloudWatch Logs).

---

## 4. Matriz pauta ↔ lo que tenemos

✅ cubierto por el sistema/scripts · ✍ cubierto pero **hay que completarlo con datos reales** · ⚠ ojo

### Punto 1 · Sistema web
| Requisito de la pauta | Estado | Dónde / qué falta |
|---|---|---|
| Panel con indicadores calculados | ✅ | Panel de resumen |
| ≥3 hitos, ≥10 tareas con responsable, fechas, dependencia, estado y rol | ✅ | Hitos y tareas precargados. ✍ Ajustar fechas a las reales y cambiar estados al avanzar |
| Contexto, actores, procesos, necesidades, 3–5 características, ≥4 RF y ≥4 RNF | ✅ | Características y requerimientos precargados. ✍ Reescribir con tus palabras (están como *borrador*) |
| Dependencias y limitaciones (rúbrica 4.1.1.G.4) | ✅ | Precargadas como borrador |
| 2 proveedores con costo y fuente de calculadora oficial | ✍ | Los costos precargados son estimados. **Rehacer en calculator.aws y en la calculadora oficial de {{ALT}} y pegar el enlace compartido** |
| ≥3 controles NIST con riesgo, punto, capa, requerimiento | ✅ | Controles precargados (revisa riesgo, punto e impacto) |
| Bitácora por fecha con responsable y evidencia | ✍ | Filas precargadas **sin fecha ni imagen**: completar con cada paso real |
| Validación y cierre (pruebas, hallazgos, CIA, riesgos, Gob. TI, mejoras) | ✍ | P1–P13 *Pendiente* y sin captura; hallazgos, CIA, riesgos, Gob. TI y mejoras como borrador |
| Botón PDF desde los datos | ✅ | Probar: cambiar un dato → regenerar → ver el cambio |
| Persistencia en el navegador + export/import JSON | ✅ | IndexedDB (aguanta las capturas); el chip muestra el tamaño guardado |
| Repo público, `data/proyecto-{{NN}}.json`, README, ≥15 commits en ≥3 días | ⚠ | **Aún no existe el repo**: crear hoy |
| Cloudflare Pages `ti3062-{{NN}}.pages.dev` | ⚠ | Pendiente |

### Punto 2 · App e infraestructura
| Requisito | Estado | Dónde |
|---|---|---|
| App distinta del sistema, coherente con la problemática, ≥2 tablas relacionadas, inserta y lista desde BD | ✅ | {{APP_CASO}}: `{{TABLA_PADRE}}` → `{{TABLA_HIJO}}` (+ `usuarios_app`, `auditoria_app`) |
| Usuario de BD exclusivo, solo `ti3062_{{NN}}`, sin ALL ni `%`, credenciales fuera del código | ✅ | `app_{{NN}}` solo desde `10.{{NNIP}}.1.10`, sin DELETE; credenciales en `/etc/ti3062/db.ini` |
| VPC propia, subredes, IGW, rutas, auto-assign IP off en privada | ✍ | Sección 2 de esta guía |
| Salida temporal y estado final sin salida, con tabla de rutas + prueba fallida | ✍ | 2.10 + P4 |
| SG exactos, BD con origen = SG web | ✍ | 2.5 |
| Firewall de host coherente | ✅ | {{FIREWALL}} en `01-hardening.sh` |
| AZ justificada | ✍ | *Análisis cloud → Selección* ({{ZONA}}) |
| Cron diario al volumen cifrado + restauración probada | ✅ | `bd/03` y `bd/04` |
| Snapshot de ambas instancias | ✍ | 2.11 |

### Punto 3 · Hardening (ambas instancias, hostname visible)
| Requisito | Estado |
|---|---|
| 3 grupos, máx. 3 usuarios con sufijo {{NN}}, directorios por área, sudoers sin ALL para no admin | ✅ `01-hardening.sh` + `99-cerrar-ubuntu.sh` (bloquea `ubuntu`). ⚠ En la defensa explica que `ubuntu` queda **bloqueada** (no interactiva) |
| SSH: PermitRootLogin no, PasswordAuthentication no, MaxAuthTries 3, ClientAlive*, MaxSessions, AllowGroups, ED25519 por usuario | ✅ |
| **TOTP obligatorio** para administración | ✅ `01-hardening.sh` lo activa con `nullok` (para poder enrolarse) y `99-cerrar-ubuntu.sh` quita `nullok`: desde ahí, sin TOTP no hay acceso. Ejecútalo y verifica P6 |
| LUKS en `/respaldos` | ✅ `bd/02-luks-respaldos.sh` (requiere el disco de 2 GiB del paso 2.8) |
| auditd: sudo, passwd, sudoers, sshd_config, accesos SSH | ✅ |
| Comando/archivo + captura + justificación por configuración | ✍ Bitácora |

### Punto 4 · Validación
| Requisito | Estado |
|---|---|
| P1–P4 obligatorias (+ P5–P8) | ✍ Comandos listos en el módulo *Validación* (P1–P13) |
| Cada prueba con ID, objetivo, comando, esperado, obtenido, captura, NIST | ✍ Falta *obtenido* + captura |
| Hallazgos clasificados y vinculados a RF/RNF + NIST | ✍ Solo HZ-01: agrega los reales (p. ej. si alguna prueba falla y la corriges, es un hallazgo de **desviación** con corrección) |
| CIA, ≥3 riesgos residuales, Gob. TI, ≥3 mejoras con NIST | ✍ Base cargada; revisar contra lo real |

### Punto 5 · PDF y causales de no aceptación
- Portada con estudiante, NN, fecha, URL sistema y URL repo: ✅ desde `meta`.
- Secciones 0–7: ✅. Cada evidencia con título, descripción y referencia: ✍ al subir capturas.
- **Nunca** en capturas: `.pem`, secreto/QR TOTP, códigos de emergencia, contraseña de `app_{{NN}}`. IP pública: puedes ocultar los últimos octetos.
- Todo nombre con **{{NN}}**; infraestructura **encendida** en la defensa (inicia el lab ≥30 min antes).

---

## 5. Checklist de capturas de consola (para la bitácora)

- [ ] `VPC-{{NN}}` y *Resource map*
- [ ] Subredes con *auto-assign* (pública sí / privada no)
- [ ] `IGW-{{NN}}` *Attached*
- [ ] `rt-publica-{{NN}}` (0.0.0.0/0 → IGW) y `rt-privada-{{NN}}` (solo local) con asociaciones
- [ ] *Inbound rules* de `sg-web-{{NN}}` y `sg-bd-{{NN}}`
- [ ] Instancias: web con IP elástica, bd sin IP pública, misma AZ
- [ ] NAT creada → NAT eliminada + ruta retirada
- [ ] Snapshots *completed* (web y bd, incluido el disco de 2 GiB)
- [ ] CloudTrail `AccessDeniedException` (HZ-01)
- [ ] *(Refuerzo)* Bucket privado + `vpce-s3-{{NN}}` en `rt-privada-{{NN}}` + `aws s3 ls` OK y `curl` fallando en bd-{{NN}}
- [ ] *(Refuerzo)* Lambda `snapshots-ti3062-{{NN}}` probada + programación EventBridge 23:59 + snapshots `auto-*`

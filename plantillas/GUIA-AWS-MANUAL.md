# Despliegue manual en la consola de AWS · {{EMPRESA}} · plansec-{{NN}}

Alternativa a `01-crear-infra.sh` para crear la red y las instancias a mano. Lo que ocurre *dentro* de los servidores sigue en [PASO-A-PASO.md](PASO-A-PASO.md). 📸 marca lo que conviene guardar en la bitácora del gestor.

## 1. Qué se crea

| Capa | Recurso |
|---|---|
| Red | `VPC-{{NN}}`, una subred pública y una privada, `IGW-{{NN}}` y una tabla de rutas por subred |
| Acceso | `sg-web-{{NN}}` (80, 443 y SSH desde tu IP) y `sg-bd-{{NN}}` ({{DBPORT}} y SSH solo desde `sg-web-{{NN}}`) |
| Cómputo | `web-{{NN}}` con IP elástica y `bd-{{NN}}` sin IP pública, con discos cifrados e IMDSv2 |
| Registro | Trail de CloudTrail |

---

## 2. Red e instancias

**Antes de empezar:** abre la consola en la región **N. Virginia (us-east-1)** y averigua tu IP pública **desde tu PC** en https://checkip.amazonaws.com (aquí, `TU_IP`).

### 2.1 VPC
VPC → *Your VPCs* → **Create VPC** → *VPC only* (no uses "VPC and more": crea una NAT permanente y nombres distintos a los de los scripts).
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
- `subred-privada-{{NN}}` → *Edit subnet settings* → ⬜ auto-assign **desactivado**.

📸 Tabla de subredes con CIDR, AZ y la columna *Auto-assign public IPv4*.

### 2.3 Internet Gateway
VPC → *Internet gateways* → **Create** → Name `IGW-{{NN}}` → *Actions* → **Attach to VPC** → `VPC-{{NN}}`.

### 2.4 Tablas de rutas (una propia por subred)
VPC → *Route tables* → **Create route table** (dos veces, VPC `VPC-{{NN}}`):
- `rt-publica-{{NN}}` → *Routes* → *Edit routes* → **Add route** `0.0.0.0/0` → Target *Internet Gateway* `IGW-{{NN}}`. → *Subnet associations* → asociar `subred-publica-{{NN}}`.
- `rt-privada-{{NN}}` → **sin** rutas extra (solo `10.{{NNIP}}.0.0/16 local`) → *Subnet associations* → asociar `subred-privada-{{NN}}`.

> No asocies la privada a la tabla *main* de la VPC: una ruta agregada a la principal la afectaría sin aviso.

📸 Las dos tablas con sus rutas y asociaciones. Abre también *Resource map* de `VPC-{{NN}}`: muestra toda la topología en una imagen.

### 2.5 Security Groups 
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
EC2 → *Key pairs* → **Create key pair** → Name `llave-plansec-{{NN}}` · Type **ED25519** · formato `.pem`. Se descarga una sola vez: muévela a `~/.ssh/` de tu PC. **Nunca al repo** (el `.gitignore` y el hook ya la bloquean).

### 2.7 Instancia `web-{{NN}}`
EC2 → **Launch instance**:
- Name: `web-{{NN}}`
- AMI: **Ubuntu Server 24.04 LTS** (búscala por nombre; **no** 26.04: usa `sudo-rs` y rompe las reglas de sudo de los scripts).
- Type: `t3.micro` · Key pair: `llave-plansec-{{NN}}`
- *Network settings* → **Edit**: VPC `VPC-{{NN}}` · Subnet `subred-publica-{{NN}}` · Auto-assign public IP **Enable** · *Select existing security group* → `sg-web-{{NN}}`.
  - *Advanced network configuration* → **Primary IP: `10.{{NNIP}}.1.10`** (los scripts y el acceso de la BD usan esta IP).
- Storage: 8 GiB gp3 · en *Advanced*, **Encrypted: Yes** (llave `aws/ebs`).
- *Advanced details* → **Metadata version: V2 only (token required)** y *Metadata response hop limit*: 1.
- *Advanced details* → **User data** (deja el hostname correcto desde el primer arranque, para que **todas** las capturas lo muestren):
  ```bash
  #!/bin/bash
  hostnamectl set-hostname web-{{NN}}
  echo "127.0.1.1 web-{{NN}}" >> /etc/hosts
  ```

### 2.8 Instancia `bd-{{NN}}`
Igual que web, con estos cambios:
- Name `bd-{{NN}}` · Subnet `subred-privada-{{NN}}` · Auto-assign public IP **Disable** · SG `sg-bd-{{NN}}` · **Primary IP `10.{{NNIP}}.2.10`**.
- *Configure storage* → **Add new volume**: 2 GiB gp3 **cifrado**, device `/dev/sdf`, *Delete on termination* sí. Es el disco que `bd/02-luks-respaldos.sh` cifra con LUKS para `/respaldos`.
- User data con `bd-{{NN}}` en vez de `web-{{NN}}`.

📸 Lista de instancias: `web-{{NN}}` con IP pública y `bd-{{NN}}` **sin** IP pública, ambas en `{{ZONA}}`.

### 2.9 IP elástica para web-{{NN}}
EC2 → *Elastic IPs* → **Allocate** → Name `eip-web-{{NN}}` → *Actions* → **Associate** → instancia `web-{{NN}}`.
La IP pública automática cambia cada vez que la instancia se detiene; la elástica mantiene estables SSH y la URL de la app. Se cobra mientras exista.

### 2.10 NAT temporal (solo para instalar paquetes en bd-{{NN}})
1. VPC → *NAT gateways* → **Create** → Name `nat-temporal-{{NN}}` · Subnet **`subred-publica-{{NN}}`** · Connectivity *Public* · **Allocate Elastic IP**. Espera *Available* (1–3 min).
2. `rt-privada-{{NN}}` → *Edit routes* → add `0.0.0.0/0` → *NAT Gateway* `nat-temporal-{{NN}}`.
3. En bd-{{NN}}: `sudo bash comun/00-paquetes.sh bd` (paso 4 de `PASO-A-PASO.md`).
4. **Retirar la salida** (estado final):
   - `rt-privada-{{NN}}` → *Edit routes* → **Remove** la ruta `0.0.0.0/0`.
   - *NAT gateways* → `nat-temporal-{{NN}}` → **Delete**.
   - *Elastic IPs* → la IP que usó la NAT → **Release** (no liberes `eip-web-{{NN}}`).

📸 `rt-privada-{{NN}}` solo con `local` + en bd-{{NN}} `ping -c3 8.8.8.8` y `curl -m5 https://example.com` fallando (P4). Registra en la bitácora la creación **y** la eliminación de la NAT.

> **Alternativa sin NAT:** lanza una Ubuntu temporal en la subred pública, instala ahí los paquetes de BD (`comun/00-paquetes.sh bd`), crea una **AMI** (*Acciones → Imagen y plantillas → Crear imagen*) y lanza `bd-{{NN}}` desde esa AMI en la subred privada (IP `10.{{NNIP}}.2.10`, disco de 2 GiB, user data). Termina la temporal. No cuesta horas de NAT, pero si luego falta un paquete en bd-{{NN}} hay que repetirlo; con la NAT basta volver a crearla unos minutos. **Recomendado: NAT**, porque deja una evidencia más clara de "salida temporal retirada".
>
> Si harás el refuerzo de la sección 3 (respaldo a S3), instala también **AWS CLI v2** en bd-{{NN}} mientras la NAT existe.

### 2.11 Snapshots (al final, con todo configurado)
EC2 → *Volumes* → selecciona cada volumen (8 GiB de web, 8 GiB y 2 GiB de bd) → *Actions* → **Create snapshot** → descripción `plansec-{{NN}} <host> <fecha>` + tag `Name=snap-<host>-<fecha>`.
Opcional (refuerzo de disponibilidad): *Instances* → instancia → *Actions* → *Image and templates* → **Create image** (`ami-web-{{NN}}`, `ami-bd-{{NN}}`, *No reboot*): permite relanzarlas en minutos.

📸 Lista de snapshots en estado *completed* de ambas instancias.

### 2.12 CloudTrail
Sin un *trail*, AWS conserva solo 90 días de eventos de administración. CloudTrail → *Trails* → **Create trail**: nombre `trail-plansec-{{NN}}`, bucket nuevo, *Multi-region* y **Log file validation** activados, eventos *Management*. O en CloudShell: `bash 04-cloudtrail.sh crear`.

📸 El trail con *Logging: On*. Si la cuenta no lo permite, registra el error en HZ-01: auditd y `auditoria_app` cubren los servidores, pero no los cambios hechos en la consola.

> Los scripts `app-aws/instalador/aws/02-nat-temporal.sh` y `03-snapshots-y-evidencias.sh` leen `app-aws/instalador/aws/infra-{{NN}}.env`, que solo crea `01-crear-infra.sh`. Si haces todo a mano, usa los pasos 2.10 y 2.11. `04-cloudtrail.sh` y `capturas-aws.sh` sí funcionan en ambos casos.

---

## 3. Refuerzos opcionales

Hazlos después de aprobar las pruebas P1 a P13.

### 3.1 Copia del respaldo en S3, sin salida a Internet

> Los scripts de esta sección se probaron con una AWS CLI simulada. Todavía no se han ejecutado en una cuenta real.

1. En bd-{{NN}}, instala AWS CLI v2 **mientras exista la NAT**: `sudo snap install aws-cli --classic`.
2. En CloudShell: `bash 05-respaldo-s3.sh crear`. Crea:
   - un bucket privado, cifrado, versionado y accesible solo por TLS;
   - un endpoint de S3 tipo *gateway* en `rt-privada-{{NN}}`, así el tráfico no pasa por Internet y P4 sigue fallando como debe;
   - un rol para bd-{{NN}} que solo puede subir archivos. No usa llaves, y desde bd-{{NN}} no se pueden leer ni borrar las copias.
3. En bd-{{NN}}: `sudo bash bd/06-copia-s3.sh s3://<BUCKET>`. Copia el último respaldo ahora y después de cada respaldo diario.
4. Comprueba con `bash 05-respaldo-s3.sh estado` y, en bd-{{NN}}, que `curl -m5 https://example.com` siga fallando.

Si la cuenta no permite crear roles (por ejemplo, una de laboratorio): `PERFIL_INSTANCIA=LabInstanceProfile bash 05-respaldo-s3.sh crear`. En ese caso los permisos son los de ese perfil.

### 3.2 Snapshots diarios con EventBridge y Lambda
Código listo en [`app-aws/instalador/aws/lambda-snapshots.py`](app-aws/instalador/aws/lambda-snapshots.py): toma snapshots de todos los discos de `web-{{NN}}` y `bd-{{NN}}` y borra solo los suyos con más de {{RETENCION}} días (los manuales no se tocan).
1. **Lambda → Crear función** `snapshots-plansec-{{NN}}` · Python 3.12 · *Usar un rol existente* → uno con permiso para describir instancias y para crear, etiquetar, listar y borrar snapshots · pegar el código · *Implementar*.
2. *Configuración → Variables de entorno*: `NN={{NN}}`, `RETENCION_DIAS={{RETENCION}}` · *Configuración general → Tiempo de espera*: 1 min.
3. **Probar** con un evento vacío `{}` → 📸 la respuesta con los `snap-…` creados y el registro en CloudWatch Logs.
4. **EventBridge → Scheduler → Crear programación** `snapshots-diarios-{{NN}}` · *Recurrente* · cron `59 23 * * ? *` · zona **America/Santiago** · destino *AWS Lambda Invoke* → `snapshots-plansec-{{NN}}` · un rol que pueda invocar esa función.
5. 📸 La programación activa y, al día siguiente, los snapshots `auto-web-{{NN}}-…` / `auto-bd-{{NN}}-…`.

### 3.3 ¿Y RDS?

Este kit usa {{MOTOR_NOMBRE}} en una EC2 para controlar el sistema operativo: LUKS, auditd, sudo y respaldo propio. A cambio, los parches, el respaldo y la recuperación quedan a cargo de la empresa, y hay una sola instancia en una sola zona. RDS resuelve eso con respaldo automático, recuperación a un punto en el tiempo y Multi-AZ, a mayor costo fijo y sin acceso al sistema operativo. Conviene evaluarlo si nadie va a mantener el servidor o si una caída de horas no es aceptable.

---

## 4. Capturas de consola para la bitácora

- [ ] `VPC-{{NN}}` y *Resource map*
- [ ] Subredes con *auto-assign* (pública sí / privada no)
- [ ] `IGW-{{NN}}` *Attached*
- [ ] `rt-publica-{{NN}}` (0.0.0.0/0 → IGW) y `rt-privada-{{NN}}` (solo local) con asociaciones
- [ ] *Inbound rules* de `sg-web-{{NN}}` y `sg-bd-{{NN}}`
- [ ] Instancias: web con IP elástica, bd sin IP pública, misma AZ
- [ ] NAT creada → NAT eliminada + ruta retirada
- [ ] Snapshots *completed* (web y bd, incluido el disco de 2 GiB)
- [ ] Discos cifrados e IMDSv2 obligatorio en ambas instancias
- [ ] CloudTrail con *Logging: On*
- [ ] *(Refuerzo)* Bucket privado + `vpce-s3-{{NN}}` en `rt-privada-{{NN}}` + `aws s3 ls` OK y `curl` fallando en bd-{{NN}}
- [ ] *(Refuerzo)* Lambda `snapshots-plansec-{{NN}}` probada + programación EventBridge 23:59 + snapshots `auto-*`

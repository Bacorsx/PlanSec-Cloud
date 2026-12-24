# Despliegue paso a paso · {{EMPRESA}} · plansec-{{NN}}

Generado el {{FECHA}}. Los nombres, IP y comandos ya corresponden a este despliegue.

| Elemento | Valor |
|---|---|
| Aplicación | **{{APP_CASO}}** — {{TEMA_TITULO}} (`{{TABLA_PADRE}}` → `{{TABLA_HIJO}}`) |
| Red | `VPC-{{NN}}` 10.{{NNIP}}.0.0/16 · zona `{{ZONA}}` |
| Servidores | web-{{NN}} 10.{{NNIP}}.1.10 (pública) · bd-{{NN}} 10.{{NNIP}}.2.10 (privada) |
| Base de datos | {{MOTOR_NOMBRE}}, puerto {{DBPORT}}, base `plansec_{{NN}}`, usuario `app_{{NN}}` |
| Firewall de host | {{FIREWALL}} |
| Grupos y usuarios | `{{G_ADMIN}}`: `{{U_ADMIN}}` (TOTP) · `{{G_DEV}}`: `{{U_DEV}}` · `{{G_AUDIT}}`: `{{U_AUDIT}}` |
| Respaldo | cron `{{CRON}}` · retención {{RETENCION}} días · `/respaldos` (LUKS2) |

```mermaid
flowchart LR
  ADM[Quien administra] -- SSH + TOTP --> W
  CLI[Clientes de la app] -- HTTPS --> W
  G[Gestor<br/>sitio estático] -. GET /api/v1/evidencia<br/>token de solo lectura .-> W
  subgraph VPC[VPC-{{NN}}]
    W[web-{{NN}}<br/>Apache + PHP] -- TLS {{DBPORT}} --> B[(bd-{{NN}}<br/>{{MOTOR_NOMBRE}} + LUKS)]
  end
```

**Orden que conviene respetar:** red → paquetes en bd con la NAT temporal → eliminar la NAT → base de datos → app → hardening y MFA → LUKS, respaldo y snapshots → pruebas. Si endureces antes de instalar, la instalación se complica.

**Costos:** las instancias, la IP elástica, los discos, los snapshots y la NAT se cobran mientras existan. La NAT es lo más caro: elimínala apenas termines de instalar.

## 1 · Repositorio (tu PC)

```bash
git init -b main
git config core.hooksPath .githooks            # revisa secretos antes de cada push
bash app-aws/instalador/verificar-secretos.sh
git add . && git commit -m "Proyecto inicial"
git remote add origin https://github.com/{{GITHUB}}/plansec-{{NN}}.git
git push -u origin main
```
El instalador clona el repositorio desde web-{{NN}}. Si es privado, usa una llave de despliegue de solo lectura o copia `app-aws/` con `scp`.

**Gestor** (opcional): en Cloudflare Pages conecta el repositorio como proyecto `plansec-{{NN}}`, sin comando de build y con directorio de salida `/`. Los datos de `data/` quedan públicos en esa URL: protégela con Cloudflare Access si contienen información interna.

## 2 · Red e instancias (CloudShell, us-east-1)

```bash
git clone https://github.com/{{GITHUB}}/plansec-{{NN}}.git && cd plansec-{{NN}}
bash app-aws/instalador/revisar-instalador.sh
cd app-aws/instalador/aws
bash 01-crear-infra.sh <TU_IP_PUBLICA>          # la de tu PC: https://checkip.amazonaws.com
bash 02-nat-temporal.sh crear
bash 04-cloudtrail.sh crear                     # registro de la cuenta con bucket privado
```
Crea la VPC, las subredes, los Security Groups y dos instancias Ubuntu 24.04 con discos EBS cifrados e IMDSv2 obligatorio. Para hacerlo a mano en la consola: [GUIA-AWS-MANUAL.md](GUIA-AWS-MANUAL.md).

Descarga `llave-plansec-{{NN}}.pem` a `~/.ssh/` de tu PC (CloudShell → *Actions* → *Download file*) y bórrala de CloudShell. Nunca va al repositorio.

## 3 · Acceso SSH (tu PC)

```bash
ssh-keygen -t ed25519 -f ~/.ssh/{{U_ADMIN}} -C "{{U_ADMIN}}"
ssh-keygen -t ed25519 -f ~/.ssh/{{U_DEV}}   -C "{{U_DEV}}"
ssh-keygen -t ed25519 -f ~/.ssh/{{U_AUDIT}} -C "{{U_AUDIT}}"
```
Copia **solo** los `.pub` a `app-aws/instalador/llaves/`, haz commit y push. Luego agrega a `~/.ssh/config`:
```
Host web-{{NN}}
    HostName <IP_ELASTICA_WEB>
    User ubuntu
    IdentityFile ~/.ssh/llave-plansec-{{NN}}.pem
Host bd-{{NN}}
    HostName 10.{{NNIP}}.2.10
    User ubuntu
    IdentityFile ~/.ssh/llave-plansec-{{NN}}.pem
    ProxyJump web-{{NN}}
```

## 4 · Base de datos (bd-{{NN}})

bd-{{NN}} no necesita la app: se le copia solo el instalador.
```bash
# En tu PC, desde la carpeta que contiene plansec-{{NN}}
ssh bd-{{NN}} mkdir -p plansec-{{NN}}/app-aws
scp -r plansec-{{NN}}/app-aws/instalador bd-{{NN}}:~/plansec-{{NN}}/app-aws/
ssh bd-{{NN}}

# En bd-{{NN}}
cd ~/plansec-{{NN}}/app-aws/instalador
bash revisar-instalador.sh
sudo bash comun/00-paquetes.sh bd               # mientras existe la NAT
```
En CloudShell, retira la salida a Internet: `bash 02-nat-temporal.sh eliminar`. De vuelta en bd-{{NN}}:
```bash
sudo bash bd/01-configurar-bd.sh                # CA propia, TLS obligatorio y app_{{NN}} sin DELETE
sudo cat /root/.plansec-clave-app               # contraseña de la app: secreta
sudo cat /root/.plansec-ca-bd.b64               # certificado de la CA: público
```

## 5 · Aplicación (web-{{NN}})

```bash
git clone https://github.com/{{GITHUB}}/plansec-{{NN}}.git && cd plansec-{{NN}}/app-aws/instalador
bash revisar-instalador.sh
sudo bash comun/00-paquetes.sh web
sudo bash web/01-instalar-web.sh                # pide la CA, la clave de app_{{NN}} y el primer administrador
```
Debe mostrar `Conexión OK … TLSv1.3 … certificado verificado: sí` y `API salud: 200`.

1. Abre `https://<IP_ELASTICA_WEB>/` e ingresa. El certificado es autofirmado: con un dominio propio, reemplázalo por uno de una CA pública.
2. En **Usuarios**, crea un operador y un auditor.
3. En **Usuarios → Acceso del gestor**, crea un token y conéctalo en el gestor (*Validación y cierre*).

Si el gestor está en otro origen: `GESTOR_ORIGEN="https://mi-gestor.ejemplo" sudo -E bash web/01-instalar-web.sh`.

## 6 · Hardening y MFA (ambos servidores)

> Mantén **dos** sesiones SSH abiertas: si algo falla, corriges desde la otra.

```bash
sudo bash comun/01-hardening.sh web <TU_IP_PUBLICA>   # en web-{{NN}}
sudo bash comun/01-hardening.sh bd                    # en bd-{{NN}}
```
Aplica usuarios y grupos, sudo por rol, SSH solo con llave, TOTP, auditd y {{FIREWALL}}. Después, enrola el TOTP en cada servidor:
```bash
ssh -i ~/.ssh/{{U_ADMIN}} {{U_ADMIN}}@<IP_ELASTICA_WEB>
google-authenticator -t -d -f -r 3 -R 30 -w 3         # no captures el QR, el secreto ni los códigos
```
Cierra, vuelve a entrar y comprueba que pide `Verification code`. Recién entonces bloquea la cuenta inicial y deja el TOTP sin excepciones:
```bash
sudo cp -r /home/ubuntu/plansec-{{NN}} /srv/areas/administracion/                               # como ubuntu
sudo bash /srv/areas/administracion/plansec-{{NN}}/app-aws/instalador/comun/99-cerrar-ubuntu.sh   # como {{U_ADMIN}}
```
Desde aquí, usa `{{U_ADMIN}}` y su llave en `~/.ssh/config`.

<details><summary>Si pierdes el acceso (TOTP perdido o SSH mal configurado)</summary>

Detén la instancia y desconecta su disco raíz. Lanza una Ubuntu temporal **en la misma zona** y, ya encendida, adjúntale el disco. En ella: `sudo mount /dev/nvme1n1p1 /mnt` (confirma el nombre con `lsblk`), `sudo mv /mnt/etc/ssh/sshd_config.d/10-plansec.conf{,.bak}`, `sudo cp /mnt/etc/pam.d/sshd.bak-plansec /mnt/etc/pam.d/sshd` y `sudo umount /mnt`. Vuelve a conectar el disco como `/dev/sda1`, enciende, entra con llave y ejecuta otra vez `01-hardening.sh`. Termina la instancia temporal y registra el incidente.
</details>

## 7 · Cifrado, respaldo y snapshots

```bash
# En bd-{{NN}}
sudo bash bd/02-luks-respaldos.sh               # LUKS2 en el disco de 2 GiB → /respaldos
sudo bash bd/03-respaldo-cron.sh                # respaldo diario y primera copia
sudo bash bd/04-probar-restauracion.sh          # un respaldo sirve solo si se puede restaurar
```
En CloudShell: `bash 03-snapshots-y-evidencias.sh`. Opcional: copia fuera del servidor en S3, sección 3.1 de [GUIA-AWS-MANUAL.md](GUIA-AWS-MANUAL.md).

## 8 · Pruebas

El módulo *Validación* del gestor trae los comandos completos.

| ID | Dónde | Qué comprueba |
|---|---|---|
| P1 | App | registra y lista |
| P2 | Fuera de la VPC | bd-{{NN}} no es alcanzable |
| P3 | web-{{NN}} y bd-{{NN}} | la base acepta solo a web-{{NN}} |
| P4 | bd-{{NN}} | no hay salida a Internet |
| P5 | Tu PC | root y contraseña rechazados por SSH |
| P6 | Tu PC | TOTP incorrecto rechazado |
| P7 | web o bd | sudo por rol; el auditor ve el intento |
| P8 | bd-{{NN}} | con el volumen LUKS cerrado, los datos son ilegibles |
| P9 | web-{{NN}} y bd-{{NN}} | el tráfico va cifrado y se rechaza la conexión sin TLS |
| P10 | App | bloqueo tras 5 intentos |
| P11 | App | el auditor no puede registrar |
| P12 | App | `<script>` e inyección SQL quedan como texto |
| P13 | web-{{NN}} | la app no puede borrar la auditoría |

Para la evidencia, desde tu PC y en CloudShell:
```bash
ssh web-{{NN}} "sudo bash ~/plansec-{{NN}}/app-aws/instalador/comun/capturas.sh" > capturas-web-{{NN}}.json
ssh bd-{{NN}}  "sudo bash ~/plansec-{{NN}}/app-aws/instalador/comun/capturas.sh" > capturas-bd-{{NN}}.json
bash capturas-aws.sh > capturas-aws.json        # en CloudShell, desde app-aws/instalador/aws
```
Tras el paso 6 la carpeta está en `/srv/areas/administracion/`: ajusta la ruta. Luego, en el gestor: *Importar capturas automáticas*, completar resultados y *Generar PDF*.

## Operación

- **Tras reiniciar bd-{{NN}}**: `sudo bash bd/05-tras-reinicio.sh` abre LUKS con tu frase, monta `/respaldos` y respalda si la última copia tiene más de 24 h. Mientras no lo hagas, no hay respaldos.
- **Si cambia tu IP**: antes de perder la sesión, cambia el origen de SSH en `sg-web-{{NN}}` y ejecuta `sudo bash comun/01-hardening.sh web <NUEVA_IP>`.
- **Cada mes**: restaura un respaldo (`bd/04`), revisa cuentas y tokens activos, aplica actualizaciones y mira la vigencia de los certificados.
- **Tokens del gestor**: vencen solos; revoca los que no uses.

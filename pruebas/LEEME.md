# Pruebas

| Script | Qué comprueba | Dónde corre |
|---|---|---|
| `70-generador.sh` | 15 rubros × 2 motores: marcadores sin reemplazar, sintaxis de PHP y Bash, datos y diccionario | CI y local |
| `75-instalador-aws.sh` | Scripts de `aws/` con una **AWS CLI simulada**: cifrado, IMDSv2, bucket privado, permisos mínimos y repetición sin duplicados | CI y local |
| `60-app-local.sh [rubro] [motor]` | La app generada con Apache, TLS y una base real: web, API, roles, tokens, límites y auditoría | CI y local |
| `probar-api.py` | La API por HTTPS, para cualquier rubro. La usan `60` y la demo | CI y local |
| `40-mfa-pam.py` | Las líneas de PAM que escribe `01-hardening.sh`, con PAM y TOTP reales | CI y local |
| `50-app.sh`, `55-matriz.sh` | Los instaladores de base y web completos, con systemd | Solo manual |
| `20-luks-respaldo.sh`, `80-capas.sh` | LUKS, respaldo, restauración, secretos y reinicio | Solo manual |
| `30-hardening.sh` | Hardening, SSH y TOTP con conexiones reales | Solo manual |
| `90-todo.sh` | `70`, `55`, `20` y `80` en orden | Solo manual |

`60` y `75` trabajan en una carpeta temporal y puertos altos de `127.0.0.1`: no cambian el equipo. `40` necesita root, pero usa una copia de la configuración de PAM.

> Las pruebas manuales **sí modifican el sistema**: instalan configuración, crean usuarios, cambian SSH y el firewall y usan LUKS. Córrelas solo en una máquina desechable con Ubuntu 24.04. En WSL, `auditd` no arranca.

```bash
bash pruebas/60-app-local.sh ferreteria postgresql
bash pruebas/70-generador.sh
sudo python3 pruebas/40-mfa-pam.py
```

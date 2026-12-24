---
tags: [codigo, pruebas]
archivo: pruebas/40-mfa-pam.py
---
# 40-mfa-pam.py

Comprueba con PAM real la configuración de MFA que escribe 01-hardening.sh, sin tocar /etc/pam.d. Copia /etc/pam.d/sshd a una carpeta temporal, le aplica las mismas líneas de los scripts y la usa con pam_start_confdir(). Casos: con «nullok» (antes de 99-cerrar-ubuntu.sh) entra quien aún no se enrola; un código incorrecto nunca entra; sin «nullok», sin TOTP no se entra. Requiere root (PAM consulta /etc/shadow), libpam-google-authenticator, oathtool y openssh-server.

[Abrir el archivo](<../../../pruebas/40-mfa-pam.py>)

## Usa

- [[01-hardening (sh)]]
- [[99-cerrar-ubuntu (sh)]]

## Lo usan

- [[LEEME (md)]]

## Conceptos

[[Endurecimiento del SO]] · [[MFA TOTP]]

Capa: [[Arquitectura]] · pruebas

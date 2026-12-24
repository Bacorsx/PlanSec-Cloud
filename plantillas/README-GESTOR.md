# Gestor · plansec-{{NN}}

Sitio estático que registra planificación, requerimientos, controles NIST SP 800-53, implementación, pruebas, hallazgos y riesgos de {{EMPRESA}}, y genera el informe en PDF desde esos datos.

## Datos

- `../data/proyecto-{{NN}}.json` se carga en el primer ingreso. Después los cambios quedan en el navegador (IndexedDB). Usa **Exportar JSON** para guardarlos fuera de él.
- `../data/diccionario-{{NN}}.json` trae los controles y textos sugeridos. Lo precargado aparece como «borrador» hasta que alguien lo revisa.
- El JSON exportado incluye las capturas y puede mostrar IP o nombres de usuario. Revísalo antes de subirlo a un repositorio público.

## Leer la evidencia de la app

1. En la app, como administrador: **Usuarios → Acceso del gestor → Crear token**.
2. En el gestor: **Validación y cierre → Conexión con la app de AWS**. Pega la URL y el token.
3. Si el certificado es autofirmado, pulsa **Abrir la app (aceptar certificado)** una vez.
4. **Leer evidencia de la app** muestra una vista previa y completa solo los resultados vacíos.

La URL queda en el navegador. El token queda solo en la pestaña y se borra al cerrarla. Ninguno va al JSON.

| Mensaje | Causa |
|---|---|
| No hubo respuesta de la app | Instancias detenidas, IP distinta o certificado sin aceptar |
| La app rechazó el token | Token mal copiado, vencido o revocado |
| La app no permite leer desde este origen | Falta agregar el origen del gestor a `gestor_origen` en `/etc/plansec/app.ini` |

## Capturas automáticas

`capturas.sh` (en cada servidor) y `capturas-aws.sh` (en CloudShell) guardan en JSON la salida real de los comandos de evidencia, con servidor, fecha y SHA-256. **Implementación → Importar capturas automáticas** dibuja cada salida como imagen y la pone en su fila. Nunca cambia el resultado de una prueba: eso lo decide quien revisa.

## Seguridad

`../_headers` define una CSP sin scripts en línea ni recursos de terceros. Se aplica en Cloudflare Pages; en otro hosting hay que configurar las mismas cabeceras.

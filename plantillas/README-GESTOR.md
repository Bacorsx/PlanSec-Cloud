# gestor · Sistema de gestión del proyecto ti3062-{{NN}}

Aplicación web estática que reemplaza al informe: gestión, planificación, controles NIST, implementación, validación y **generación del PDF** desde los datos. Se publica en https://ti3062-{{NN}}.pages.dev (Cloudflare Pages; el `index.html` de la raíz redirige aquí).

Es una aplicación separada de la app del caso (`../app-aws/`): no comparte código, sesión ni base de datos con ella.

## Datos

- `../data/proyecto-{{NN}}.json`: datos del proyecto. Se cargan al primer ingreso; después se guardan en el navegador (IndexedDB). **Exportar JSON** y reemplazar este archivo para versionarlos.
- `../data/diccionario-{{NN}}.json`: controles NIST y textos sugeridos.
- `vendor/`: jsPDF y jsPDF-AutoTable locales.

## Conexión en vivo con la app de AWS

1. En la app (https://&lt;IP_ELASTICA&gt;/), como administrador: **Usuarios → Acceso del gestor → Crear token** y copiarlo.
2. En el gestor: **Validación y cierre → Conexión con la app de AWS**, pegar la URL de la app y el token.
3. Si la app usa certificado autofirmado, pulsar **Abrir la app (aceptar certificado)** una vez en el mismo navegador.
4. **Leer evidencia de la app**: muestra una vista previa y completa *Obtenido* en las pruebas medidas (sin sobrescribir lo escrito) y agrega un registro a la bitácora. El **Resumen** muestra el estado en vivo de la app.

La URL y el token se guardan solo en este navegador (localStorage). No se exportan en el JSON ni se suben al repositorio.

| Mensaje | Causa |
|---|---|
| No hubo respuesta de la app | Laboratorio detenido, IP elástica distinta o certificado sin aceptar |
| La app rechazó el token | Token mal copiado o revocado: crear uno nuevo |
| La app no permite leer desde este origen | Agregar el origen del gestor a `gestor_origen` en `/etc/ti3062/app.ini` |

# Demo local. Las imágenes finales salen de un proyecto recién generado: se prueba lo mismo que se despliega.
FROM python:3.12-slim AS generado
WORKDIR /kit
COPY generar.py catalogo.py diccionario.py temas.py ./
COPY plantillas ./plantillas
RUN python generar.py --codigo 07 --empresa "Ferretería El Faro SpA" --responsable "Equipo de TI (ficticio)" \
      --github ejemplo --tema ferreteria --app-url https://localhost:8443 --salida /salida

FROM postgres:16-bookworm AS bd
COPY --from=generado /salida/plansec-07/app-aws/instalador /plansec
COPY --chmod=755 demo/bd-iniciar.sh /docker-entrypoint-initdb.d/10-plansec.sh
COPY demo/pg_hba.conf /plansec/pg_hba.conf

FROM php:8.3-apache-bookworm AS app
RUN apt-get update && apt-get install -y --no-install-recommends libpq-dev openssl \
 && docker-php-ext-install pdo_pgsql && rm -rf /var/lib/apt/lists/* \
 && a2enmod -q ssl headers rewrite && a2dissite -q 000-default \
 && printf 'Listen 443\n' > /etc/apache2/ports.conf \
 && printf 'expose_php=Off\ndisplay_errors=Off\nlog_errors=On\nsession.cookie_httponly=1\nsession.use_strict_mode=1\n' > /usr/local/etc/php/conf.d/plansec.ini
ENV PUERTO=443 RAIZ=/var/www/html CERT=/secretos-web PLANSEC_DBINI=/secretos-web/db.ini PLANSEC_APPINI=/secretos-web/app.ini
COPY demo/apache.conf /etc/apache2/sites-enabled/plansec.conf
COPY --from=generado /salida/plansec-07/app-aws/publico /var/www/html
COPY --from=generado /salida/plansec-07/app-aws/privado /var/www/plansec
COPY --from=generado /salida/plansec-07/app-aws/instalador/config.env /plansec/config.env
COPY demo/semilla.php demo/preparar.sh demo/app-iniciar.sh /plansec/
EXPOSE 443
CMD ["bash", "/plansec/app-iniciar.sh"]

FROM nginx:1.28-alpine AS gestor
COPY --from=generado /salida/plansec-07 /tmp/p
# Las cabeceras son las mismas de _headers, el archivo que usa Cloudflare Pages
RUN rm -rf /usr/share/nginx/html/* && cp -r /tmp/p/index.html /tmp/p/gestor /tmp/p/data /usr/share/nginx/html/ \
 && sed -n 's/^  \([A-Za-z-]*\): \(.*\)$/add_header \1 "\2" always;/p' /tmp/p/_headers > /etc/nginx/cabeceras.conf \
 && printf 'server {\n  listen 80;\n  server_tokens off;\n  root /usr/share/nginx/html;\n  include /etc/nginx/cabeceras.conf;\n}\n' > /etc/nginx/conf.d/default.conf \
 && rm -rf /tmp/p && nginx -t

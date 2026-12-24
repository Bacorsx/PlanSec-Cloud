#!/bin/bash
# Carga los datos ficticios la primera vez, muestra las credenciales de la demo e inicia Apache.
set -euo pipefail
C=/secretos-web/credenciales
if [[ ! -s $C ]]; then
  T=$(mktemp -d); chown www-data "$T"
  runuser -u www-data -- env PLANSEC_CREDENCIALES="$T/c" php /plansec/semilla.php
  [[ -s $T/c ]] && install -m 600 "$T/c" $C
  rm -rf "$T"
fi
cat <<EOF

  PlanSec · demo con datos ficticios
  App      https://localhost:8443   (certificado autofirmado: el navegador avisará)
  Gestor   http://localhost:8080

$(sed 's/^/  /' $C)

EOF
exec apache2-foreground

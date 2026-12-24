<?php
/* Punto de entrada de la API REST /api/v1 (Apache reescribe /api/v1/... → /api-v1.php/...).
 * Toda la lógica está fuera del webroot, en /var/www/plansec/api_rest.php. */
declare(strict_types=1);
$PRIV = getenv('PLANSEC_PRIV') ?: __DIR__ . '/../plansec';
require $PRIV . '/nucleo.php';
require $PRIV . '/patrones.php';
require $PRIV . '/api_rest.php';
cabeceras();
header('Content-Type: application/json; charset=utf-8');
api_atender();

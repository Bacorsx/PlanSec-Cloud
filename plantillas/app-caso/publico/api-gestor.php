<?php
/* API de SOLO LECTURA para el gestor del proyecto (TI3062 NN {{NN}}).
 * El gestor (otra aplicación, en Cloudflare Pages) lee aquí la evidencia medida en esta app.
 * - Autenticación: «Authorization: Bearer tg_<prefijo>_<secreto>» (token creado por un administrador; se guarda solo su hash).
 * - CORS: solo los orígenes definidos en /etc/ti3062/app.ini (gestor_origen), p. ej. https://ti3062-{{NN}}.pages.dev
 * - Sin sesión ni cookies; no devuelve contraseñas, hashes ni datos personales de los registros. */
declare(strict_types=1);
$PRIV = getenv('TI3062_PRIV') ?: __DIR__ . '/../ti3062';
require $PRIV . '/nucleo.php';
require $PRIV . '/patrones.php';
require $PRIV . '/evidencia.php';

cabeceras();
header('Content-Type: application/json; charset=utf-8');
$origen = (string)($_SERVER['HTTP_ORIGIN'] ?? '');
if ($origen !== '') {
    header('Vary: Origin');
    if (!origen_permitido($origen)) {
        http_response_code(403);
        echo json_encode(['error' => 'origen_no_permitido', 'origen' => $origen]);
        exit;
    }
    header('Access-Control-Allow-Origin: ' . $origen);
    header('Access-Control-Allow-Headers: Authorization');
    header('Access-Control-Allow-Methods: GET, OPTIONS');
    header('Access-Control-Max-Age: 600');
}
if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') { http_response_code(204); exit; }
if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'GET') { http_response_code(405); echo '{"error":"metodo"}'; exit; }

try {
    $auth = (string)($_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '');
    if ($auth === '' && function_exists('getallheaders')) {   // Apache + mod_php no expone Authorization en $_SERVER
        foreach (getallheaders() as $k => $v) { if (strcasecmp((string)$k, 'Authorization') === 0) { $auth = (string)$v; break; } }
    }
    $tok = token_valido(preg_match('/^Bearer\s+(\S+)$/', $auth, $m) ? $m[1] : '');
    if ($tok === null) {
        auditar('token_invalido', 'api_gestor', 'Origen ' . ($origen ?: 'directo'), 'api');
        http_response_code(401);
        echo json_encode(['error' => 'token', 'mensaje' => 'Token ausente, inválido o revocado.']);
        exit;
    }
    $ev = evidencia_app('token «' . $tok['nombre'] . '» (solo lectura)');
    auditar('lectura_gestor', 'api_gestor', 'Token ' . $tok['prefijo'] . ' desde ' . ($origen ?: 'directo'), 'token:' . $tok['nombre']);
    echo json_encode($ev, JSON_UNESCAPED_UNICODE);
} catch (Throwable $e) {
    error_log('[ti3062] api-gestor: ' . $e->getMessage());
    http_response_code(503);
    echo json_encode(['error' => 'servicio', 'mensaje' => 'La app no pudo consultar su base de datos.']);
}

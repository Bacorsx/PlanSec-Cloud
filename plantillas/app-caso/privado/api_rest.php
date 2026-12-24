<?php
/* API REST /api/v1 de la aplicación (PlanSec {{NN}}): única puerta para que OTRO sistema lea o modifique la app.
 * Vive fuera del webroot; el webroot solo tiene api-v1.php, que incluye este archivo.
 *
 * Dos credenciales con alcances distintos:
 *  tk_  sesión personal: login con un usuario de la app; opera con el rol de esa persona. Vence a los 15 min sin uso y a las 8 h
 *  tg_  token de servicio: lo crea un administrador para el gestor; solo GET de evidencia, indicadores y canal. Vence en 30 a 365 días
 *
 * Controles (NIST SP 800-53 Rev. 5)
 *  SC-8          solo HTTPS (Apache redirige el puerto 80) y HSTS
 *  IA-2 / IA-5   en la base se guarda solo el SHA-256 de cada token; se pueden revocar
 *  AC-3 / AC-6   mismos roles que la interfaz web, revalidados en cada petición; el token de servicio no escribe ni ve registros
 *  AC-4 / SC-7   CORS solo para los orígenes de /etc/plansec/app.ini; sin cookies
 *  SC-5          límite por IP (también sin credenciales), por token y por intentos de ingreso: responde 429
 *  SI-10         solo JSON, máx. 32 KB, campos desconocidos rechazados y sentencias preparadas
 *  SI-11         errores genéricos con un código; el detalle va solo al log de Apache
 *  AU-2 / AU-12  escrituras, ingresos y denegaciones quedan en auditoria_app con prefijo api_
 *  AU-9 / AC-6   sin DELETE físico: DELETE de la API es un borrado lógico y app_{{NN}} no tiene privilegio DELETE */
declare(strict_types=1);

const API_VERSION = '1';
const API_INACTIVIDAD = 900;      // 15 min
const API_MAX = 28800;            // 8 h
const API_RPM = 60;               // peticiones por minuto de una sesión personal
const API_SERVICIO_RPM = 30;      // peticiones por minuto de un token de servicio
const API_IP_RPM = 120;           // peticiones por minuto por IP, con o sin credenciales
const API_SERVICIO = ['sesion', 'evidencia', 'kpis', 'canal'];   // lo único que lee un token de servicio
const API_LOGIN_RPM = 10;         // intentos de login por minuto por IP
const API_MAX_CUERPO = 32768;     // bytes

final class ApiError extends RuntimeException {
    public function __construct(public int $estado, public string $codigo, string $mensaje, public array $extra = []) { parent::__construct($mensaje); }
}

/* ---------------------------------------------------------------- utilidades */
function api_salir(int $estado, array $cuerpo): never {
    http_response_code($estado);
    echo json_encode($cuerpo, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}
function api_ok(array $datos, int $estado = 200): never { api_salir($estado, ['ok' => true] + $datos); }
function enmascarar_ip(string $ip): string {   // en las respuestas la IP va parcial (minimización de datos)
    if (filter_var($ip, FILTER_VALIDATE_IP, FILTER_FLAG_IPV4)) { $p = explode('.', $ip); return "$p[0].$p[1].x.x"; }
    if (str_contains($ip, ':')) return implode(':', array_slice(explode(':', $ip), 0, 2)) . ':…';
    return $ip;
}
function api_ts(?string $ts): ?string {   // UTC de la BD → ISO 8601 con zona
    if (!$ts) return null;
    return (new DateTimeImmutable($ts, new DateTimeZone('UTC')))->format('Y-m-d\TH:i:s\Z');
}
function api_cabecera_auth(): string {
    $a = (string)($_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '');
    if ($a === '' && function_exists('getallheaders')) {
        foreach (getallheaders() as $k => $v) if (strcasecmp($k, 'Authorization') === 0) $a = (string)$v;
    }
    return $a;
}

/* ---------------------------------------------------------------- CORS (AC-4) */
function api_cors(string $metodo): void {
    $o = rtrim((string)($_SERVER['HTTP_ORIGIN'] ?? ''), '/');
    header('Vary: Origin');
    if ($o === '') return;                          // sin Origin: cliente que no es navegador (probar-api.py, curl)
    if (!origen_permitido($o)) {      // origen ajeno: sin cabeceras CORS y sin procesar la petición
        auditar_anonimo('origen_rechazado', 'api', mb_substr($o, 0, 120));
        throw new ApiError(403, 'origen', 'Origen no permitido.');
    }
    header('Access-Control-Allow-Origin: ' . $o);
    header('Access-Control-Expose-Headers: Retry-After');
    if ($metodo === 'OPTIONS') {
        header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
        header('Access-Control-Allow-Headers: Authorization, Content-Type');
        header('Access-Control-Max-Age: 600');
        http_response_code(204);
        exit;
    }
}

/* ---------------------------------------------------------------- cuerpo JSON (SI-10) */
function api_cuerpo(array $permitidos): array {
    $tipo = strtolower((string)($_SERVER['CONTENT_TYPE'] ?? ''));
    if (!str_starts_with($tipo, 'application/json')) throw new ApiError(415, 'tipo', 'El cuerpo debe ser JSON (Content-Type: application/json).');
    if ((int)($_SERVER['CONTENT_LENGTH'] ?? 0) > API_MAX_CUERPO) throw new ApiError(413, 'tamano', 'El cuerpo supera 32 KB.');
    $raw = (string)file_get_contents('php://input', false, null, 0, API_MAX_CUERPO + 1);
    if (strlen($raw) > API_MAX_CUERPO) throw new ApiError(413, 'tamano', 'El cuerpo supera 32 KB.');
    $d = json_decode($raw, true, 8);
    if (!is_array($d) || array_is_list($d) && $d !== []) throw new ApiError(400, 'json', 'El cuerpo debe ser un objeto JSON válido.');
    $extra = array_values(array_diff(array_keys($d), $permitidos));
    if ($extra) throw new ApiError(422, 'campos', 'Campos no permitidos: ' . implode(', ', $extra) . '.', ['permitidos' => $permitidos]);
    foreach ($d as $k => $v) {
        if (!is_scalar($v) && $v !== null) throw new ApiError(422, 'campos', "El campo $k debe ser texto o número.");
        if (is_bool($v)) $d[$k] = $v ? 1 : 0;
    }
    return $d;
}

/* ---------------------------------------------------------------- tokens (IA-2, IA-5, AC-12, SC-5) */
function api_limitar(string $clave, int $max, string $motivo): void {
    $n = contar($clave);
    if ($n <= $max) return;
    if ($n === $max + 1) auditar('limite', 'api', $motivo);   // un solo registro por ventana
    header('Retry-After: ' . (60 - time() % 60));
    throw new ApiError(429, 'limite', 'Demasiadas peticiones. Espera un minuto.');
}
function api_login(array $b): never {
    api_limitar('login|' . ip_cliente(), API_LOGIN_RPM, API_LOGIN_RPM . ' intentos de ingreso por minuto desde la IP');
    $error = ingresar((string)($b['usuario'] ?? ''), (string)($b['clave'] ?? ''));   // mismo bloqueo por intentos que la UI (AC-7)
    if ($error !== null) {
        $bloq = str_starts_with($error, 'Cuenta bloqueada');
        throw new ApiError(401, $bloq ? 'bloqueado' : 'credenciales', $error);
    }
    $tok = 'tk_' . bin2hex(random_bytes(32));
    $ahora = ahora_utc(); $expira = gmdate('Y-m-d H:i:s', time() + API_MAX);
    insertar('tokens_api', ['usuario_id' => $_SESSION['uid'], 'hash' => hash('sha256', $tok), 'creado_en' => $ahora, 'expira_en' => $expira,
        'ultimo_uso' => $ahora, 'revocado' => 0, 'ip' => mb_substr(ip_cliente(), 0, 45)]);
    api_ok(['token' => $tok, 'tipo' => 'Bearer', 'usuario' => $_SESSION['usuario'], 'rol' => $_SESSION['rol'],
        'inactividad_seg' => API_INACTIVIDAD, 'expira' => api_ts($expira)], 201);
}
/* Valida el token y deja la identidad en $_SESSION (solo en memoria: sin cookie ni session_start), para que exigir() y auditar() funcionen igual que en la UI */
function api_autenticar(string $metodo, string $rec): array {
    if (preg_match('/^Bearer\s+(tg_\S+)$/', api_cabecera_auth(), $m)) return api_autenticar_servicio($m[1], $metodo, $rec);
    $sinToken = fn(string $motivo) => new ApiError(401, 'token', 'Token ausente, inválido o vencido. Inicia sesión otra vez.', ['motivo' => $motivo]);
    if (!preg_match('/^Bearer\s+(tk_[0-9a-f]{64})$/', api_cabecera_auth(), $m)) {
        header('WWW-Authenticate: Bearer realm="plansec-{{NN}}"');
        auditar_anonimo('token_invalido', 'api', 'Sin token o con formato inválido');
        throw $sinToken('formato');
    }
    $t = fila('SELECT t.*, u.usuario, u.nombre, u.rol, u.activo AS u_activo FROM tokens_api t JOIN usuarios_app u ON u.id = t.usuario_id WHERE t.hash = ?', [hash('sha256', $m[1])]);
    $ahora = time();
    $motivo = match (true) {
        !$t => 'inexistente',
        (int)$t['revocado'] === 1 => 'revocado',
        !(int)$t['u_activo'] => 'cuenta inactiva',
        strtotime($t['expira_en'] . ' UTC') <= $ahora => 'duración máxima',
        strtotime($t['ultimo_uso'] . ' UTC') + API_INACTIVIDAD <= $ahora => 'inactividad',
        default => '',
    };
    if ($motivo !== '') {
        header('WWW-Authenticate: Bearer realm="plansec-{{NN}}", error="invalid_token"');
        if ($t && in_array($motivo, ['duración máxima', 'inactividad'], true)) ejecutar('UPDATE tokens_api SET revocado = 1 WHERE id = ?', [$t['id']]);
        auditar_anonimo('token_invalido', 'api', 'Token ' . $motivo, $t['usuario'] ?? '-');
        throw $sinToken($motivo);
    }
    $_SESSION = ['uid' => (int)$t['usuario_id'], 'usuario' => $t['usuario'], 'nombre' => $t['nombre'], 'rol' => $t['rol'], 'token_id' => (int)$t['id']];
    api_limitar('token|' . $t['id'], API_RPM, API_RPM . ' peticiones por minuto con el mismo token');
    ejecutar('UPDATE tokens_api SET ultimo_uso = ? WHERE id = ?', [ahora_utc(), $t['id']]);
    return $t + ['servicio' => false];
}
/* Token de servicio (gestor): solo GET y solo las rutas de API_SERVICIO. Nunca ve registros del negocio ni escribe */
function api_autenticar_servicio(string $token, string $metodo, string $rec): array {
    $t = token_valido($token);
    if ($t === null) {
        header('WWW-Authenticate: Bearer realm="plansec-{{NN}}", error="invalid_token"');
        auditar_anonimo('token_invalido', 'api', 'Token de servicio inexistente, vencido o revocado');
        throw new ApiError(401, 'token', 'Token ausente, inválido, vencido o revocado.');
    }
    $_SESSION = ['uid' => 0, 'usuario' => mb_substr('token:' . $t['nombre'], 0, 40), 'nombre' => $t['nombre'], 'rol' => 'auditor'];
    api_limitar('servicio|' . $t['id'], API_SERVICIO_RPM, API_SERVICIO_RPM . ' peticiones por minuto con el token de servicio');
    if ($metodo !== 'GET' || !in_array($rec, API_SERVICIO, true)) {
        auditar('acceso_denegado', 'api', mb_substr("Token de servicio en $metodo /$rec", 0, 200));
        throw new ApiError(403, 'alcance', 'El token de servicio solo puede leer: ' . implode(', ', API_SERVICIO) . '.');
    }
    return $t + ['servicio' => true];
}

/* ---------------------------------------------------------------- representación */
function api_padre(array $f): array {
    $o = ['id' => (int)$f['id']];
    foreach (p_campos_padre_todos() as [$k, $tipo]) $o[$k] = $tipo === 'number' ? (float)$f[$k] : $f[$k];
    foreach (['stock', 'estado_item'] as $k) if (array_key_exists($k, $f)) $o[$k] = $f[$k];
    return $o + ['activo' => (bool)(int)$f['activo'], 'creado_en' => api_ts($f['creado_en'])];
}
function api_hijo(array $f): array {
    [$txt, $tono] = p_estado($f);
    $acc = array_values(array_filter(p_acciones_fila($f), fn($a) => puede(p_acciones()[$a][1])));
    $o = ['id' => (int)$f['id'], FK() => (int)$f[FK()], 'padre' => $f['padre_txt'] ?? null];
    foreach ($f as $k => $v) {
        if (in_array($k, ['id', FK(), 'padre_txt', 'usuario_id', 'autor'], true)) continue;
        $o[$k] = str_ends_with($k, '_en') ? api_ts($v) : ($k === 'monto' && $v !== null ? (float)$v : $v);
    }
    return $o + ['estado_texto' => $txt, 'tono' => $tono, 'acciones' => $acc, 'registrado_por' => $f['autor'] ?? null];
}
function api_paginar(): array {
    $pag = isset($_GET['pagina']) ? entero($_GET['pagina'], 1, 100000, 'pagina') : 1;
    $por = isset($_GET['por']) ? entero($_GET['por'], 1, 100, 'por') : 20;
    return [$pag, $por, ($pag - 1) * $por];
}
function api_buscar(): string {
    $q = trim((string)($_GET['q'] ?? ''));
    if (mb_strlen($q) > 60) throw new ApiError(422, 'validacion', 'La búsqueda admite hasta 60 caracteres.');
    return $q;
}
function api_padre_o_404(int $id): array {
    return fila('SELECT * FROM ' . PT() . ' WHERE id = ?', [$id]) ?? throw new ApiError(404, 'no_existe', 'No existe ese registro.');
}
function api_hijo_o_404(int $id): array {
    return fila('SELECT h.*, p.' . ETQ() . ' AS padre_txt, u.usuario AS autor FROM ' . HT() . ' h JOIN ' . PT() . ' p ON p.id = h.' . FK()
        . ' LEFT JOIN usuarios_app u ON u.id = h.usuario_id WHERE h.id = ?', [$id]) ?? throw new ApiError(404, 'no_existe', 'No existe ese registro.');
}

/* ---------------------------------------------------------------- enrutador */
function api_atender(): never {
    global $TEMA;
    $metodo = strtoupper((string)($_SERVER['REQUEST_METHOD'] ?? 'GET'));
    $GLOBALS['AUD_PREFIJO'] = 'api_';
    try {
        if (!es_https()) throw new ApiError(403, 'https', 'La API solo responde por HTTPS.');
        api_limitar('ip|' . ip_cliente(), API_IP_RPM, API_IP_RPM . ' peticiones por minuto desde la IP');
        api_cors($metodo);
        $ruta = trim((string)($_SERVER['PATH_INFO'] ?? ''), '/');
        $seg = $ruta === '' ? [] : explode('/', $ruta);
        if (count($seg) > 2 || ($seg && !preg_match('/^[a-z_]{1,30}$/', $seg[0])) || (isset($seg[1]) && !preg_match('/^[1-9][0-9]{0,9}$/', $seg[1])))
            throw new ApiError(404, 'ruta', 'Ruta no encontrada.');
        [$rec, $id] = [$seg[0] ?? '', isset($seg[1]) ? (int)$seg[1] : null];
        $permitir = function (array $metodos) use ($metodo) {
            if (!in_array($metodo, $metodos, true)) { header('Allow: ' . implode(', ', $metodos)); throw new ApiError(405, 'metodo', 'Método no permitido en esta ruta.'); }
        };

        if (in_array($rec, ['', 'salud', 'sesion'], true) && $id !== null) throw new ApiError(404, 'ruta', 'Ruta no encontrada.');
        // Rutas públicas
        if ($rec === '' || $rec === 'salud') {
            $permitir(['GET']);
            api_ok(['servicio' => 'plansec-{{NN}} /api/v1', 'app' => $TEMA['nombre_app'], 'version' => API_VERSION, 'https' => true, 'hora' => api_ts(ahora_utc())]);
        }
        if ($rec === 'sesion' && $metodo === 'POST') api_login(api_cuerpo(['usuario', 'clave']));

        // Desde aquí, con token
        $tok = api_autenticar($metodo, $rec);
        $P = $TEMA['padre']; $H = $TEMA['hijo'];

        if ($rec === 'sesion') {
            $permitir(['GET', 'DELETE']);
            if ($metodo === 'DELETE') {
                ejecutar('UPDATE tokens_api SET revocado = 1 WHERE id = ?', [$tok['id']]);
                auditar('logout', 'sesion', 'Token revocado por el cliente');
                api_ok(['mensaje' => 'Sesión cerrada: el token ya no sirve.']);
            }
            if ($tok['servicio']) api_ok(['usuario' => $_SESSION['usuario'], 'rol' => 'servicio', 'expira' => api_ts($tok['expira_en']), 'peticiones_minuto' => API_SERVICIO_RPM, 'alcance' => API_SERVICIO]);
            api_ok(['usuario' => $tok['usuario'], 'rol' => $tok['rol'], 'expira' => api_ts($tok['expira_en']),
                    'inactividad_seg' => API_INACTIVIDAD, 'peticiones_minuto' => API_RPM]);
        }

        if ($rec === $P['tabla']) {   // maestro, p. ej. /articulos
            if ($id === null) {
                $permitir(['GET', 'POST']);
                if ($metodo === 'POST') {
                    [$nid, $msg] = p_padre_guardar(api_cuerpo(array_column(p_campos_padre_todos(), 0)));
                    api_ok(['mensaje' => $msg, 'dato' => api_padre(api_padre_o_404($nid))], 201);
                }
                exigir('auditor');
                [$pag, $por, $desde] = api_paginar(); $q = api_buscar();
                $w = 'WHERE 1 = 1'; $par = [];
                if ($q !== '') { $w .= ' AND LOWER(' . ETQ() . ') LIKE ?'; $par[] = '%' . mb_strtolower($q) . '%'; }
                if (isset($_GET['activo'])) { $w .= ' AND activo = ?'; $par[] = $_GET['activo'] === '0' ? 0 : 1; }
                $total = (int)valor("SELECT COUNT(*) FROM {$P['tabla']} $w", $par);
                $rows = filas("SELECT * FROM {$P['tabla']} $w ORDER BY id DESC LIMIT $por OFFSET $desde", $par);
                api_ok(['datos' => array_map('api_padre', $rows), 'total' => $total, 'pagina' => $pag, 'por' => $por]);
            }
            $permitir(['GET', 'PUT', 'PATCH', 'DELETE']);
            if ($metodo === 'GET') { exigir('auditor'); api_ok(['dato' => api_padre(api_padre_o_404($id))]); }
            api_padre_o_404($id);
            if ($metodo === 'PUT') {
                [, $msg] = p_padre_guardar(api_cuerpo(array_column(p_campos_padre_todos(), 0)), $id);
                api_ok(['mensaje' => $msg, 'dato' => api_padre(api_padre_o_404($id))]);
            }
            if ($metodo === 'PATCH') {
                $b = api_cuerpo(['activo']);
                if (!array_key_exists('activo', $b)) throw new ApiError(422, 'campos', 'Indica "activo": true o false.');
                $msg = p_padre_activo($id, (int)$b['activo'] ? 1 : 0);
                api_ok(['mensaje' => $msg, 'dato' => api_padre(api_padre_o_404($id))]);
            }
            // DELETE = borrado lógico (activo = 0): el historial de operaciones del registro se conserva (AU-9)
            $msg = p_padre_activo($id, 0);
            api_ok(['mensaje' => 'Desactivado (borrado lógico). ' . $msg, 'dato' => api_padre(api_padre_o_404($id))]);
        }

        if ($rec === $H['tabla']) {   // operaciones, p. ej. /movimientos
            if ($id === null) {
                $permitir(['GET', 'POST']);
                if ($metodo === 'POST') {
                    exigir('operador');
                    $b = api_cuerpo(array_merge(array_column($H['campos'], 0), p_campos_api_hijo()));
                    $GLOBALS['P_ULTIMO_ID'] = null;
                    $msg = p_registrar(validar($H['campos'], $b), $b);
                    $nid = (int)($GLOBALS['P_ULTIMO_ID'] ?? 0);
                    api_ok(['mensaje' => $msg, 'dato' => $nid ? api_hijo(api_hijo_o_404($nid)) : null], 201);
                }
                exigir('auditor');
                [$pag, $por, $desde] = api_paginar(); $q = api_buscar();
                $w = 'WHERE 1 = 1'; $par = [];
                if ($q !== '') { $w .= ' AND LOWER(p.' . ETQ() . ') LIKE ?'; $par[] = '%' . mb_strtolower($q) . '%'; }
                if (($e = (string)($_GET['estado'] ?? '')) !== '') {
                    if (!in_array($e, p_estados_filtro(), true)) throw new ApiError(422, 'validacion', 'Estado no válido.', ['estados' => p_estados_filtro()]);
                    $w .= ' AND h.' . p_col_estado() . ' = ?'; $par[] = $e;
                }
                if (isset($_GET[FK()])) { $w .= ' AND h.' . FK() . ' = ?'; $par[] = entero($_GET[FK()], 1, PHP_INT_MAX, FK()); }
                $from = 'FROM ' . HT() . ' h JOIN ' . PT() . ' p ON p.id = h.' . FK() . ' LEFT JOIN usuarios_app u ON u.id = h.usuario_id';
                $total = (int)valor("SELECT COUNT(*) $from $w", $par);
                $rows = filas('SELECT h.*, p.' . ETQ() . " AS padre_txt, u.usuario AS autor $from $w ORDER BY h.id DESC LIMIT $por OFFSET $desde", $par);
                api_ok(['datos' => array_map('api_hijo', $rows), 'total' => $total, 'pagina' => $pag, 'por' => $por, 'estados' => p_estados_filtro()]);
            }
            $permitir(['GET', 'PATCH', 'DELETE']);
            if ($metodo === 'GET') { exigir('auditor'); api_ok(['dato' => api_hijo(api_hijo_o_404($id))]); }
            api_hijo_o_404($id);
            if ($metodo === 'PATCH') {
                $b = api_cuerpo(['accion']);
                $acc = (string)($b['accion'] ?? '');
                if (!isset(p_acciones()[$acc])) throw new ApiError(422, 'accion', 'Acción no válida.', ['acciones' => array_keys(p_acciones())]);
                $msg = p_accion($acc, $id);
                api_ok(['mensaje' => $msg, 'dato' => api_hijo(api_hijo_o_404($id))]);
            }
            $anular = p_accion_anular();
            if ($anular === null) {
                exigir('operador');
                throw new ApiError(409, 'sin_anulacion', 'Los ' . mb_strtolower($H['titulo']) . ' no se borran: cambian de estado con PATCH {"accion": "…"} y quedan en el historial (AU-9).', ['acciones' => array_keys(p_acciones())]);
            }
            $msg = p_accion($anular, $id);
            api_ok(['mensaje' => 'Anulado (borrado lógico). ' . $msg, 'dato' => api_hijo(api_hijo_o_404($id))]);
        }

        if (!in_array($rec, ['esquema', 'kpis', 'canal', 'evidencia', 'auditoria'], true) || $id !== null) throw new ApiError(404, 'ruta', 'Ruta no encontrada.');
        $permitir(['GET']);
        switch ($rec) {
            case 'esquema':   // estructura (no datos): así el cliente arma sus formularios sin conocer la temática
                exigir('auditor');
                $extra = array_values(array_diff(p_campos_api_hijo(), [FK()]));
                api_ok(['dato' => [
                    'app' => $TEMA['nombre_app'], 'patron' => PATRON(), 'rol' => $_SESSION['rol'],
                    'padre' => ['ruta' => $P['tabla'], 'titulo' => $P['titulo'], 'singular' => $P['singular'], 'campos' => p_campos_padre_todos()],
                    'hijo' => ['ruta' => $H['tabla'], 'titulo' => $H['titulo'], 'singular' => $H['singular'], 'fk' => FK(), 'campos' => $H['campos'],
                               'extra' => $extra, 'tipos' => V('tipos'), 'bloques' => V('bloques'), 'niveles' => V('niveles'), 'nivel' => V('nivel'), 'monto' => V('monto')],
                    'acciones' => array_map(fn($a) => ['etiqueta' => $a[0], 'rol' => $a[1]], p_acciones()),
                    'estados' => p_estados_filtro(), 'anular' => p_accion_anular(),
                ]]);
            case 'kpis':
                exigir('auditor');
                api_ok(['datos' => array_map(fn($k) => ['indicador' => $k[0], 'valor' => $k[1], 'tono' => $k[2]], p_kpis())]);
            case 'canal':
                exigir('auditor');
                $c = canal_bd(); unset($c['bd']);   // la IP interna de bd-{{NN}} no sale por la API
                api_ok(['dato' => $c]);
            case 'evidencia':
                exigir('auditor');
                require_once __DIR__ . '/evidencia.php';
                $ev = evidencia_app($tok['servicio'] ? 'token «' . $tok['nombre'] . '» (solo lectura)' : $_SESSION['usuario'] . ' por la API');
                auditar('lectura_evidencia', 'evidencia', count($ev['pruebas']) . ' pruebas' . ($tok['servicio'] ? ', token ' . $tok['prefijo'] : ''));
                api_ok(['dato' => $ev]);
            case 'auditoria':
                exigir('auditor');
                $lim = isset($_GET['limite']) ? entero($_GET['limite'], 1, 200, 'limite') : 50;
                $w = ''; $par = [];
                if (($pref = (string)($_GET['accion'] ?? '')) !== '') {
                    if (!preg_match('/^[a-z_]{1,40}$/', $pref)) throw new ApiError(422, 'validacion', 'Filtro de acción no válido.');
                    $w = "WHERE accion LIKE ?"; $par[] = str_replace('_', '\\_', $pref) . '%';
                }
                $rows = filas("SELECT id, fecha, usuario, accion, entidad, detalle, ip FROM auditoria_app $w ORDER BY id DESC LIMIT $lim", $par);
                api_ok(['datos' => array_map(fn($r) => ['id' => (int)$r['id'], 'fecha' => api_ts($r['fecha']), 'usuario' => $r['usuario'], 'accion' => $r['accion'],
                    'entidad' => $r['entidad'], 'detalle' => $r['detalle'], 'ip' => enmascarar_ip((string)$r['ip'])], $rows)]);
        }
        throw new ApiError(404, 'ruta', 'Ruta no encontrada.');
    } catch (ApiError $e) {
        api_salir($e->estado, ['ok' => false, 'codigo' => $e->codigo, 'mensaje' => $e->getMessage()] + $e->extra);
    } catch (Denegado $e) {   // exigir() ya dejó acceso_denegado (api_acceso_denegado) en auditoria_app
        api_salir(403, ['ok' => false, 'codigo' => 'rol', 'mensaje' => 'Tu rol no permite esta acción.', 'rol' => $_SESSION['rol'] ?? null]);
    } catch (PDOException $e) {
        try { if (db()->inTransaction()) db()->rollBack(); } catch (Throwable) {}
        error_log('[plansec] api PDO: ' . $e->getMessage());
        api_salir(503, ['ok' => false, 'codigo' => 'servicio', 'mensaje' => 'La app no pudo consultar su base de datos.']);
    } catch (RuntimeException $e) {   // reglas de negocio y validación: el mensaje está pensado para el usuario
        try { if (db()->inTransaction()) db()->rollBack(); } catch (Throwable) {}
        api_salir(422, ['ok' => false, 'codigo' => 'validacion', 'mensaje' => $e->getMessage()]);
    } catch (Throwable $e) {
        error_log('[plansec] api ' . get_class($e) . ': ' . $e->getMessage());
        api_salir(500, ['ok' => false, 'codigo' => 'interno', 'mensaje' => 'Error interno. Quedó registrado en el servidor.']);
    }
}

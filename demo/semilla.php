<?php
/* Datos ficticios de la demo (ferretería). Se ejecuta por consola y pasa por las mismas funciones que la app: valida, abre
 * transacciones y audita. Crea un usuario por rol con contraseña aleatoria y un token de servicio de 30 días.
 * Uso: PLANSEC_CREDENCIALES=<archivo> php semilla.php        No hace nada si ya hay usuarios. */
declare(strict_types=1);
if (PHP_SAPI !== 'cli') { http_response_code(404); exit; }
$PRIV = getenv('PLANSEC_PRIV') ?: '/var/www/plansec';
require $PRIV . '/nucleo.php';
require $PRIV . '/patrones.php';
$_SERVER['REMOTE_ADDR'] = 'consola';

if (valor('SELECT COUNT(*) FROM usuarios_app')) { echo "La base ya tiene datos: no se modifica.\n"; exit(0); }
$nn = substr((string)ini()['dbname'], -2);
$usuarios = ['admin' => ["admin$nn", 'Camila Rojas (ficticia)'], 'operador' => ["oper$nn", 'Pedro Soto (ficticio)'], 'auditor' => ["audi$nn", 'Ana Vera (ficticia)']];
$cred = []; $ids = [];
foreach ($usuarios as $rol => [$u, $nombre]) {
    $clave = 'Demo-' . bin2hex(random_bytes(8)) . '-7a';
    validar_clave($clave, $u);
    $ids[$rol] = insertar('usuarios_app', ['usuario' => $u, 'nombre' => $nombre, 'hash' => hash_clave($clave), 'rol' => $rol, 'activo' => 1, 'intentos' => 0, 'creado_en' => ahora_utc()]);
    auditar('usuario_crear', 'usuarios_app', "$u rol $rol (demo)", 'demo');
    $cred[strtoupper($rol)] = "$u $clave";
}
$_SESSION = ['uid' => $ids['admin'], 'usuario' => $usuarios['admin'][0], 'nombre' => $usuarios['admin'][1], 'rol' => 'admin'];
$cred['TOKEN_GESTOR'] = token_crear('Gestor de la demo', 30);
auditar('token_crear', 'tokens_gestor', 'Gestor de la demo, vence en 30 días');

if ($TEMA['nombre_app'] === 'StockFerre') {
    // nombre, SKU, categoría, precio, stock mínimo, [días atrás, tipo, cantidad, detalle]...
    $productos = [
        ['Martillo carpintero 16 oz', 'HER-001', 'Herramientas', 8990, 5, [[9, 'Compra', 20, 'Proveedor Norte (factura 1042)'], [6, 'Venta', 4, 'Mesón'], [1, 'Venta', 3, 'Mesón']]],
        ['Taladro percutor 650 W', 'HER-014', 'Herramientas', 45990, 3, [[9, 'Compra', 6, 'Proveedor Norte (factura 1042)'], [4, 'Venta', 2, 'Constructora Los Álamos'], [0, 'Venta', 2, 'Mesón']]],
        ['Tornillo volcanita 6 × 1 (100 u)', 'FIJ-020', 'Fijaciones', 2490, 30, [[8, 'Compra', 120, 'Distribuidora Fijamax'], [5, 'Venta', 45, 'Constructora Los Álamos'], [2, 'Venta', 18, 'Mesón']]],
        ['Cable eléctrico 2,5 mm (rollo 25 m)', 'ELE-007', 'Electricidad', 21990, 4, [[8, 'Compra', 10, 'Electro Sur'], [3, 'Venta', 5, 'Instalador autorizado']]],
        ['Ampolleta LED 9 W', 'ELE-031', 'Electricidad', 1590, 25, [[7, 'Compra', 80, 'Electro Sur'], [5, 'Merma', 3, 'Rotura en bodega'], [1, 'Venta', 22, 'Mesón']]],
        ['Llave de paso 1/2"', 'GAS-003', 'Gasfitería', 5490, 8, [[7, 'Compra', 15, 'Sanitarios del Valle'], [2, 'Venta', 9, 'Mesón']]],
        ['Látex interior blanco 1 gl', 'PIN-010', 'Pinturas', 17990, 6, [[6, 'Compra', 18, 'Pinturas Andinas'], [3, 'Venta', 6, 'Mesón'], [0, 'Venta', 1, 'Mesón']]],
    ];
    foreach ($productos as [$nombre, $sku, $cat, $precio, $min, $movs]) {
        [$id] = p_padre_guardar(['nombre' => $nombre, 'sku' => $sku, 'categoria' => $cat, 'precio' => (string)$precio, 'stock_minimo' => (string)$min]);
        foreach ($movs as [$hace, $tipo, $cant, $detalle]) {
            p_registrar(validar($TEMA['hijo']['campos'], ['detalle' => $detalle]), [FK() => (string)$id, 'tipo' => $tipo, 'cantidad' => (string)$cant]);
            // la fecha se reparte en los últimos días para que los reportes tengan algo que mostrar
            if ($hace) ejecutar('UPDATE ' . HT() . ' SET creado_en = ? WHERE id = ?', [gmdate('Y-m-d H:i:s', time() - $hace * 86400), $GLOBALS['P_ULTIMO_ID']]);
        }
    }
}
$txt = ''; foreach ($cred as $k => $v) $txt .= "$k $v\n";
$arch = getenv('PLANSEC_CREDENCIALES');
if ($arch) { umask(0077); file_put_contents($arch, $txt); }
else echo $txt;
echo 'Datos ficticios cargados: ' . num(valor('SELECT COUNT(*) FROM ' . HT())) . ' ' . $TEMA['hijo']['tabla'] . ".\n";

#!/usr/bin/env python3
"""Prueba de caja negra de /api/v1. Lee /esquema, así que sirve para cualquier rubro. Solo usa la biblioteca estándar.

  python probar-api.py https://localhost:8443/api/v1 --inseguro --credenciales credenciales.txt

El archivo de credenciales es el que crea demo/semilla.php: líneas «ADMIN usuario clave», «OPERADOR …», «AUDITOR …» y «TOKEN_GESTOR tg_…».
Crea registros de prueba: no la uses contra una app con datos reales.
"""
import argparse, datetime as dt, json, ssl, sys, time, urllib.error, urllib.request

ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
ap.add_argument("base")
ap.add_argument("--credenciales", required=True)
ap.add_argument("--origen", default="http://localhost:8080", help="origen permitido en app.ini")
ap.add_argument("--inseguro", action="store_true", help="acepta un certificado autofirmado")
a = ap.parse_args()
if not a.base.startswith("https://"):
    sys.exit("La API solo se prueba por HTTPS.")
cred = {p[0]: p[1:] for p in (l.split() for l in open(a.credenciales, encoding="utf-8")) if p}
ctx = ssl.create_default_context()
if a.inseguro:
    ctx.check_hostname, ctx.verify_mode = False, ssl.CERT_NONE
fallas = 0


def pedir(metodo, ruta, cuerpo=None, token=None, crudo=None, **cab):
    h = {k.replace("_", "-"): v for k, v in cab.items()}
    if cuerpo is not None:
        crudo, h["Content-Type"] = json.dumps(cuerpo).encode(), "application/json"
    if token:
        h["Authorization"] = "Bearer " + token
    try:
        r = urllib.request.urlopen(urllib.request.Request(a.base + ruta, crudo, h, method=metodo), context=ctx, timeout=30)
    except urllib.error.HTTPError as e:
        r = e
    txt = r.read().decode()
    return r.status, {k.lower(): v for k, v in r.headers.items()}, json.loads(txt) if txt.startswith("{") else {}


def ok(nombre, cond, detalle=""):
    global fallas
    fallas += not cond
    print(f"  {'OK   ' if cond else 'FALLA'} {nombre}" + (f"  ({detalle})" if detalle != "" and not cond else ""))


def ejemplo(campo, marca):
    k, tipo = campo[0], campo[1]
    if tipo.startswith("select:"):
        return tipo[7:].split("|")[0]
    return {"number": 5, "email": f"p{marca}@ejemplo.cl", "tel": "+56 9 5555 0101", "date": dt.date.today().isoformat()}.get(tipo, f"Prueba {k} {marca}")


print("Sesión personal")
st, h, j = pedir("GET", "/salud")
ok("GET /salud responde sin credencial", st == 200 and j["ok"], st)
ok("Trae CSP, HSTS y no-store", "default-src 'self'" in h.get("content-security-policy", "") and "strict-transport-security" in h and h.get("cache-control") == "no-store", h)
tok = {}
for rol in ("ADMIN", "OPERADOR", "AUDITOR"):
    st, _, j = pedir("POST", "/sesion", {"usuario": cred[rol][0], "clave": cred[rol][1]})
    tok[rol] = j.get("token", "")
    ok(f"{rol} inicia sesión", st == 201 and tok[rol].startswith("tk_"), j)
T = tok["ADMIN"]
esq = pedir("GET", "/esquema", token=T)[2]["dato"]
P, H, marca = "/" + esq["padre"]["ruta"], "/" + esq["hijo"]["ruta"], time.strftime("%H%M%S")

print(f"Operación ({esq['app']}, patrón {esq['patron']})")
nuevo = {c[0]: ejemplo(c, marca) for c in esq["padre"]["campos"]}
st, _, j = pedir("POST", P, nuevo, tok["OPERADOR"])
pid = (j.get("dato") or {}).get("id")
ok(f"El operador crea en {P}", st == 201 and pid, j)
st, _, j = pedir("GET", f"{P}/{pid}", token=T)
ok("Se lee desde la base", st == 200 and j["dato"]["id"] == pid, j)
etq = esq["padre"]["campos"][0][0]
st, _, j = pedir("PUT", f"{P}/{pid}", nuevo | {etq: nuevo[etq] + " editado"}, T)
ok("PUT lo modifica", st == 200 and j["dato"][etq].endswith("editado"), j)
hoy = dt.date.today()
fijos = {"tipo": (esq["hijo"]["tipos"] or [["", 1]])[0][0], "cantidad": 10, "fecha": (hoy + dt.timedelta(1)).isoformat(), "fecha_fin": (hoy + dt.timedelta(3)).isoformat(),
         "bloque": (esq["hijo"]["bloques"] or [""])[0], "fecha_compromiso": (hoy + dt.timedelta(3)).isoformat(), "fecha_inicio": hoy.isoformat(),
         "nivel": (esq["hijo"]["niveles"] or [""])[0], "monto": 1000}
op = {c[0]: ejemplo(c, marca) for c in esq["hijo"]["campos"]} | {k: fijos[k] for k in esq["hijo"]["extra"]} | {esq["hijo"]["fk"]: pid}
st, _, j = pedir("POST", H, op, tok["OPERADOR"])
hid = (j.get("dato") or {}).get("id")
ok(f"El operador registra en {H}", st == 201 and hid, j)
if esq["patron"] == "inventario":
    sale = next(t[0] for t in esq["hijo"]["tipos"] if t[1] < 0)
    st, _, j = pedir("POST", H, op | {"tipo": sale, "cantidad": 11}, tok["OPERADOR"])
    ok("No deja vender más que el stock", st == 422 and "Stock insuficiente" in j["mensaje"], j)
if esq["patron"] in ("reservas", "prestamos"):
    st, _, j = pedir("POST", H, op, tok["OPERADOR"])
    ok("No deja ocupar dos veces lo mismo", st == 422, j)
if esq["patron"] in ("ordenes", "prestamos"):
    st, _, j = pedir("PATCH", f"{H}/{hid}", {"accion": next(iter(esq["acciones"]))}, tok["OPERADOR"])
    ok("PATCH cambia el estado", st == 200, j)
st, _, j = pedir("DELETE", f"{H}/{hid}", token=T)
ok("DELETE anula o se niega, nunca borra", st == (200 if esq["anular"] else 409), j)
st, _, j = pedir("DELETE", f"{P}/{pid}", token=T)
ok("DELETE del maestro es un borrado lógico", st == 200 and j["dato"]["activo"] is False, j)
ok("El registro sigue en la base", pedir("GET", f"{P}/{pid}", token=T)[0] == 200)

print("Rechazos")
ok("Sin token → 401", pedir("GET", P)[0] == 401)
ok("Token inventado → 401", pedir("GET", P, token="tk_" + "0" * 64)[0] == 401)
ok("Auditor lee", pedir("GET", P, token=tok["AUDITOR"])[0] == 200)
st, _, j = pedir("POST", P, nuevo, tok["AUDITOR"])
ok("Auditor no escribe → 403", st == 403 and j["codigo"] == "rol", j)
ok("Operador no desactiva → 403", pedir("DELETE", f"{P}/{pid}", token=tok["OPERADOR"])[0] == 403)
ok("Campo desconocido → 422", pedir("POST", P, nuevo | {"rol": "admin"}, T)[2].get("codigo") == "campos")
ok("Cuerpo que no es JSON → 415", pedir("POST", P, token=T, crudo=b"a=1", Content_Type="application/x-www-form-urlencoded")[0] == 415)
ok("Cuerpo de más de 32 KB → 413", pedir("POST", P, {etq: "x" * 40000}, T)[0] == 413)
iny = "x' OR '1'='1"
st, _, j = pedir("GET", f"{P}?q={urllib.request.quote(iny)}", token=T)
ok("Una inyección en la búsqueda no trae nada", st == 200 and j["total"] == 0, j)
st, h, _ = pedir("OPTIONS", P, Origin="https://sitio-ajeno.example")
ok("Origen ajeno → 403 sin CORS", st == 403 and "access-control-allow-origin" not in h, st)
st, h, _ = pedir("OPTIONS", P, Origin=a.origen)
ok("Origen del gestor → permitido", st == 204 and h.get("access-control-allow-origin") == a.origen, st)

print("Token de servicio")
S = cred["TOKEN_GESTOR"][0]
st, _, j = pedir("GET", "/evidencia", token=S)
d = j.get("dato") or {}
ok("Lee la evidencia", st == 200 and d["tipo"] == "evidencia-plansec" and d["canal_bd"]["tls"].startswith("TLSv1.") and d["canal_bd"]["certificado_verificado"], j)
ok("La evidencia no trae secretos ni la IP de la base", not any(x in json.dumps(j) for x in ("$2y$", "$argon2", '"hash"', "password", "tg_", "tk_")) and "bd" not in d["canal_bd"])
ok("No ve registros del negocio → 403", pedir("GET", P, token=S)[2].get("codigo") == "alcance")
ok("No ve la auditoría → 403", pedir("GET", "/auditoria", token=S)[0] == 403)
ok("No escribe → 403", pedir("POST", P, nuevo, S)[0] == 403)

print("Auditoría y cierre")
st, _, j = pedir("GET", "/auditoria?accion=api_&limite=100", token=T)
falta = {"api_login_ok", "api_crear", "api_editar", "api_registrar", "api_activar_desactivar", "api_acceso_denegado", "api_token_invalido", "api_origen_rechazado", "api_lectura_evidencia"} - {e["accion"] for e in j["datos"]}
ok("Todo quedó auditado", not falta, falta)
ok("DELETE /sesion revoca", pedir("DELETE", "/sesion", token=tok["OPERADOR"])[0] == 200 and pedir("GET", "/sesion", token=tok["OPERADOR"])[2].get("motivo") == "revocado")

print("Límites")
def hasta_429(maximo, esperado, *arg, **kw):
    """Repite la petición hasta el 429. La cuenta es por minuto de reloj: si queda poco, espera al siguiente."""
    if time.time() % 60 > 40:
        time.sleep(61 - time.time() % 60)
    for n in range(1, maximo + 2):
        st, h, _ = pedir(*arg, **kw)
        if st != esperado:
            return st == 429 and "retry-after" in h, f"petición {n}: {st}"
    return False, f"{maximo + 1} peticiones sin 429"


ok("Una sesión: 429 al pasar de 60 por minuto", *hasta_429(60, 200, "GET", "/sesion", token=T))
ok("Ingresos: 429 al pasar de 10 por minuto", *hasta_429(10, 401, "POST", "/sesion", {"usuario": "nadie", "clave": "x"}))
ok("Una IP sin token: 429 al pasar de 120 por minuto", *hasta_429(120, 401, "GET", P))
print(f"\nFALLAS: {fallas}")
sys.exit(bool(fallas))

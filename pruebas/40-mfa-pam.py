#!/usr/bin/env python3
"""Comprueba con PAM real la configuración de MFA que escribe 01-hardening.sh, sin tocar /etc/pam.d.

Copia /etc/pam.d/sshd a una carpeta temporal, le aplica las mismas líneas de los scripts y la usa con pam_start_confdir().
Casos: con «nullok» (antes de 99-cerrar-ubuntu.sh) entra quien aún no se enrola; un código incorrecto nunca entra; sin «nullok», sin TOTP no se entra.
Requiere root (PAM consulta /etc/shadow), libpam-google-authenticator, oathtool y openssh-server.
"""
import base64, ctypes as C, os, pathlib, re, subprocess, sys, tempfile

RAIZ = pathlib.Path(__file__).resolve().parent.parent
comun = RAIZ / "plantillas/instalador/comun"
if os.geteuid() != 0:
    sys.exit("Ejecuta con sudo")
usuario = "nobody"
tmp = pathlib.Path(tempfile.mkdtemp(prefix="plansec-pam."))
os.chmod(tmp, 0o755)
conf = tmp / "sshd"
for f in pathlib.Path("/etc/pam.d").glob("common-*"):
    (tmp / f.name).write_text(f.read_text())
# Si el equipo ya pasó por 01-hardening.sh, se parte igual del archivo original de Ubuntu
base = pathlib.Path("/etc/pam.d/sshd").read_text()
base = re.sub(r"^auth required pam_(google_authenticator|permit)\.so.*\n", "", base, flags=re.M)
conf.write_text(re.sub(r"^#@include common-auth.*", "@include common-auth", base, flags=re.M))

# Líneas reales de los scripts que modifican /etc/pam.d/sshd, dirigidas a la copia
def lineas(script):
    t = (comun / script).read_text(encoding="utf-8")
    ls = [l for l in t.split("\n") if re.search(r"^\s*(sed -i|grep -q|echo).*/etc/pam\.d/sshd", l)]
    assert ls, f"sin líneas de PAM en {script}"
    return "\n".join(ls).replace("/etc/pam.d/sshd", str(conf))


class Mensaje(C.Structure):
    _fields_ = [("estilo", C.c_int), ("texto", C.c_char_p)]
class Respuesta(C.Structure):
    _fields_ = [("texto", C.c_void_p), ("codigo", C.c_int)]
CONV = C.CFUNCTYPE(C.c_int, C.c_int, C.POINTER(C.POINTER(Mensaje)), C.POINTER(C.POINTER(Respuesta)), C.c_void_p)
class Conv(C.Structure):
    _fields_ = [("f", CONV), ("dato", C.c_void_p)]
pam, libc = C.CDLL("libpam.so.0"), C.CDLL(None)
libc.calloc.restype = libc.strdup.restype = C.c_void_p
libc.calloc.argtypes = [C.c_size_t, C.c_size_t]


def autenticar(codigo):
    @CONV
    def f(n, msg, resp, _):
        r = C.cast(libc.calloc(n, C.sizeof(Respuesta)), C.POINTER(Respuesta))
        for i in range(n):
            if msg[i].contents.estilo in (1, 2):
                r[i].texto = libc.strdup(codigo.encode())
        resp[0] = r
        return 0
    h, conv = C.c_void_p(), Conv(f, None)
    assert pam.pam_start_confdir(b"sshd", usuario.encode(), C.byref(conv), str(tmp).encode(), C.byref(h)) == 0
    rc = pam.pam_authenticate(h, 0)
    pam.pam_end(h, rc)
    return rc == 0


fallas = 0
def ok(nombre, cond):
    global fallas
    fallas += not cond
    print(f"  {'OK   ' if cond else 'FALLA'} {nombre}")


secreto = base64.b32encode(os.urandom(20)).decode()
arch = tmp / "totp"
def enrolar(si):
    arch.unlink(missing_ok=True)
    if si:
        arch.write_text(f'{secreto}\n" TOTP_AUTH\n')
        os.chmod(arch, 0o600)   # dueño root: así lo exige user=root
def valido():
    return subprocess.run(["oathtool", "--totp", "-b", secreto], capture_output=True, text=True, check=True).stdout.strip()
def secreto_en_tmp():   # el secreto de prueba no va en el home de nadie
    conf.write_text(re.sub(r"(pam_google_authenticator\.so)(?! secret)", rf"\1 secret={arch} user=root no_increment_hotp", conf.read_text()))


try:
    subprocess.run(["bash", "-euc", lineas("01-hardening.sh")], check=True)
    print("  Líneas auth: " + " | ".join(l for l in conf.read_text().split("\n") if l.startswith("auth")))
    antes = conf.read_text()
    subprocess.run(["bash", "-euc", lineas("01-hardening.sh")], check=True)
    ok("ejecutar el script dos veces no duplica líneas", conf.read_text() == antes)
    guardado = antes
    secreto_en_tmp()
    enrolar(False); ok("con nullok, quien no se ha enrolado puede entrar a enrolarse", autenticar("000000"))
    enrolar(True);  ok("enrolado, el código correcto entra", autenticar(valido()))
    enrolar(True);  malo = f"{(int(valido()) + 500000) % 1000000:06d}"; ok("enrolado, un código incorrecto no entra", not autenticar(malo))
    conf.write_text(guardado)
    subprocess.run(["bash", "-euc", lineas("99-cerrar-ubuntu.sh")], check=True)
    ok("99-cerrar-ubuntu.sh quita nullok", "nullok" not in conf.read_text())
    secreto_en_tmp()
    enrolar(False); ok("sin nullok, quien no tiene TOTP no entra", not autenticar("000000"))
    enrolar(True);  ok("sin nullok, el código correcto entra", autenticar(valido()))
    conf.write_text(guardado.replace("auth required pam_permit.so\n", "")); secreto_en_tmp()
    enrolar(False); print("  Antes del arreglo (sin pam_permit), quien no se ha enrolado " + ("entra" if autenticar("0") else "queda fuera"))
finally:
    subprocess.run(["rm", "-rf", str(tmp)])
print(f"FALLAS: {fallas}")
sys.exit(bool(fallas))

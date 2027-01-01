#!/usr/bin/env -S python3 -IS
"""El puente entre los guiones y los menús propios (la poza, quickshell/alejo/menu).

Se usa igual que «rofi -dmenu»: las opciones llegan por la entrada, lo elegido sale por la salida, y termina
con 0 (elegido), 1 (cancelado), 10 u 11 (las teclas de -kb-custom-1 y 2). Si Quickshell no abre, usa rofi.

Las filas van por un socket privado y nunca a un archivo: el portapapeles puede traer contraseñas.
"""
import fcntl
import html
import json
import os
import re
import select
import signal
import socket
import subprocess
import sys
import time
import unicodedata
from pathlib import Path

CFG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
RUN = Path(os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}")
AGUA = str(CFG / "quickshell/alejo/agua.qml")
ESPERA = float(os.environ.get("REMANSO_MENU_ESPERA") or 6)   # lo que puede tardar en abrir antes de pasar a rofi
SOLAS = {"-i", "-dmenu", "-show-icons", "-normalize-match", "-no-custom"}
CON_VALOR = {"-p", "-config", "-theme", "-theme-str", "-mesg", "-format", "-selected-row", "-lines", "-kb-custom-1", "-kb-custom-2"}


class Cancelado(Exception):
    pass


def opciones(argv):
    """Las opciones de rofi que usan los menús. Una que no conozca es un error: no se pasa por alto."""
    o, i = {"-theme-str": []}, 0
    while i < len(argv):
        a = argv[i]
        if a in SOLAS:
            o[a] = True
        elif a in CON_VALOR and i + 1 < len(argv):
            i += 1
            if a == "-theme-str":
                o[a].append(argv[i])
            else:
                o[a] = argv[i]
        else:
            raise ValueError(a)
        i += 1
    return o


def texto(b):
    return b.decode("utf-8", "surrogateescape")


def llano(t):
    """Sin tildes ni mayúsculas, para buscar. Lo mismo que llano() en quickshell/alejo/comunes/agua.js"""
    if not t.isascii():
        t = "".join(c for c in unicodedata.normalize("NFD", t) if not "\u0300" <= c <= "\u036f")
    return t.lower()


def fila(linea):
    """texto[\\0clave\\x1fvalor\\x1fclave\\x1fvalor…], como las escribe rofi"""
    t, _, extra = linea.partition(b"\0")
    partes = extra.split(b"\x1f")
    props = dict(zip(partes[::2], partes[1::2]))
    t = texto(t)
    return {"t": t, "icono": texto(props.get(b"icon", b"")), "clave": llano(t + " " + texto(props.get(b"meta", b"")))}


def leer(argv, entrada):
    """Lo que necesita la poza para mostrarse"""
    o = opciones(argv)
    tema = "\n".join(o["-theme-str"])
    p = re.search(r'placeholder:\s*"((?:[^"\\]|\\.)*)"', tema)
    lineas = entrada.split(b"\n")
    if lineas[-1] == b"":
        lineas.pop()
    return {
        "nombre": o.get("-p", ""),
        "pregunta": p.group(1).replace('\\"', '"') if p else "",
        "mensaje": html.unescape(o.get("-mesg", "")),
        "libre": "-no-custom" not in o,
        "mono": "JetBrainsMono" in tema,
        "sel": int(o.get("-selected-row", 0)),
        "teclas": {o[k]: n for k, n in (("-kb-custom-1", 10), ("-kb-custom-2", 11)) if k in o},
        "filas": [fila(x) for x in lineas],
    }


def turno(nombre):
    """Un solo menú a la vez. El mismo atajo otra vez lo cierra (None); otro menú reemplaza al abierto."""
    f = open(RUN / "remanso-menu.lock", "a+")
    limite = time.monotonic() + 3
    avisado = False
    while True:
        try:
            fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
            break
        except BlockingIOError:
            f.seek(0)
            pid, _, otro = f.read().partition("\n")
            if pid.isdigit() and not avisado:
                avisado = True
                try:
                    os.kill(int(pid), signal.SIGTERM)
                except ProcessLookupError:
                    pass
                if otro == nombre:
                    return None
            if time.monotonic() > limite:
                return None
            time.sleep(0.02)
    f.seek(0)
    f.truncate()
    f.write(f"{os.getpid()}\n{nombre}")
    f.flush()
    return f


def pantalla():
    """La pantalla en uso. Se le pregunta a Hyprland directo: lanzar hyprctl tarda diez veces más."""
    try:
        with socket.socket(socket.AF_UNIX) as s:
            s.settimeout(1)
            s.connect(str(RUN / "hypr" / os.environ["HYPRLAND_INSTANCE_SIGNATURE"] / ".socket.sock"))
            s.sendall(b"j/monitors")
            return next((m["name"] for m in json.loads(s.makefile("rb").read()) if m.get("focused")), "")
    except (OSError, ValueError, KeyError):
        pass
    try:
        r = subprocess.run(["hyprctl", "monitors", "-j"], capture_output=True, text=True, timeout=2)
        return next((m["name"] for m in json.loads(r.stdout) if m.get("focused")), "")
    except (OSError, ValueError, KeyError, subprocess.SubprocessError):
        return ""


def corre():
    """Si el proceso del agua ya está abierto (un menú que se acaba de cerrar, o el lanzador)"""
    busca = b"\0".join((b"qs", b"-p", os.fsencode(AGUA), b""))
    for p in Path(os.environ.get("PROC") or "/proc").glob("[0-9]*/cmdline"):
        try:
            if p.read_bytes() == busca:
                return True
        except OSError:
            pass
    return False


def pide(ruta):
    """Abre la poza: en el proceso de Remanso si ya corre, o en uno nuevo"""
    mon = pantalla()
    callado = {"stdin": subprocess.DEVNULL, "stdout": subprocess.DEVNULL, "stderr": subprocess.DEVNULL}
    for _ in range(3):
        if not corre():
            break
        try:
            if subprocess.run(["qs", "-p", AGUA, "ipc", "call", "alejo", "menu", ruta, mon], timeout=3, **callado).returncode == 0:
                return
        except subprocess.TimeoutExpired:
            pass
        time.sleep(0.15)   # se estaba cerrando, o todavía está abriendo
    subprocess.Popen(["qs", "-p", AGUA], start_new_session=True,
                     env={**os.environ, "ALEJO_ABRIR": "menu", "ALEJO_MENU": ruta, "ALEJO_MON": mon}, **callado)


def pregunta(lee):
    """Abre la poza, le manda lo que devuelva lee() y espera. Devuelve la respuesta, {} si se cerró sin contestar
    o None si no llegó a abrir. Lee después de pedirla: mientras abre, el guion prepara sus filas."""
    ruta = RUN / f"remanso-menu-{os.getpid()}.sock"
    ruta.unlink(missing_ok=True)
    mascara = os.umask(0o177)   # el socket, solo para ti; después la de antes, que la heredan las apps del lanzador
    with socket.socket(socket.AF_UNIX) as s:
        try:
            try:
                s.bind(str(ruta))
            finally:
                os.umask(mascara)
            s.listen(1)
            pide(str(ruta))
            datos = lee()
            if not select.select([s], [], [], ESPERA)[0]:
                return None
            c, _ = s.accept()
        except OSError:
            return None
        finally:
            ruta.unlink(missing_ok=True)
    with c:
        try:
            c.sendall(json.dumps(datos).encode() + b"\n")
            r = c.makefile("rb").readline()
            return json.loads(r) if r else {}
        except (OSError, ValueError):
            return {}


def con_rofi(argv, entrada):
    if subprocess.run(["pkill", "-x", "rofi"], stdout=subprocess.DEVNULL).returncode == 0:
        time.sleep(0.3)   # un rofi abierto no deja abrir otro
    try:
        return subprocess.run(["rofi", *argv], input=entrada).returncode
    except FileNotFoundError:
        return 1


def main(argv):
    try:
        nombre = opciones(argv).get("-p", "")
    except ValueError as e:
        print(f"menu-remanso: no conozco la opción {e}", file=sys.stderr)
        return 2
    entrada, datos = None, None

    def lee():
        nonlocal entrada, datos
        entrada = b"" if sys.stdin.isatty() else sys.stdin.buffer.read()
        datos = leer(argv, entrada)
        return datos

    def corta(*_):
        raise Cancelado
    for s in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
        signal.signal(s, corta)
    try:
        cerrojo = turno(nombre)
        if cerrojo is None:
            return 1
        r = pregunta(lee)
        if r is None:
            cerrojo.close()
            if entrada is None:
                lee()
            return con_rofi(argv, entrada)
    except Cancelado:
        return 1
    codigo, n = r.get("codigo", 1), r.get("fila", -1)
    if codigo not in (0, 10, 11):
        return 1
    hay = 0 <= n < len(datos["filas"])
    if codigo == 0 and not hay and not datos["libre"]:
        return 1
    if "-format" in argv:
        sale = str(n if hay else -1)
    else:
        sale = datos["filas"][n]["t"] if hay else r.get("texto", "")
    sys.stdout.buffer.write(sale.encode("utf-8", "surrogateescape") + b"\n")
    return codigo


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

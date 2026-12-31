#!/usr/bin/env bash
# Al guardar un archivo .lua de ~/.config/hypr, Hyprland vuelve a cargar la configuración (él solo vigila hyprland.lua).
# Espera los avisos del sistema (inotify), así que en reposo no gasta nada. Termina cuando se cierra Hyprland.
RUN="${XDG_RUNTIME_DIR:-/run/user/$UID}"; SIG="${HYPRLAND_INSTANCE_SIGNATURE:-}"
[[ -n "$SIG" ]] || exit 0
exec 9>"$RUN/remanso-recarga-$SIG.lock"; flock -n 9 || exit 0      # uno por sesión
exec python3 - "${XDG_CONFIG_HOME:-$HOME/.config}/hypr" "$RUN/hypr/$SIG/.socket2.sock" <<'P'
import ctypes, os, select, socket, struct, subprocess, sys
raiz, enchufe = os.path.realpath(sys.argv[1]), sys.argv[2]
libc = ctypes.CDLL(None, use_errno=True)
GUARDADO, MOVIDO, CREADO, BORRADO, CARPETA = 0x8, 0xC0, 0x100, 0x200, 0x40000000
avisos = libc.inotify_init1(os.O_NONBLOCK | os.O_CLOEXEC)
carpetas = {}

def vigila(d):
    for ruta, _, _ in os.walk(d):
        n = libc.inotify_add_watch(avisos, os.fsencode(ruta), GUARDADO | MOVIDO | CREADO | BORRADO)
        if n >= 0:
            carpetas[n] = ruta

def lee():
    """Lee los avisos pendientes y dice si alguno es de un .lua. Una carpeta nueva también se vigila."""
    try:
        b = os.read(avisos, 65536)
    except BlockingIOError:
        return False
    toca = i = 0
    while i < len(b):
        n, que, _, largo = struct.unpack_from("iIII", b, i)
        nombre = os.fsdecode(b[i + 16:i + 16 + largo].rstrip(b"\0"))
        i += 16 + largo
        if que & CARPETA:
            if que & (CREADO | MOVIDO) and n in carpetas:
                vigila(os.path.join(carpetas[n], nombre))
                toca = 1
        elif nombre.endswith(".lua") and not que & CREADO:   # al crearlo aún está vacío: cuenta cuando se guarda
            toca = 1
    return bool(toca)

vigila(raiz)
hypr = socket.socket(socket.AF_UNIX)
hypr.connect(enchufe)
while True:
    listos = select.select([avisos, hypr], [], [])[0]
    if hypr in listos and not hypr.recv(65536):
        break                                                # Hyprland se cerró
    if avisos in listos and lee():
        while select.select([avisos], [], [], 0.3)[0]:       # si se guardan varios, una sola recarga
            lee()
        subprocess.run(["hyprctl", "reload"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
P

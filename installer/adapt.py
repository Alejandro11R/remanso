#!/usr/bin/env python3
"""Ajusta una COPIA de la config a este PC. Uso: adapt.py CARPETA_COPIA HOME propio|generico [idioma]"""
import glob, json, os, re, subprocess, sys
from pathlib import Path
copia, home, perfil = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
ES = (sys.argv[4:] or ["es"])[0].startswith("es")
SYS = os.environ.get("SYSFS", "/sys")            # solo cambia en las pruebas
leer = lambda p: Path(p).read_text().strip() if os.path.exists(p) else ""


def cambia(p, patron, nuevo):
    s = p.read_text()
    s2, n = re.subn(patron, lambda _: nuevo, s, flags=re.S)
    if not n: sys.exit(f"adapt.py: no encontré lo que debía cambiar en {p}")
    p.write_text(s2)


for f in copia.rglob("*"):                        # rutas de mi usuario -> las de este
    if f.is_file() and not f.is_symlink():
        b = f.read_bytes()
        if b"@HOME@" in b and b"\0" not in b[:4000]:
            f.write_bytes(b.replace(b"@HOME@", home.encode()))
if perfil == "propio":
    sys.exit()

# Pantallas: Hyprland las detecta solo (regla automática en base/monitors.lua)
(copia/"hypr/monitors.lua").write_text("-- Pantallas automáticas. Para acomodarlas: nwg-displays\n")
for n in ("monitors.conf", "workspaces.conf"):
    (copia/"hypr"/n).unlink(missing_ok=True)
p = copia/"hypr/custom/workspaces.lua"
p.write_text(re.sub(r'(?m)^hl\.workspace_rule\(\{[^}]*monitor = [^}]*\}\)\n*', '', p.read_text()))

# Teclado: el que la persona ya usa
def corre(*a):
    try: return subprocess.run(a, capture_output=True, text=True, timeout=5).stdout
    except (OSError, subprocess.TimeoutExpired): return ""
def teclado():
    limpio = lambda x: x if re.fullmatch(r"[A-Za-z0-9_,()-]*", x or "") else ""
    estado = Path(os.environ.get("XDG_STATE_HOME") or f"{home}/.local/state")/"alejodots/files"
    if not estado.exists():                       # si ya estaba alejo dots, el de la sesión es el que él puso
        r = {}
        for k in ("layout", "variant"):
            try: r[k] = limpio(json.loads(corre("hyprctl", "getoption", f"input:kb_{k}", "-j")).get("str", ""))
            except (ValueError, AttributeError): r[k] = ""
        if r["layout"] and r["layout"] != "us" or r["variant"]: return r["layout"], r["variant"]
    s = corre("localectl", "status")
    v = {k: limpio((re.search(rf"X11 {k}: *(\S+)", s) or ["", ""])[1]) for k in ("Layout", "Variant")}
    if v["Layout"]: return v["Layout"], v["Variant"]
    mapa = {"la-latin1": "latam", "uk": "gb", "br-abnt2": "br", "jp106": "jp", "de-latin1": "de", "sv-latin1": "se", "pl2": "pl", "ruwin_alt_sh-UTF-8": "ru"}
    m = re.search(r'^KEYMAP="?([\w-]+)', leer(os.environ.get("VCONSOLE", "/etc/vconsole.conf")), re.M)
    m = m[1] if m else "us"
    return mapa.get(m) or (m[:2] if re.match(r"(us|es|fr|de|it|pt|br|pl|ru|dk|no|fi|se|cz|hu|tr|ch|be|nl|gr)\b", m) else "us"), ""
p, (disp, var) = copia/"hypr/custom/keyboard.lua", teclado()
cambia(p, r'kb_layout = "[^"]*"', f'kb_layout = "{disp}"'); cambia(p, r'kb_variant = "[^"]*"', f'kb_variant = "{var}"')

cambia(copia/"hypr/alejo/opencode.lua", r'size = "1032 1800"', 'size = "1000 650"')
cambia(copia/"hypr/alejo/opencode.lua", r'size = "900 1200"', 'size = "900 600"')

# Gráfica: los drivers de Intel y AMD se detectan solos
p = copia/"hypr/custom/env.lua"
cambia(p, r'\n-- -{20,}\n--  GPU Intel.*', '\n')
if {leer(x) for x in glob.glob(SYS + "/class/drm/card*/device/vendor")} == {"0x10de"} and os.path.exists("/proc/driver/nvidia"):
    p.write_text(p.read_text() + 'hl.env("LIBVA_DRIVER_NAME", "nvidia")\nhl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")\nhl.env("NVD_BACKEND", "direct")\n')
try: idiomas = subprocess.run(["locale", "-a"], capture_output=True, text=True).stdout.lower()
except OSError: idiomas = ""
if "en_us.utf8" not in idiomas:                   # si no está ese idioma, se usa el del sistema
    cambia(p, r'hl\.env\("(LANG|LC_ALL|LANGUAGE)"[^\n]*\n', '')

# Barra: una sola en todas las pantallas, con lo que este PC tiene
jl = lambda q: json.loads(re.sub(r'^\s*//.*$', '', q.read_text(), flags=re.M))
def guardar(q, d): q.write_text("// Generado por el instalador para este PC\n" + json.dumps(d, indent=2, ensure_ascii=False) + "\n")
q = copia/"waybar/configs/Catppuccin-Pills.modules.jsonc"
m = jl(q)
m["hyprland/workspaces"]["persistent-workspaces"] = {"*": 4}
if "k10temp" in {leer(x) for x in glob.glob(SYS + "/class/hwmon/hwmon*/name")}:
    m["temperature"]["hwmon-name"] = "k10temp"
if not glob.glob(SYS + "/class/backlight/*"):
    m["group/sensors"]["modules"].remove("backlight")
guardar(q, m)
q = copia/"waybar/configs/Catppuccin-Pills.jsonc"
barra = jl(q)[0]
del barra["output"]
def falta(mod):                                  # módulos que dependen de un programa propio que aquí no está
    ruta = re.search(r'\$HOME/([^"\s]+)', str(m.get(mod, {}).get("exec", "")))
    return bool(ruta) and not os.path.exists(f"{home}/{ruta.group(1)}") and not (copia/"bin"/os.path.basename(ruta.group(1))).exists()
fuera = {x for x in barra["modules-right"] if x.startswith("custom/") and falta(x)}
if not glob.glob(SYS + "/class/power_supply/BAT*"): fuera.add("battery")
barra["modules-right"] = [x for x in barra["modules-right"] if x not in fuera]
guardar(q, [barra])

# Textos de la barra en inglés
if not ES:
    for q in (copia/"waybar/configs/Catppuccin-Pills.modules.jsonc", copia/"waybar/configs/Catppuccin-Pills.jsonc"):
        x = q.read_text()
        for a, b in (("Clic Izquierdo: Lanzador Rofi", "Left click: launcher"), ("Clic Derecho: Overview Quickshell", "Right click: overview"), ("Clic Izq: Play/Pausa", "Left: play/pause"),
                     ("Clic Der: Siguiente", "Right: next"), ("Clic Central: Anterior", "Middle: previous"), ("Scroll: Volumen", "Scroll: volume"), ("Batería llena", "Battery full"),
                     ("Desconectado", "Disconnected"), ("Conectado", "Connected"), ("Menú de Apagado / Salida", "Power menu")):
            x = x.replace(a, b)
        q.write_text(x)

# Cargador: su nombre cambia en cada laptop
red = next((x for x in glob.glob(SYS + "/class/power_supply/*") if leer(x + "/type") == "Mains"), None)
if red:
    cambia(copia/"hypr/scripts/AutoPowerProfile.sh", r'/sys/class/power_supply/ADP1', "/sys/class/power_supply/" + os.path.basename(red))

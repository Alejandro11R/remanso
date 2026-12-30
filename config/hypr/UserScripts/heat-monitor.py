#!/usr/bin/env python3
"""Anota cada 30 s la temperatura y los programas que más gastan, y avisa si el calor dura.
   Datos: ~/.local/state/heat-monitor/AAAA-MM-DD.jsonl (se borran a los 14 días). Reporte: comando `heat-report`.
   Si el calor sigue, quita efectos del escritorio y los devuelve cuando se enfría (ver «Efectos según el calor»)."""
import glob, json, os, shutil, subprocess, time
from pathlib import Path

CADA, LIMITE, SEGUIDAS = 30, 90, 6          # aviso: 6 lecturas (3 min) con 90 °C o más
REARMAR, REPETIR = 85, 3600                  # vuelve a avisar si bajó de 85 °C, o tras 1 hora
DIR = Path.home() / ".local/state/heat-monitor"
HZ = os.sysconf("SC_CLK_TCK")
def _es():
    try: l = (Path.home() / ".config/alejodots/language").read_text().strip()
    except OSError: l = ""
    return (l or os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "en").startswith("es")
ES = _es()
tr = lambda es, en: es if ES else en
INTERPRETES = ("python", "node", "bun", "java", "bash", "sh", "zsh")


def leer(p, d=""):
    try:
        with open(p) as f: return f.read().strip()
    except OSError: return d


def sensor():
    for h in glob.glob("/sys/class/hwmon/hwmon*"):
        if leer(h + "/name") in ("coretemp", "k10temp"): return h + "/temp1_input"


def nombre(pid, comm):
    """Para python/node/etc. muestra el archivo que ejecutan, sin argumentos (pueden traer datos privados)."""
    base = comm.lower()
    if base.startswith(INTERPRETES) and not base.startswith("bunx"):
        for a in leer(f"/proc/{pid}/cmdline").split("\0")[1:6]:
            if a and not a.startswith("-") and "/" in a and " " not in a and len(a) < 300:
                return f"{comm}: {os.path.basename(a)}"
    return comm


def foto():
    r = {}
    for pid in filter(str.isdigit, os.listdir("/proc")):
        s = leer(f"/proc/{pid}/stat")
        if not s: continue
        i, j = s.index("("), s.rindex(")")
        c = s[j+2:].split()
        r[(pid, c[19])] = (int(c[11]) + int(c[12]), s[i+1:j])
    return r


def total():
    v = list(map(int, leer("/proc/stat").split("\n")[0].split()[1:9]))
    return sum(v), v[3] + v[4]


def avisar(prom, quien):
    subprocess.run(["notify-send", "-u", "normal", "-a", tr("Vigía de calor", "Heat monitor"), "-i", "dialog-warning",
                    tr(f"El PC lleva 3 minutos a {prom:.0f} °C", f"The PC has been at {prom:.0f} °C for 3 minutes"),
                    tr(f"Lo que más gasta: {quien}\nSUPER+F3 activa el modo de trabajo pesado", f"Using the most: {quien}\nSUPER+F3 turns on heavy work mode")],
                   stderr=subprocess.DEVNULL, timeout=10, check=False)


# ---------- Efectos según el calor ----------
# (°C, lecturas seguidas de 30 s): 88 °C 2 minutos quita desenfoque y sombras; 92 °C 1 minuto, también las animaciones y la gelatina.
# Vuelven con 80 °C o menos durante 3 minutos. «remanso calor apagar» lo desactiva.
SUBE1, SUBE2, BAJA = (88, 4), (92, 2), (80, 6)
CFG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
RUN = Path(os.environ.get("XDG_RUNTIME_DIR") or "/tmp")
APAGADO, ESTADO = CFG / "alejodots/heat-effects", RUN / "alejodots-heat.json"
QUITA = {1: ("blur", "shadow"), 2: ("blur", "shadow", "animations", "wobble")}
OPCION = {"blur": "decoration:blur:enabled", "shadow": "decoration:shadow:enabled", "animations": "animations:enabled", "wobble": "decoration:wobble:enabled"}
LUA = {"blur": "decoration = { blur = { enabled = %s } }", "shadow": "decoration = { shadow = { enabled = %s } }", "animations": "animations = { enabled = %s }", "wobble": "decoration = { wobble = { enabled = %s } }"}
NOMBRE = {"blur": tr("el desenfoque", "blur"), "shadow": tr("las sombras", "shadows"), "animations": tr("las animaciones", "animations"), "wobble": tr("la gelatina", "the wobble")}


def nivel(temps, antes):
    """0 normal, 1 caliente, 2 muy caliente. temps: últimas lecturas, la más nueva al final."""
    def seguidas(lim, n, arriba=True):
        return len(temps) >= n and all(t >= lim if arriba else t <= lim for t in temps[-n:])
    if seguidas(*SUBE2): return 2
    if seguidas(*SUBE1): return max(antes, 1)
    if antes and seguidas(*BAJA, arriba=False): return 0
    return antes


def hypr(*a):
    """hyprctl en la sesión abierta más nueva (el servicio puede venir de una sesión anterior)."""
    env = dict(os.environ)
    socks = sorted(RUN.glob("hypr/*/.socket.sock"), key=lambda p: p.stat().st_mtime)
    if socks: env["HYPRLAND_INSTANCE_SIGNATURE"] = socks[-1].parent.name
    try:
        r = subprocess.run(["hyprctl", *a], capture_output=True, text=True, timeout=10, env=env)
    except (OSError, subprocess.TimeoutExpired): return None
    return r.stdout if r.returncode == 0 else None


def opcion(nombre, clave="bool"):
    try: return json.loads(hypr("getoption", nombre, "-j") or "")[clave]
    except (ValueError, KeyError, TypeError): return None


def poner(e, si):
    return (hypr("eval", "hl.config({ %s })" % (LUA[e] % ("true" if si else "false"))) or "").strip() == "ok"


def avisa(titulo, texto):
    try: subprocess.run(["notify-send", "-u", "low", "-a", tr("Vigía de calor", "Heat monitor"), "-i", "temperature-high" if "calor" in titulo.lower() or "hot" in titulo.lower() else "temperature-normal",
                        titulo, texto], stderr=subprocess.DEVNULL, timeout=10, check=False)
    except (OSError, subprocess.TimeoutExpired): pass


def lista(xs):
    xs = [NOMBRE[x] for x in xs]
    return xs[0] if len(xs) == 1 else ", ".join(xs[:-1]) + tr(" y ", " and ") + xs[-1]


def cuidar(temps, est):
    """Quita o devuelve efectos. est = {"nivel": n, "quitados": [...]}; solo devuelve lo que quitó él mismo."""
    n = nivel(temps, est["nivel"]) if leer(APAGADO) != "off" else 0
    if n:
        # Cada vuelta: si una recarga de la configuración los devolvió, se quitan otra vez (sin aviso)
        nuevos = [e for e in QUITA[n] if opcion(OPCION[e]) and poner(e, False)]
        est["quitados"] += [e for e in nuevos if e not in est["quitados"]]
        if n > est["nivel"] and nuevos:
            avisa(tr("Hace calor", "It is hot"), tr(f"Quité {lista(nuevos)} para que el PC trabaje menos. Vuelven solos cuando se enfríe.",
                                                    f"I turned off {lista(nuevos)} so the PC works less. They come back when it cools down."))
    elif est["quitados"] and "ligero" in leer(RUN / "alejodots-ambiente.json"):
        pass                                     # en el ambiente Ligero los efectos siguen apagados; vuelven al salir de él
    elif est["quitados"]:
        # Lo que se puso a mano manda: modo trabajo pesado (SUPER+F3), modo juego (sin bordes redondos) y Eco (sin desenfoque)
        pesado, juego = (RUN / "heavy-work-mode").exists(), opcion("decoration:rounding", "int") == 0
        eco = subprocess.run([str(Path(__file__).resolve().parent / "perfil-energia.sh"), "get"], capture_output=True, text=True).stdout.strip() == "power-saver"
        vuelven = [e for e in est["quitados"] if not (pesado or juego or (e == "blur" and eco)) and poner(e, True)]
        if vuelven:
            avisa(tr("Ya se enfrió", "Cooled down"), tr(f"Volvieron {lista(vuelven)}.", f"{lista(vuelven).capitalize()} came back."))
        est["quitados"] = []
    est["nivel"] = n
    ESTADO.write_text(json.dumps(est))


def main():
    DIR.mkdir(parents=True, exist_ok=True)
    try: est = json.loads(ESTADO.read_text()); est["nivel"], est["quitados"]
    except (OSError, ValueError, KeyError, TypeError): est = {"nivel": 0, "quitados": []}
    temps = []
    t_in = sensor()
    fren = "/sys/devices/system/cpu/cpu0/thermal_throttle/package_throttle_total_time_ms"
    antes, (tot0, lib0), f0 = foto(), total(), int(leer(fren, "0") or 0)
    ult, armado, ultimo_aviso = [], True, 0
    while True:
        time.sleep(CADA)
        ahora, (tot, lib), f = foto(), total(), int(leer(fren, "0") or 0)
        d = max(1, tot - tot0)
        prog, agentes = {}, 0.0
        for k, (t, comm) in ahora.items():
            x = t - antes.get(k, (0, ""))[0]
            if x * 100 / d < 0.5: continue
            p = x * 100 / d
            n = nombre(k[0], comm)
            prog[n] = prog.get(n, 0) + p
            if "herdr-server" in leer(f"/proc/{k[0]}/cgroup"): agentes += p
        uso = 100 * (1 - (lib - lib0) / d)
        # Lo que nació y murió entre dos lecturas no se puede atribuir a nadie
        prog[tr("(programas cortos y sistema)", "(short-lived programs and system)")] = max(0, uso - sum(prog.values()))
        top = dict(sorted(((a, round(b, 1)) for a, b in prog.items()), key=lambda z: -z[1])[:8])
        temp = int(leer(t_in, "0") or 0) / 1000 if t_in else 0
        linea = {"t": int(time.time()), "temp": round(temp), "uso": round(uso), "carga": round(os.getloadavg()[0], 1),
                 "mhz": int(leer("/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq", "0") or 0) // 1000,
                 "freno_ms": max(0, f - f0), "agentes": round(agentes), "top": top}
        arch = DIR / time.strftime("%Y-%m-%d.jsonl")
        nuevo = not arch.exists()
        with open(arch, "a") as h: h.write(json.dumps(linea, ensure_ascii=False) + "\n")
        if nuevo:
            for v in DIR.glob("*.jsonl"):
                if time.time() - v.stat().st_mtime > 14 * 86400: v.unlink(missing_ok=True)
        temps = (temps + [linea["temp"]])[-10:]
        try: cuidar(temps, est)
        except Exception as e: print("efectos:", e, flush=True)   # nunca detiene el vigía
        ult = (ult + [linea])[-SEGUIDAS:]
        if temp < REARMAR: armado = True
        if len(ult) == SEGUIDAS and all(x["temp"] >= LIMITE for x in ult) and (armado or time.time() - ultimo_aviso > REPETIR):
            s = {}
            for x in ult:
                for a, b in x["top"].items():
                    if not a.startswith("("): s[a] = s.get(a, 0) + b / SEGUIDAS
            m = sorted(s.items(), key=lambda z: -z[1])[:3]
            try: avisar(sum(x["temp"] for x in ult) / SEGUIDAS, ", ".join(f"{a} {b:.0f} %" for a, b in m))
            except (OSError, subprocess.TimeoutExpired): pass
            armado, ultimo_aviso = False, time.time()
        antes, tot0, lib0, f0 = ahora, tot, lib, f


if __name__ == "__main__":
    main()

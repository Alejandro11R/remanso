#!/usr/bin/env python3
"""Mundos según la hora: un fondo para la mañana, el día, la tarde y la noche (remanso mundos).

mundos-hora.py                        dice qué hay en cada momento
mundos-hora.py --json                 lo mismo, para la ventana Personalizar
mundos-hora.py encender | apagar
mundos-hora.py MOMENTO [HH:MM] [FONDO]   cambia la hora o el fondo de un momento
mundos-hora.py iniciar                al entrar a la sesión: pone el reloj y el momento, si está encendido
mundos-hora.py aplicar                lo llama el reloj (un temporizador de systemd, sin nada corriendo entre medio)
"""
import datetime, fcntl, json, os, re, subprocess, sys, time
from pathlib import Path

HOME = Path.home()
CFG = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config")
US = CFG / "hypr/UserScripts"
CONF = CFG / "alejodots/mundos-hora.json"
PUESTO = Path(os.environ.get("XDG_STATE_HOME") or HOME / ".local/state") / "alejodots/mundos-hora"
RELOJ = "remanso-mundos"
MOMENTOS = (("manana", "06:00", "04-lavender.jpg", "Mañana", "Morning"), ("dia", "11:00", "07-sea.jpg", "Día", "Day"),
            ("tarde", "17:00", "01-sunset.jpg", "Tarde", "Evening"), ("noche", "19:30", "02-night.jpg", "Noche", "Night"))
ORDEN = [m[0] for m in MOMENTOS]
PALABRAS = {"mañana": "manana", "morning": "manana", "día": "dia", "day": "dia", "evening": "tarde", "night": "noche", **{m: m for m in ORDEN}}
EXT = (".jpg", ".jpeg", ".png", ".webp")
HORA = re.compile(r"([01]\d|2[0-3]):[0-5]\d")
ahora = datetime.datetime.now
pausa = time.sleep


def leer(p):
    try:
        return p.read_text(encoding="utf8").strip()
    except (OSError, ValueError):
        return ""


ES = (leer(CFG / "alejodots/language") or os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "en").startswith("es")


def t(es, en):
    return es if ES else en


def nombre(m):
    return next(t(x[3], x[4]) for x in MOMENTOS if x[0] == m)


def corre(*a):
    try:
        return subprocess.run(a, capture_output=True, text=True, timeout=60)
    except (OSError, subprocess.TimeoutExpired):
        return None


def carpeta():
    r = corre("xdg-user-dir", "PICTURES")
    return Path((r.stdout.strip() if r else "") or HOME / "Pictures") / "wallpapers"


def ruta(fondo):
    return carpeta() / os.path.expanduser(fondo)      # una ruta completa gana sobre la carpeta


def escribir(p, texto):
    p.parent.mkdir(parents=True, exist_ok=True)
    tmp = p.with_name(p.name + ".tmp")
    tmp.write_text(texto + "\n", encoding="utf8")
    os.replace(tmp, p)


def cargar():
    """La configuración; lo que falte o esté dañado queda como de fábrica."""
    try:
        d = json.loads(leer(CONF) or "{}")
    except ValueError:
        d = {}
    d = d if isinstance(d, dict) else {}
    ms = d.get("momentos") if isinstance(d.get("momentos"), dict) else {}
    c = {"encendido": d.get("encendido") is True, "momentos": {}}
    for m, h, f, *_ in MOMENTOS:
        x = ms.get(m) if isinstance(ms.get(m), dict) else {}
        c["momentos"][m] = {"hora": x["hora"] if HORA.fullmatch(str(x.get("hora"))) else h,
                            "fondo": x["fondo"] if isinstance(x.get("fondo"), str) and x["fondo"] else f}
    if not en_orden(c):
        for m, h, *_ in MOMENTOS:
            c["momentos"][m]["hora"] = h
    return c


def en_orden(c):
    hs = [c["momentos"][m]["hora"] for m in ORDEN]
    return all(a < b for a, b in zip(hs, hs[1:]))


def guardar(c):
    escribir(CONF, json.dumps(c, ensure_ascii=False, indent=1))


def momento(c):
    """(momento, marca): la marca lleva el día en que empezó, así la noche no empieza otra vez a medianoche."""
    n = ahora()
    hm = n.strftime("%H:%M")
    pasados = [m for m in ORDEN if c["momentos"][m]["hora"] <= hm]
    if not pasados:
        n -= datetime.timedelta(days=1)
    m = pasados[-1] if pasados else ORDEN[-1]
    return m, f"{n:%Y-%m-%d} {m}"


def pantalla_completa():
    """¿Hay algo en pantalla completa (no solo maximizado) en un espacio que se ve?"""
    try:
        vistos = {x for m in json.loads(corre("hyprctl", "monitors", "-j").stdout)
                  for x in (m["activeWorkspace"]["id"], (m.get("specialWorkspace") or {}).get("id")) if x}
        return any(v.get("fullscreen", 0) >= 2 and v["workspace"]["id"] in vistos for v in json.loads(corre("hyprctl", "clients", "-j").stdout))
    except (AttributeError, KeyError, TypeError, ValueError):
        return False


def aplicar(forzar=False):
    """Pone el fondo del momento, una sola vez por momento: uno puesto a mano se queda hasta el siguiente."""
    base = Path(os.environ.get("XDG_RUNTIME_DIR") or "/tmp")
    with open(base / "remanso-mundos.lock", "w") as cerrojo:
        try:
            fcntl.flock(cerrojo, fcntl.LOCK_EX | (0 if forzar else fcntl.LOCK_NB))
        except OSError:
            return 0                                  # ya hay uno esperando: pondrá el momento que toque
        while True:
            c = cargar()                              # se relee: mientras esperaba pudo cambiar
            m, marca = momento(c)
            if not c["encendido"] or (not forzar and leer(PUESTO) == marca):
                return 0
            if forzar or not pantalla_completa():
                break
            pausa(30)
        f = ruta(c["momentos"][m]["fondo"])
        if not f.is_file():
            print(t(f"No encuentro el fondo {f.name}: el escritorio queda como está.", f"The wallpaper {f.name} is missing: the desktop stays as it is."))
            return 1
        try:
            r = subprocess.run(["bash", str(US / "wallpaper-picker.sh"), "pon", str(f), "--todas"]).returncode
        except OSError:
            r = 1
        if r == 0:
            escribir(PUESTO, marca)
        return r


def reloj(c):
    corre("systemctl", "--user", "stop", RELOJ + ".timer")
    corre("systemctl", "--user", "reset-failed", RELOJ + ".service", RELOJ + ".timer")
    if not c["encendido"]:
        return True
    entorno = [f"--setenv={v}={os.environ[v]}" for v in ("HYPRLAND_INSTANCE_SIGNATURE", "WAYLAND_DISPLAY", "PATH") if os.environ.get(v)]
    horas = [f"--on-calendar=*-*-* {x['hora']}:00" for x in c["momentos"].values()]
    r = corre("systemd-run", "--user", "--quiet", "--collect", f"--unit={RELOJ}", "--timer-property=AccuracySec=20s", *entorno, *horas,
              sys.executable, str(Path(__file__).resolve()), "aplicar")
    return r is not None and r.returncode == 0


def cambiar(m, args):
    c = cargar()
    x, antes = c["momentos"][m], c["momentos"][m]["fondo"]
    for a in args:
        if re.fullmatch(r"\d?\d:\d\d", a):
            a = a.zfill(5)
            if not HORA.fullmatch(a):
                print(t(f"{a} no es una hora.", f"{a} is not a time."))
                return 2
            x["hora"] = a
            continue
        f = ruta(a)
        if not f.is_file():
            f = next((g for g in (f.with_name(f.name + e) for e in EXT) if g.is_file()), None)
        if f is None or f.suffix.lower() not in EXT:
            print(t(f"No encuentro el fondo {a} en {carpeta()}.", f"There is no wallpaper {a} in {carpeta()}."))
            return 2
        x["fondo"] = str(f.relative_to(carpeta())) if f.is_relative_to(carpeta()) else str(f.absolute())
    if not en_orden(c):
        print(t("Las horas van en orden: mañana, día, tarde y noche.", "The times go in order: morning, day, evening and night."))
        return 2
    guardar(c)
    if c["encendido"]:
        if any(":" in a for a in args) and not reloj(c):
            print(t("No pude poner el reloj de systemd.", "Could not set the systemd clock."))
            return 1
        if x["fondo"] != antes and momento(c)[0] == m:
            return aplicar(forzar=True)
    return 0


def estado(c):
    m, _ = momento(c)
    print(t("Mundos según la hora: ", "Worlds by the hour: ") + (t("encendido", "on") if c["encendido"] else t("apagado", "off")))
    for k in ORDEN:
        x = c["momentos"][k]
        falta = "" if ruta(x["fondo"]).is_file() else t("  (no existe)", "  (missing)")
        print(f"  {'•' if k == m else ' '} {x['hora']}  {nombre(k):<8} {x['fondo']}{falta}")
    print("  " + t("Uso: remanso mundos [encender|apagar]  ·  remanso mundos tarde [17:30] [fondo.jpg]",
                   "Usage: remanso worlds [on|off]  ·  remanso worlds evening [17:30] [wallpaper.jpg]"))
    return 0


def main(args):
    c = cargar()
    if not args:
        return estado(c)
    o = args[0].lower()
    if args == ["--json"]:
        print(json.dumps({"encendido": c["encendido"], "ahora": momento(c)[0], "carpeta": str(carpeta()),
                          "momentos": [{"id": k, "nombre": nombre(k), "hora": c["momentos"][k]["hora"], "ruta": str(ruta(c["momentos"][k]["fondo"]))} for k in ORDEN]},
                         ensure_ascii=False))
        return 0
    if args == ["aplicar"]:
        return aplicar()
    if args == ["iniciar"]:
        if c["encendido"]:
            reloj(c)
            return aplicar()
        return 0
    if len(args) == 1 and o in ("encender", "on", "apagar", "off"):
        c["encendido"] = o in ("encender", "on")
        guardar(c)
        bien = reloj(c)
        if not bien:
            print(t("No pude poner el reloj de systemd: el fondo cambiará solo al entrar a la sesión.",
                    "Could not set the systemd clock: the wallpaper will only change when you log in."))
        r = aplicar(forzar=True) if c["encendido"] else 0
        print(t("Mundos según la hora: ", "Worlds by the hour: ") + (t("encendido", "on") if c["encendido"] else t("apagado", "off")))
        return r or (0 if bien else 1)
    if o in PALABRAS and len(args) in (2, 3):
        return cambiar(PALABRAS[o], args[1:])
    print(t("Uso: remanso mundos [encender|apagar]  ·  remanso mundos tarde [17:30] [fondo.jpg]",
            "Usage: remanso worlds [on|off]  ·  remanso worlds evening [17:30] [wallpaper.jpg]"))
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

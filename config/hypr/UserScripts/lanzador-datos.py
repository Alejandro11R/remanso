#!/usr/bin/env python3
"""Lo que muestra el lanzador: las ventanas abiertas y las aplicaciones, con las que más abres primero.

lanzador-datos.py            escribe {"ventanas": [...], "apps": [...]}
lanzador-datos.py uso ID     anota que abriste esa aplicación
"""
import json
import os
import re
import shutil
import subprocess
import sys
import unicodedata
from pathlib import Path

CASA = Path.home()
CFG = Path(os.environ.get("XDG_CONFIG_HOME") or CASA / ".config")
USOS = Path(os.environ.get("XDG_CACHE_HOME") or CASA / ".cache") / "alejodots/lanzador-usos.json"


def idioma():
    try:
        i = (CFG / "alejodots/language").read_text().strip()
    except OSError:
        i = ""
    i = i or os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "en"
    return re.split(r"[_.@]", i)[0]


def llano(t):
    return "".join(c for c in unicodedata.normalize("NFD", t) if not unicodedata.combining(c)).lower()


def usos_rofi():
    """La primera vez sigue la cuenta que llevaba rofi: líneas "174 brave.desktop"."""
    try:
        pares = [ln.split(" ", 1) for ln in (USOS.parent.parent / "rofi3.druncache").read_text(errors="replace").splitlines()]
    except OSError:
        return {}
    return {p[1].strip(): int(p[0]) for p in pares if len(p) == 2 and re.fullmatch("[0-9]{1,9}", p[0])}


def usos():
    try:
        d = json.loads(USOS.read_text())
    except FileNotFoundError:
        return usos_rofi()
    except (OSError, ValueError):
        return {}
    return {k: v for k, v in d.items() if type(v) is int} if isinstance(d, dict) else {}


def anota(ident):
    d = usos()
    d[ident] = d.get(ident, 0) + 1
    USOS.parent.mkdir(parents=True, exist_ok=True)
    parte = USOS.with_suffix(f".{os.getpid()}")
    parte.write_text(json.dumps(d, ensure_ascii=False))
    parte.replace(USOS)


def ventanas():
    try:
        r = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, text=True, timeout=2)
        todas = json.loads(r.stdout)
    except (OSError, ValueError, subprocess.SubprocessError):
        return []
    sale = []
    for w in todas:
        if w.get("mapped") and w.get("title"):
            ws = str((w.get("workspace") or {}).get("name", ""))
            sale.append({"addr": w.get("address", ""), "titulo": w["title"][:120], "clase": w.get("class", ""), "ws": ws.removeprefix("special:")})
    return sale


def entrada(ruta):
    """La sección [Desktop Entry] de un .desktop"""
    d, dentro = {}, False
    for ln in ruta.read_text(encoding="utf-8", errors="replace").splitlines():
        ln = ln.strip()
        if ln.startswith("["):
            dentro = ln == "[Desktop Entry]"
        elif dentro and "=" in ln and not ln.startswith("#"):
            k, v = ln.split("=", 1)
            d.setdefault(k.strip(), v.strip())
    return d


def va(d):
    aqui = set(filter(None, os.environ.get("XDG_CURRENT_DESKTOP", "").split(":")))
    lista = lambda k: set(filter(None, d.get(k, "").split(";")))   # noqa: E731
    return (d.get("Type") == "Application" and d.get("Name") and d.get("Exec")
            and "true" not in (d.get("NoDisplay", "").lower(), d.get("Hidden", "").lower())
            and (not d.get("OnlyShowIn") or lista("OnlyShowIn") & aqui) and not lista("NotShowIn") & aqui
            and (not d.get("TryExec") or shutil.which(d["TryExec"])))


def apps():
    datos = os.environ.get("XDG_DATA_HOME") or CASA / ".local/share"
    carpetas = [Path(datos)] + [Path(p) for p in (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":") if p]
    en, vistos, nombres, sale = idioma(), set(), set(), []
    for base in (c / "applications" for c in carpetas):
        for ruta in sorted(base.rglob("*.desktop")):
            ident = "-".join(ruta.relative_to(base).parts)
            if ident in vistos:
                continue
            vistos.add(ident)   # el tuyo tapa al del sistema, también cuando lo escondes
            try:
                d = entrada(ruta)
            except OSError:
                continue
            if not va(d):
                continue
            # Name[es]; si no está, el de cualquier país (Name[es_ES]); si no, el original
            di = lambda k: d.get(f"{k}[{en}]") or next((v for c, v in d.items() if c.startswith(f"{k}[{en}_")), "") or d.get(k, "")   # noqa: B023, E731
            if (di("Name"), d["Exec"]) in nombres:
                continue
            nombres.add((di("Name"), d["Exec"]))
            ex = re.sub(r"\s+%[fFuUdDnNickvm]", "", d["Exec"]).strip()
            sale.append({"id": ident, "nombre": di("Name"), "desc": (di("GenericName") or di("Comment"))[:80], "exec": ex, "icon": d.get("Icon", ""),
                         "busca": " ".join((d["Name"], d.get("GenericName", ""), di("Keywords"), ex, d.get("Categories", "")))})
    u = usos()
    return sorted(sale, key=lambda a: (-u.get(a["id"], 0), llano(a["nombre"])))


if __name__ == "__main__":
    if sys.argv[1:2] == ["uso"] and len(sys.argv) == 3:
        anota(sys.argv[2])
    else:
        print(json.dumps({"ventanas": ventanas(), "apps": apps()}, ensure_ascii=False))

#!/usr/bin/env python3
"""Escribe (en la salida) el Xsetup de la pantalla de inicio de Remanso: antes de que aparezca, cada pantalla
con su modo, su giro y su lugar, como en el escritorio. Sin él, X enciende todas las pantallas a una
resolución común, una encima de la otra, y la pantalla de inicio se ve chica y corrida a una esquina.

  sddm-pantallas.py MONITORS.LUA [RAIZ] [ANTES]

Lee el monitors.lua de Hyprland (el que escribe nwg-displays). Lo que no sale de ahí (un nombre que X no
tiene, una pantalla que no está en la lista, o no hay lista) va una al lado de la otra, la interna primero.
Con la tapa cerrada y otra pantalla conectada, la interna se apaga. ANTES es el DisplayCommand que había
(se sigue corriendo); sin él, el Xsetup de la distro. RAIZ es solo para las pruebas.
El Xsetup corre como root: todo lo que viene de monitors.lua va entre comillas.
"""
import re
import shlex
import sys

GIROS = ["normal", "left", "inverted", "right"]   # transform de Hyprland -> rotación de xrandr (como hace Xwayland)

INICIO = r'''command -v xrandr >/dev/null 2>&1 || exit 0
conectadas=$(xrandr --query | awk '$2 == "connected" {print $1}')
interna() { case "$1" in eDP*|LVDS*|DSI*) return 0 ;; esac; return 1; }
tapa=0; for f in @RAIZ@/proc/acpi/button/lid/*/state; do if grep -qs closed "$f"; then tapa=1; fi; done
externa=0; for c in $conectadas; do interna "$c" || externa=1; done
apagar=0; if [ "$tapa" = 1 ] && [ "$externa" = 1 ]; then apagar=1; fi   # tapa cerrada con un monitor: nadie ve la interna
hay() { for n in "$@"; do for c in $conectadas; do if [ "$c" = "$n" ]; then echo "$c"; return 0; fi; done; done; return 1; }
usadas=" "; o=""
# shellcheck disable=SC2034  # o la usan las líneas de cada pantalla, si monitors.lua tiene alguna
cual() { o=""; for n in "$@"; do for c in $conectadas; do if [ "$c" = "$n" ]; then case "$usadas" in *" $c "*) ;; *) o="$c"; usadas="$usadas$c "; return 0 ;; esac; fi; done; done; return 1; }
principal=""
if [ "$apagar" = 0 ]; then for c in $conectadas; do if interna "$c"; then principal="$c"; break; fi; done; fi
'''

PON = r'''modo=""; auto=""; ultimo=""; borde=-1
apaga() { modo="$modo --output $1 --off"; auto="$auto --output $1 --off"; }
pon() {   # pon SALIDA MODO X Y GIRO ANCHO   (MODO vacío: el que prefiera la pantalla)
  if [ "$apagar" = 1 ] && interna "$1"; then apaga "$1"; return 0; fi
  p=""; if [ "$1" = "$principal" ]; then p=" --primary"; fi
  if [ -n "$2" ]; then modo="$modo --output $1 --mode $2 --pos $3x$4 --rotate $5$p"; else modo="$modo --output $1 --auto --pos $3x$4 --rotate $5$p"; fi
  auto="$auto --output $1 --auto --pos $3x$4 --rotate $5$p"
  if [ $(( $3 + $6 )) -gt "$borde" ]; then borde=$(( $3 + $6 )); ultimo="$1"; fi
}
'''

RESTO = r'''# Lo que no salió de monitors.lua: una al lado de la otra, la interna primero
orden="$(for x in $conectadas; do interna "$x" && echo "$x"; done) $(for x in $conectadas; do interna "$x" || echo "$x"; done)"
for c in $orden; do
  case "$usadas" in *" $c "*) continue ;; esac
  usadas="$usadas$c "
  if [ "$apagar" = 1 ] && interna "$c"; then apaga "$c"; continue; fi
  p=""; if [ "$c" = "$principal" ]; then p=" --primary"; fi
  if [ -n "$ultimo" ]; then a="--output $c --auto$p --right-of $ultimo"; else a="--output $c --auto$p"; fi
  modo="$modo $a"; auto="$auto $a"; ultimo="$c"
done
[ -n "$modo" ] || exit 0
# shellcheck disable=SC2086
xrandr $modo || xrandr $auto     # si X no conoce el modo, cada una con el suyo
exit 0
'''


def leer(lua):
    try:
        texto = open(lua, encoding="utf8").read() if lua else ""
    except OSError:
        texto = ""
    r = []
    for bloque in re.findall(r"hl\.monitor\(\{(.*?)\}\)", texto, re.S):
        kv = {k: v.strip() for k, v in re.findall(r'(\w+)\s*=\s*"?([^",\n]*)"?', bloque)}
        if kv.get("output"):
            r.append(kv)
    return r


def interna(n):
    return re.match(r"(eDP|LVDS|DSI)", n) is not None


def nombres_x(n):
    """El nombre de Wayland y los que le pone X según el controlador (modesetting, amdgpu, nvidia).
    Un nombre que no es de conector (desc:..., que usa nwg-displays) no se puede buscar: ninguno."""
    m = re.fullmatch(r"([A-Za-z]+)(?:-([A-Z]))?-(\d+)", n)
    if not m:
        return []
    tipo, letra, k = m.group(1), m.group(2), int(m.group(3))
    if letra:                                   # HDMI-A-1: HDMI-1 (modesetting), HDMI-A-0 (amdgpu, donde HDMI-A-1 es el segundo)
        r = [f"{tipo}-{k}", f"{tipo}-{letra}-{k - 1}", n]
    else:
        r = [n, f"{tipo}-{k}"]
    if tipo == "eDP":
        r.append("eDP")
    if tipo == "DP":
        r.append(f"DisplayPort-{k - 1}")
    r.append(f"{tipo}-{k - 1}")
    return list(dict.fromkeys(r))


def _giro(p):
    try:
        return int(p.get("transform", "0") or 0)
    except ValueError:
        return 0


def _tam(p):
    m = re.match(r"(\d+)x(\d+)", p.get("mode", ""))
    w, h = (int(m.group(1)), int(m.group(2))) if m else (1920, 1080)
    return (h, w) if _giro(p) % 2 else (w, h)


def _pos(p):
    m = re.fullmatch(r"(-?\d+)x(-?\d+)", p.get("position", ""))
    return (int(m.group(1)), int(m.group(2))) if m else None


def _escala(p):
    try:
        return float(p.get("scale", "1") or 1)
    except ValueError:
        return 1.0


def _se_tapan(lugar, activas):
    cajas = [(*lugar[p["output"]], *_tam(p)) for p in activas]
    for i, (x, y, w, h) in enumerate(cajas):
        for (x2, y2, w2, h2) in cajas[i + 1:]:
            if x < x2 + w2 and x2 < x + w and y < y2 + h2 and y2 < y + h:
                return True
    return False


def lugares(activas):
    """Dónde va cada pantalla, en píxeles de X desde 0,0. Si Hyprland las ordena con escala, con "auto" o
    de forma que se tapan, una al lado de la otra en el orden de la lista."""
    if activas and all(_escala(p) == 1 and _pos(p) is not None for p in activas):
        x0, y0 = min(_pos(p)[0] for p in activas), min(_pos(p)[1] for p in activas)
        lugar = {p["output"]: (_pos(p)[0] - x0, _pos(p)[1] - y0) for p in activas}
        if not _se_tapan(lugar, activas):
            return lugar
    lugar, x = {}, 0
    for i, p in sorted(enumerate(activas), key=lambda ip: (_pos(ip[1]) or (10 ** 9, 0), ip[0])):
        lugar[p["output"]] = (x, 0)
        x += _tam(p)[0]
    return lugar


def xsetup(pantallas, raiz="", antes=""):
    q = shlex.quote
    l = ["#!/bin/sh",
         "# Remanso: antes de la pantalla de inicio, cada pantalla con su modo, su giro y su lugar, como en el escritorio.",
         "# Lo escribe installer/sddm-remanso.sh desde monitors.lua: si cambias tus pantallas, vuelve a correrlo."]
    if antes:
        l.append(f"/bin/sh -c {q(antes)}   # el DisplayCommand que había antes de Remanso")
    else:
        l += [f"for s in {q(raiz + '/etc/sddm/Xsetup')} {q(raiz + '/usr/share/sddm/scripts/Xsetup')}; do   # lo que ya hacía el de la distro",
              '  if [ -x "$s" ]; then "$s"; break; fi',
              "done"]
    l.append(INICIO.replace("@RAIZ@", q(raiz) if raiz else "").rstrip("\n"))
    activas = [p for p in pantallas if p.get("disabled", "false") != "true" and nombres_x(p["output"])]
    for p in activas:                            # sin interna encendida: la primera de la lista que esté
        if not interna(p["output"]):
            l.append(f'[ -n "$principal" ] || principal=$(hay {" ".join(q(n) for n in nombres_x(p["output"]))})')
    l.append('[ -n "$principal" ] || for c in $conectadas; do if [ "$apagar" = 1 ] && interna "$c"; then continue; fi; principal="$c"; break; done')
    l.append(PON.rstrip("\n"))
    lugar = lugares(activas)
    for p in pantallas:
        cand = " ".join(q(n) for n in nombres_x(p["output"]))
        if not cand:
            continue
        if p not in activas:
            l.append(f'if cual {cand}; then apaga "$o"; fi')
            continue
        t = _giro(p)
        x, y = lugar[p["output"]]
        m = re.match(r"\d+x\d+", p.get("mode", ""))
        giro = GIROS[t % 4] + (" --reflect x" if t >= 4 else "")
        l.append(f'if cual {cand}; then pon "$o" {q(m.group(0) if m else "")} {x} {y} {q(giro)} {_tam(p)[0]}; fi')
    l.append(RESTO.rstrip("\n"))
    return "\n".join(l) + "\n"


if __name__ == "__main__":
    a = sys.argv[1:] + ["", "", ""]
    sys.stdout.write(xsetup(leer(a[0]), a[1], a[2]))

#!/usr/bin/env python3
"""Remanso: la hora detrás del personaje, en la pantalla de bloqueo (se enciende con `remanso profundidad`).

Lo caro (recortar al personaje con rembg) se hace una vez por fondo, en segundo plano, con el Python de su
propio entorno. Lo barato (dónde va la hora y el recorte del tamaño de cada pantalla) lo hace wallpaper-theme.py
con Pillow cada vez que rehace la foto del bloqueo. Al bloquear, bloquear.sh solo lee lo que ya está listo.

Las cuentas copian las de hyprlock: el fondo cubre la pantalla, centrado; la caja de un texto es la de Pango
(Pillow con la misma letra da la misma caja, a ±2 px).
"""
import fcntl
import hashlib
import json
import math
import os
import shutil
import subprocess
import tempfile
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageStat

CFG = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
TEMA = CFG / "alejodots"                             # TEMA/profundidad: "on" si está encendido
CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "alejodots"
MASCARAS = CACHE / "profundidad"                     # el personaje de cada fondo: <sha1 del archivo>.png
DATOS = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
ENTORNO = DATOS / "alejodots/profundidad"            # lo que instala `remanso profundidad encender`
PYTHON = ENTORNO / "venv/bin/python"
MODELOS = ENTORNO / "modelos"
MODELO = "isnet-anime"
TIEMPO_MAX = 180                                     # segundos para recortar un fondo; si no, queda sin efecto

MUESTRA = "12:59"     # la hora más ancha
TINTA = 0.27          # alto de los números, del lado corto de la pantalla
ANCHO_MAX = 0.86      # ancho de los números, del ancho de la pantalla
ABAJO_MAX = 0.60      # la hora no baja de aquí (abajo van la contraseña y la niebla)
TAPA_MIN = 0.04       # el personaje tiene que tapar algo de los números, o no se nota
TAPA_OBJETIVO = 0.22  # lo que se busca que tape
ARRIBA_LIBRE = 0.12   # de la mitad de arriba de los números, lo más que puede tapar (que se lea)


def _fuente(letra, pt):
    return ImageFont.truetype(letra, pt * 4 / 3)    # hyprlock: puntos a 96 dpi


def tam_hora(an, al, letra):
    """Tamaño (en puntos, como font_size de hyprlock) de una hora grande que cabe a lo ancho."""
    corto = min(an, al)
    b = _fuente(letra, 100).getbbox(MUESTRA)
    pt = int(100 * TINTA * corto / (b[3] - b[1]))
    pt = min(pt, int(100 * ANCHO_MAX * an / (b[2] - b[0])))
    return max(pt, 1)


def caja(letra, pt):
    """Los trazos de la hora en su caja de Pango: imagen L del tamaño de la caja y el bbox de la tinta."""
    f = _fuente(letra, pt)
    a, d = f.getmetrics()
    im = Image.new("L", (max(1, round(f.getlength(MUESTRA))), a + d), 0)
    ImageDraw.Draw(im).text((0, 0), MUESTRA, font=f, fill=255)
    return im, f.getbbox(MUESTRA)


def lugar_hora(masc, an, al, letra, arriba_min=None):
    """Dónde va la hora en una pantalla de an×al, o None si no cabe detrás del personaje.

    masc: el personaje (L, blanco = personaje) ya del tamaño de la pantalla. Devuelve
    {"an", "al", "pt", "y"}: font_size y la distancia de la caja de la hora al borde de arriba
    (hyprlock: halign = center, valign = top, position = 0, -y).
    """
    pt = tam_hora(an, al, letra)
    trazos, b = caja(letra, pt)
    w, h = trazos.size
    x = round(an / 2 - w / 2)
    medio = b[1] + (b[3] - b[1]) // 2
    total = ImageStat.Stat(trazos).sum[0]
    total_arriba = ImageStat.Stat(trazos.crop((0, 0, w, medio))).sum[0]
    if total <= 0 or total_arriba <= 0:
        return None
    if arriba_min is None:
        arriba_min = round(al * 0.12)
    mejor = None
    for tinta_arriba in range(arriba_min, round(al * ABAJO_MAX) - (b[3] - b[1]) + 1, 2):
        y = tinta_arriba - b[1]
        tapa = ImageChops.multiply(trazos, masc.crop((x, y, x + w, y + h)))
        t = ImageStat.Stat(tapa).sum[0] / total
        arriba = ImageStat.Stat(tapa.crop((0, 0, w, medio))).sum[0] / total_arriba
        if arriba > ARRIBA_LIBRE or t > TAPA_OBJETIVO:
            break                     # de aquí para abajo tapa más
        if t >= TAPA_MIN:
            mejor = {"an": an, "al": al, "pt": pt, "y": y}
    return mejor


def mascara(imagen):
    """Dónde va (o está) la máscara del personaje de un fondo: se llama por el contenido del archivo."""
    h = hashlib.sha1()
    with open(imagen, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return MASCARAS / (h.hexdigest() + ".png")


def letra():
    """La Instrument Serif que instala Remanso (la misma que usa hyprlock), o None."""
    f = DATOS / "fonts/remanso/InstrumentSerif-Regular.ttf"
    return str(f) if f.is_file() else None


def _redondo(v):                  # como std::round de C++: la mitad se aleja del cero
    return int(math.copysign(math.floor(abs(v) + 0.5), v))


def cubrir(im, an, al):
    """La imagen como la pone hyprlock de fondo: escalada para cubrir an×al, centrada, y recortada."""
    w, h = im.size
    sx, sy = an / w, al / h
    s = max(sx, sy)
    x = 0 if sx > sy else _redondo(-(w * s - an) / 2)
    y = _redondo(-(h * s - al) / 2) if sx > sy else 0
    g = im.resize((max(1, _redondo(w * s)), max(1, _redondo(h * s))), Image.LANCZOS)
    return g.crop((-x, -y, -x + an, -y + al))


def pantallas():
    """{nombre: (ancho, alto, escala)} de las pantallas encendidas, ya giradas; {} si no se sabe."""
    try:
        q = subprocess.run(["hyprctl", "monitors", "-j"], capture_output=True, text=True, timeout=5).stdout
        r = {}
        for m in json.loads(q):
            if m.get("disabled"):
                continue
            w, h = m["width"], m["height"]
            if m.get("transform", 0) % 2 == 1:
                w, h = h, w
            r[m["name"]] = (w, h, m.get("scale", 1))
        return r
    except (OSError, ValueError, KeyError, TypeError, subprocess.TimeoutExpired):
        return {}


def _quitar(mon):
    for f in (CACHE / f"lock-{mon}-recorte.png", CACHE / f"lock-{mon}-hora.json"):
        try:
            f.unlink()
        except FileNotFoundError:
            pass


def _guardar(destino, escribir):
    """Escribe en un archivo temporal propio y lo pone en su lugar de una vez."""
    fd, tmp = tempfile.mkstemp(dir=destino.parent, prefix=f".{destino.stem}-", suffix=destino.suffix)
    try:
        with os.fdopen(fd, "wb") as f:
            escribir(f)
        os.replace(tmp, destino)
    except BaseException:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


def componer(mon, imagen, an, al):
    """Escribe lock-MON-recorte.png (el personaje sacado de la foto del bloqueo de esa pantalla) y
    lock-MON-hora.json (dónde va la hora). Si no hay máscara o la hora no cabe, los borra. True si quedaron."""
    foto, l = CACHE / f"lock-{mon}.jpg", letra()
    try:
        m = mascara(imagen)
        if not (l and foto.is_file() and m.is_file()):
            _quitar(mon)
            return False
        masc = cubrir(Image.open(m).convert("L"), an, al)
        r = lugar_hora(masc, an, al, l)
        if r is None:
            _quitar(mon)
            return False
        rec = cubrir(Image.open(foto).convert("RGB"), an, al)
        rec.putalpha(masc)
        _guardar(CACHE / f"lock-{mon}-recorte.png", lambda f: rec.save(f, "PNG"))
        _guardar(CACHE / f"lock-{mon}-hora.json", lambda f: f.write((json.dumps(r) + "\n").encode()))
        return True
    except (OSError, ValueError):
        _quitar(mon)
        return False


def rehacer(solo=None):
    """Rehace el recorte de cada pantalla con su fondo (o solo las que tienen el fondo `solo`). Por turno: el
    que recorta y el cambio de fondo nunca escriben a la vez, y el que llega después lee el fondo ya cambiado."""
    try:
        CACHE.mkdir(parents=True, exist_ok=True)
        turno = open(CACHE / ".componer", "w")
    except OSError:
        return
    with turno:
        fcntl.flock(turno, fcntl.LOCK_EX)
        _rehacer(solo)


def _rehacer(solo):
    pant = pantallas()
    for f in sorted(CACHE.glob("lock-*.src")):
        mon = f.stem[5:]
        try:
            src = f.read_text().strip()
        except OSError:
            continue
        if solo is not None and src != solo:
            continue
        an, al, esc = pant.get(mon, (0, 0, 0))
        if esc == 1 and an > 0:
            componer(mon, src, an, al)
        else:
            _quitar(mon)        # con otra escala, o una pantalla que no está: sin efecto


def encendido():
    try:
        return (TEMA / "profundidad").read_text().strip() == "on"
    except OSError:
        return False


def ahorro():
    try:
        return (TEMA / "effects").read_text().strip().startswith("ahorro")
    except OSError:
        return False


def _falla(m):
    return m.with_suffix(".falla")


def lanzar(imagen):
    """Pide recortar al personaje de un fondo, en segundo plano y sin esperar. No hace nada si está apagado,
    en Ahorro, si ya está hecho o si ya falló una vez. True si lo pidió."""
    try:
        if not encendido() or ahorro() or not PYTHON.is_file():
            return False
        imagen = str(Path(imagen).resolve())
        hecho = lambda i: mascara(i).exists() or _falla(mascara(i)).exists()
        if hecho(imagen) and all(hecho(i) for i in _fuentes()):    # también lo que muestra cada pantalla (su vertical)
            return False
        MASCARAS.mkdir(parents=True, exist_ok=True)
        if not hecho(imagen):
            tmp = MASCARAS / "pendiente.tmp"
            tmp.write_text(imagen + "\n")
            os.replace(tmp, MASCARAS / "pendiente")      # si llegan varios fondos seguidos, gana el último
        subprocess.Popen([sys.executable, str(Path(__file__).resolve()), "--trabajar"], stdin=subprocess.DEVNULL,
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        return True
    except (OSError, ValueError):
        return False


def _recortar_aparte(imagen, m):
    """Corre el recorte con el Python del entorno, con la prioridad más baja y un tiempo máximo."""
    cmd = []
    if shutil.which("timeout"):
        cmd += ["timeout", str(TIEMPO_MAX)]
    if shutil.which("nice"):
        cmd += ["nice", "-n", "19"]
    if shutil.which("ionice"):
        cmd += ["ionice", "-c", "3"]
    tmp = m.with_suffix(".tmp.png")
    cmd += [str(PYTHON), str(Path(__file__).resolve()), "--recortar", imagen, str(tmp)]
    env = dict(os.environ, U2NET_HOME=str(MODELOS), OMP_NUM_THREADS="2")
    try:
        r = subprocess.run(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                           env=env, timeout=TIEMPO_MAX + 30)
        if r.returncode == 0:
            with Image.open(tmp) as im:
                im.verify()
            os.replace(tmp, m)
            return True
    except (OSError, ValueError, subprocess.TimeoutExpired):
        pass
    try:
        tmp.unlink()
    except OSError:
        pass
    return False


def trabajar():
    """El que recorta: uno a la vez (los demás esperan su turno y ven que ya está hecho)."""
    MASCARAS.mkdir(parents=True, exist_ok=True)
    with open(MASCARAS / ".trabajando", "w") as turno:
        fcntl.flock(turno, fcntl.LOCK_EX)
        vistos = set()
        while True:
            try:
                imagen = (MASCARAS / "pendiente").read_text().strip()
            except OSError:
                break
            if imagen in vistos or not os.path.isfile(imagen):
                break
            vistos.add(imagen)
            m = mascara(imagen)
            if m.exists() or _falla(m).exists():
                continue
            if _recortar_aparte(imagen, m):
                rehacer(imagen)
            else:
                _falla(m).write_text("")      # no se vuelve a intentar en cada cambio de fondo (sí con `remanso profundidad`)
        # Un fondo que sigue en una pantalla y perdió su lugar en la fila (llegó otro más nuevo mientras se recortaba)
        while encendido() and not ahorro():
            falta = [i for i in _fuentes() if not (mascara(i).exists() or _falla(mascara(i)).exists())]
            if not falta:
                return
            m = mascara(falta[0])
            if _recortar_aparte(falta[0], m):
                rehacer(falta[0])
            else:
                _falla(m).write_text("")


def recortar(imagen, salida):
    """Con el Python del entorno: la máscara del personaje (gris, como mucho 1920 px de lado)."""
    from rembg import new_session, remove
    im = Image.open(imagen)
    im.draft("RGB", (1920, 1920))
    im = im.convert("RGB")
    im.thumbnail((1920, 1920))
    remove(im, session=new_session(MODELO), only_mask=True).convert("L").save(salida, "PNG")


def _fuentes():
    """Los fondos que están puestos, uno por cada fondo distinto (según lock-*.src)."""
    r = []
    for f in sorted(CACHE.glob("lock-*.src")):
        try:
            src = f.read_text().strip()
        except OSError:
            continue
        if src not in r and os.path.isfile(src):
            r.append(src)
    return r


def estado(src):
    """listo (la hora va detrás), sin-efecto (no hay personaje o la hora no cabe), fallo o pendiente."""
    m = mascara(src)
    if _falla(m).exists():
        return "fallo"
    for f in CACHE.glob("lock-*.src"):
        try:
            if f.read_text().strip() == src and (CACHE / f"{f.stem}-recorte.png").exists():
                return "listo"
        except OSError:
            pass
    return "sin-efecto" if m.exists() else "pendiente"


def todos():
    """Recorta ya (y espera) los fondos que están puestos, de nuevo los que fallaron. Para `remanso profundidad`."""
    MASCARAS.mkdir(parents=True, exist_ok=True)
    fuentes = _fuentes()
    with open(MASCARAS / ".trabajando", "w") as turno:
        fcntl.flock(turno, fcntl.LOCK_EX)
        for src in fuentes:
            m = mascara(src)
            try:
                _falla(m).unlink()
            except FileNotFoundError:
                pass
            if not m.exists() and not _recortar_aparte(src, m):
                _falla(m).write_text("")
    rehacer()
    for src in fuentes:
        print(f"{src}\t{estado(src)}")


def main():
    a = sys.argv[1:]
    if a == ["--trabajar"]:
        return trabajar()
    if len(a) == 3 and a[0] == "--recortar":
        return recortar(a[1], a[2])
    if a == ["--preparar"]:                  # descarga el modelo
        from rembg import new_session
        new_session(MODELO)
        return None
    if a == ["--rehacer"]:
        return rehacer()
    if a == ["--todos"]:
        return todos()
    if a == ["--estado"]:
        for src in _fuentes():
            print(f"{src}\t{estado(src)}")
        return None
    sys.exit("usage: profundidad.py --trabajar | --recortar IMAGE OUT | --preparar | --rehacer | --todos | --estado")


if __name__ == "__main__":
    main()

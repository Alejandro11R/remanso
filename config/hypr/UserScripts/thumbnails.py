#!/usr/bin/env python3
"""Miniaturas y colores de los fondos (una sola vez por imagen).

thumbnails.py CARPETA            lista 'miniatura<TAB>ruta' (selector de rofi)
thumbnails.py CARPETA --create   crea las miniaturas y los colores que falten
thumbnails.py CARPETA --json     lista para el selector de Quickshell: miniatura, ruta,
                                 nombre, los 5 colores que tendría el escritorio y su grupo
"""
import hashlib, importlib.util, json, os, sys
from pathlib import Path
from PIL import Image
Image.MAX_IMAGE_PIXELS = 120_000_000
dirf, cache = Path(sys.argv[1]), Path.home() / ".cache/alejodots/thumbs-wide"
cache.mkdir(parents=True, exist_ok=True)
crear, en_json = "--create" in sys.argv, "--json" in sys.argv
if crear:
    os.nice(19)
W, H = 384, 216
# Los colores salen del mismo cálculo que aplica el tema: lo que se ve es lo que queda
_s = importlib.util.spec_from_file_location("tema", Path(__file__).with_name("wallpaper-theme.py"))
tema = importlib.util.module_from_spec(_s); _s.loader.exec_module(tema)
f_colores = cache / "colores.json"
try:
    colores = json.loads(f_colores.read_text())
except (OSError, ValueError):
    colores = {}
nuevos = 0


def guardar():
    t = f_colores.with_suffix(".tmp"); t.write_text(json.dumps(colores)); os.replace(t, f_colores)


def grupo(h, c):
    if c <= 0.03:
        return "gris"
    for fin, g in ((45, "rojo"), (75, "naranja"), (115, "amarillo"), (175, "verde"), (225, "cian"),
                   (285, "azul"), (325, "violeta"), (350, "rosa")):
        if h < fin:
            return g
    return "rojo"


lista = []
fotos = [f for f in sorted(dirf.rglob("*"), key=lambda x: x.name.lower())
         if f.suffix.lower() in (".jpg", ".jpeg", ".png", ".webp") and f.is_file()]
nombres = {(f.parent, f.stem) for f in fotos}
for f in fotos:
    if f.parent.name == "verticales" and (f.parent.parent, f.stem) in nombres:   # la versión vertical de un fondo no es otro fondo
        continue
    k = hashlib.md5(f"{f}{f.stat().st_mtime_ns}".encode()).hexdigest()
    m = cache / f"{k}.jpg"
    if crear and not m.exists():
        try:
            im = Image.open(f); im.draft("RGB", (W*2, H*2)); im = im.convert("RGB")
            e = max(W/im.width, H/im.height)
            im = im.resize((max(W, round(im.width*e)), max(H, round(im.height*e))), Image.BILINEAR)
            x, y = (im.width-W)//2, (im.height-H)//2
            t = m.with_suffix(".tmp"); im.crop((x, y, x+W, y+H)).save(t, "JPEG", quality=82); os.replace(t, m)
        except Exception as ex:
            print(f"no thumbnail: {f.name}: {ex}", file=sys.stderr); continue
    if crear and k not in colores:
        try:
            colores[k] = list(tema.matiz(f)); nuevos += 1
            if nuevos % 25 == 0:
                guardar()
        except Exception as ex:
            print(f"no colors: {f.name}: {ex}", file=sys.stderr)
    if en_json:
        hc = colores.get(k)
        p = tema.paleta_hc(*hc, tema.modo()) if hc else None
        lista.append({"miniatura": str(m) if m.exists() else str(f), "ruta": str(f), "nombre": f.stem,
                      "colores": [p[c] for c in ("fondo", "fondo2", "acento", "acento2", "texto")] if p else None,
                      "grupo": grupo(*hc) if hc else None,
                      "mundo": tema.mundo(f, tema.TEMA / "mundos.json")})
    elif not crear:
        print(f"{m if m.exists() else f'{f}'}\t{f}")
if crear and nuevos:
    guardar()
if en_json:
    print(json.dumps(lista, ensure_ascii=False))

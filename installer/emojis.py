#!/usr/bin/env python3
"""Hace config/rofi/emojis-es.txt y emojis-en.txt con los nombres oficiales de Unicode (solo para quien mantiene Remanso).

Uso: python3 installer/emojis.py CARPETA
En CARPETA van emoji-test.txt (unicode.org/Public/emoji/latest) y, del repo unicode-org/cldr-json,
los annotations.json de es y en: es.json, en.json (annotations-full), es-d.json y en-d.json (annotations-derived-full).
Cada línea sale como: emoji, dos espacios, nombre, tabulador, palabras para buscarlo.
"""
import json, re, sys
from pathlib import Path

de = Path(sys.argv[1]); a = Path(__file__).resolve().parent.parent / "config/rofi"
VS = "\ufe0f"
nombres = {}
for l in ("es", "en"):
    nombres[l] = {}
    for f, raiz in ((f"{l}-d.json", "annotationsDerived"), (f"{l}.json", "annotations")):
        for k, v in json.loads((de/f).read_text())[raiz]["annotations"].items():
            if v.get("tts"): nombres[l][k.replace(VS, "")] = (v["tts"][0], v.get("default", []))

orden = []
for linea in (de/"emoji-test.txt").read_text().splitlines():
    m = re.match(r"([0-9A-F ]+?)\s*; fully-qualified", linea)
    if not m: continue
    e = "".join(chr(int(x, 16)) for x in m[1].split())
    if not re.search("[\U0001F3FB-\U0001F3FF]", e): orden.append(e)      # sin repetir cada tono de piel
vistos = {e.replace(VS, "") for e in orden}
# Después, los símbolos que también tienen nombre: flechas, monedas, matemáticas, puntuación
orden += sorted(k for k in nombres["en"] if k not in vistos and len(k) == 1 and ord(k) > 0x7F and not k.isspace() and not 0x1F000 <= ord(k) and k.isprintable())

for l in ("es", "en"):
    filas = []
    for e in orden:
        k = e.replace(VS, "")
        if k not in nombres[l] or k not in nombres["en"]: continue
        nombre, palabras = nombres[l][k]
        palabras = list(palabras)
        if l == "es": palabras += [nombres["en"][k][0], *nombres["en"][k][1]]
        ya = set(nombre.lower().split()); extra = []
        for p in " ".join(palabras).lower().replace("|", " ").split():
            if p not in ya: ya.add(p); extra.append(p)
        filas.append(f"{e}  {nombre}\t{' '.join(extra)}\n")
    (a/f"emojis-{l}.txt").write_text("".join(filas)); print(l, len(filas))

#!/usr/bin/env python3
"""Crea las miniaturas que falten (una sola vez por imagen). Lista 'miniatura<TAB>ruta'."""
import hashlib, os, sys
from pathlib import Path
from PIL import Image
Image.MAX_IMAGE_PIXELS = 120_000_000
dirf, cache = Path(sys.argv[1]), Path.home() / ".cache/alejodots/thumbs-wide"
cache.mkdir(parents=True, exist_ok=True)
crear = "--create" in sys.argv
if crear:
    os.nice(19)
W, H = 384, 216
for f in sorted(dirf.rglob("*"), key=lambda x: x.name.lower()):
    if f.suffix.lower() not in (".jpg", ".jpeg", ".png", ".webp") or not f.is_file():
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
    if not crear:
        print(f"{m if m.exists() else f'{f}'}\t{f}")

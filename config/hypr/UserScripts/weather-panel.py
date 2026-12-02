#!/usr/bin/env python3
"""Clima para el panel (Open-Meteo, sin clave). La ciudad se escribe en ~/.config/alejodots/weather.json:
   {"city": "Bogotá, Colombia"}   Vacía = sin clima y sin conexiones. No usa la IP para ubicarte."""
import json, os, time, urllib.parse, urllib.request
from pathlib import Path
conf, cache = Path.home()/".config/alejodots/weather.json", Path.home()/".cache/alejodots/weather.json"
def _es():
    try: l = (Path.home() / ".config/alejodots/language").read_text().strip()
    except OSError: l = ""
    return (l or os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "en").startswith("es")
ES = _es()
tr = lambda es, en: es if ES else en
CIELO = [((0,), tr("Despejado", "Clear"), ""), ((1, 2), tr("Parcialmente nublado", "Partly cloudy"), ""), ((3,), tr("Nublado", "Cloudy"), ""),
         ((45, 48), tr("Niebla", "Fog"), ""), (range(51, 68), tr("Lluvia", "Rain"), ""), (range(71, 78), tr("Nieve", "Snow"), ""),
         (range(80, 87), tr("Chubascos", "Showers"), ""), (range(95, 100), tr("Tormenta", "Storm"), "")]
def get(u):
    with urllib.request.urlopen(u, timeout=6) as r:
        return json.load(r)
def leer(p):
    try: return json.loads(p.read_text())
    except Exception: return {}
ciudad = str(leer(conf).get("city", "")).strip()
viejo = leer(cache)
viejo = viejo if viejo.get("pedida") == ciudad and viejo.get("idioma") == ES else {}
out = viejo
if not ciudad:
    out = {}
elif time.time() - viejo.get("t", 0) > 1800:
    try:
        la, lo, nom = viejo.get("lat"), viejo.get("lon"), viejo.get("ciudad")
        if la is None:
            # "Ciudad, Departamento, País": lo que va tras la coma debe coincidir (hay ciudades repetidas)
            nombre, *extra = [x.strip() for x in ciudad.split(",")]
            g = None
            for idi in (tr("es", "en"), tr("en", "es")):     # los nombres cambian según el idioma ("España" / "Spain")
                res = get(f"https://geocoding-api.open-meteo.com/v1/search?count=50&language={idi}&name=" + urllib.parse.quote(nombre)).get("results", [])
                g = g or next((r for r in res if all(e.lower() in (str(r.get("admin1", "")).lower(), str(r.get("country", "")).lower()) for e in extra)), None)
                if g: break
            la, lo, nom = g["latitude"], g["longitude"], g["name"]
        a = get(f"https://api.open-meteo.com/v1/forecast?latitude={la}&longitude={lo}&current=temperature_2m,weather_code")["current"]
        est, ico = next(((e, i) for k, e, i in CIELO if a["weather_code"] in k), ("", ""))
        out = {"idioma": ES, "pedida": ciudad, "t": time.time(), "lat": la, "lon": lo, "ciudad": nom,
               "temp": f"{round(a['temperature_2m'])}°", "estado": est, "icono": ico}
        cache.parent.mkdir(parents=True, exist_ok=True); tmp = cache.with_suffix(".tmp"); tmp.write_text(json.dumps(out)); os.replace(tmp, cache)
    except Exception:
        pass    # sin internet: se muestra lo último que hubo
print(json.dumps(out))

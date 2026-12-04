#!/usr/bin/env python3
"""Pasa los cambios de una instalación anterior (UserConfigs, configs) a hypr/custom.
Uso: migrate.py CONFIG COPIA REGISTRO RESPALDO simular(0/1) reiniciar(0/1)
Escribe líneas "mover|destino" y "aviso|código|archivo". Solo mueve: no borra nada."""
import hashlib, re, shutil, sys
from pathlib import Path
cfg, copia, registro, respaldo = map(Path, sys.argv[1:5])
simular, reiniciar = sys.argv[5] == "1", sys.argv[6] == "1"
h = cfg/"hypr"
if not registro.is_file() or h.is_symlink(): sys.exit()
sumas = {l[66:]: l[:64] for l in registro.read_text().splitlines()}
if not (any(f.startswith("hypr/UserConfigs/") for f in sumas) and (h/"UserConfigs").is_dir()): sys.exit()

MAPA = {f"UserConfigs/user_{n}.lua": f"custom/{n}.lua" for n in ("defaults", "env", "startup", "laptops", "animations")}
MAPA.update({f"UserConfigs/user_{n}.lua": f"custom/replace/alejo/{n}.lua" for n in ("window_rules", "layer_rules", "keybinds", "settings", "decorations", "opencode")})
MAPA.update({f"configs/system_{n}.lua": f"custom/replace/base/{n}.lua" for n in ("env", "startup", "window_rules", "layer_rules", "keybinds", "settings", "laptops")})
MAPA.update({"UserConfigs/monitors.lua": "custom/monitors.lua", "lua/workspaces.lua": "custom/workspaces.lua", "lua/user_defaults.lua": "custom/replace/base/defaults.lua", "hyprland.lua": "custom/old_hyprland.lua"})
SIN_LUGAR = ["lua/monitors.lua", "lua/user_overrides.lua"] + [f"lua/user_{n}_helper.lua" for n in ("keybinds", "startup", "window_rules", "layer_rules")]
def editado(f):
    p = h/f
    return p.is_file() and hashlib.sha256(p.read_bytes()).hexdigest() != sumas.get(f"hypr/{f}", "")
quedan = False
if not reiniciar:
    for viejo, nuevo in MAPA.items():
        if not editado(viejo) or (h/nuevo).exists(): continue
        # leer aunque no sea UTF-8: se copia tal cual
        texto = (h/viejo).read_text(encoding="utf8", errors="replace")
        print(f"mover|hypr/{nuevo}")
        if not simular:
            (h/nuevo).parent.mkdir(parents=True, exist_ok=True); shutil.copy2(h/viejo, h/nuevo)
        (copia/"hypr"/nuevo).unlink(missing_ok=True)
        if re.search(r"(?m)^(?!\s*--).*(UserConfigs|hypr/configs)", texto): quedan = True
        if viejo == "hyprland.lua":
            print("aviso|hyprland|custom/old_hyprland.lua")
            if not simular: shutil.copy2(copia/"hypr/hyprland.lua", h/"hyprland.lua")
        if viejo == "UserConfigs/user_settings.lua" and not (h/"custom/keyboard.lua").exists():      # su teclado, si lo cambió
            d, v = (re.search(rf'(?m)^\s*kb_{k} *= *"([\w,()-]*)"', texto) for k in ("layout", "variant"))
            if d:
                q = copia/"hypr/custom/keyboard.lua"; s = q.read_text()
                s = re.sub(r'kb_layout = "[^"]*"', f'kb_layout = "{d[1]}"', s)
                q.write_text(re.sub(r'kb_variant = "[^"]*"', f'kb_variant = "{v[1] if v else ""}"', s))
    for f in SIN_LUGAR:
        if editado(f) and f"hypr/{f}" in sumas: print(f"aviso|sin_lugar|{f}")
    if editado("hyprland.lua") and simular: (copia/"hypr/hyprland.lua").unlink(missing_ok=True)
# Archivos propios en las carpetas viejas: se quedan, porque algo puede usarlos
for d in ("UserConfigs", "configs"):
    if (h/d).is_dir():
        quedan |= any(f"hypr/{p.relative_to(h)}" not in sumas and p.suffix == ".lua" and "LegacyConfigs" not in p.parts for p in (h/d).rglob("*"))
if quedan: print("aviso|quedan|UserConfigs")
elif not simular:
    for d in ("UserConfigs", "configs"):
        if (h/d).is_dir():
            (respaldo/"replaced").mkdir(parents=True, exist_ok=True); shutil.move(str(h/d), str(respaldo/"replaced"/d))

#!/usr/bin/env python3
"""Saca una paleta del fondo y la aplica a Waybar, Rofi, SwayNC, wlogout, kitty, carpetas, ventanas GTK, bordes, panel y bloqueo.

Uso: wallpaper-theme.py IMAGE [--no-apply] [--monitor=NAME]
     wallpaper-theme.py --terminal | --folders | --windows | --toggle | --palette NAME
Solo trabaja al cambiar de fondo; no deja ningún proceso abierto.
"""
import colorsys, json, math, os, re, signal, subprocess, sys
from pathlib import Path
from PIL import Image, ImageEnhance

CFG = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
TEMA = CFG / "alejodots"
CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "alejodots"


def lin(c):
    c /= 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def oklch(rgb):
    r, g, b = map(lin, rgb)
    l = (0.4122214708*r + 0.5363325363*g + 0.0514459929*b) ** (1/3)
    m = (0.2119034982*r + 0.6806995451*g + 0.1073969566*b) ** (1/3)
    s = (0.0883024619*r + 0.2817188376*g + 0.6299787005*b) ** (1/3)
    L = 0.2104542553*l + 0.7936177850*m - 0.0040720468*s
    a = 1.9779984951*l - 2.4285922050*m + 0.4505937099*s
    bb = 0.0259040371*l + 0.7827717662*m - 0.8086757660*s
    return L, math.hypot(a, bb), math.degrees(math.atan2(bb, a)) % 360


def rgb(L, C, h):
    """OKLCH -> #rrggbb; baja el croma hasta que el color exista en pantalla."""
    while True:
        a, b = C*math.cos(math.radians(h)), C*math.sin(math.radians(h))
        l = (L + 0.3963377774*a + 0.2158037573*b) ** 3
        m = (L - 0.1055613458*a - 0.0638541728*b) ** 3
        s = (L - 0.0894841775*a - 1.2914855480*b) ** 3
        v = (4.0767416621*l - 3.3077115913*m + 0.2309699292*s,
             -1.2684380046*l + 2.6097574011*m - 0.3413193965*s,
             -0.0041960863*l - 0.7034186147*m + 1.7076147010*s)
        if C < 0.002 or all(-0.0005 <= x <= 1.0005 for x in v):
            break
        C -= 0.004
    out = []
    for x in v:
        x = min(1, max(0, x))
        out.append(round(255 * (12.92*x if x <= 0.0031308 else 1.055*x**(1/2.4) - 0.055)))
    return "#%02x%02x%02x" % tuple(out)


def matiz(ruta):
    """Matiz y croma del color más llamativo que ocupe un área apreciable."""
    im = Image.open(ruta)
    im.draft("RGB", (256, 256))          # JPEG: decodifica en pequeño (mucho más barato)
    im = im.convert("RGB")
    im.thumbnail((96, 96))
    peso, sumc = [0.0]*36, [0.0]*36
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            L, C, h = oklch(px[x, y])
            if C < 0.04 or not 0.22 < L < 0.95:
                continue
            i = int(h // 10)
            peso[i] += C
            sumc[i] += C*C
    suave = [peso[i-1]*.5 + peso[i] + peso[(i+1) % 36]*.5 for i in range(36)]
    i = max(range(36), key=suave.__getitem__)
    if sum(peso) < 0.02 * im.width * im.height * 0.1:
        return 270.0, 0.02               # fondo casi gris: acento neutro
    return i*10 + 5.0, (sumc[i]/peso[i] if peso[i] else .08)


def modo():
    """El modo guardado: "claro" u "oscuro". Lo que falte o no se entienda cuenta como oscuro."""
    try:
        m = (TEMA / "mode").read_text().strip()
    except OSError:
        return "oscuro"
    return m if m in ("claro", "oscuro") else "oscuro"


PALETAS = {
    "nocturno": {
        "oscuro": {
            "fondo": "#090b10", "fondo2": "#11141c", "fondo3": "#1c202d",
            "texto": "#e5e8f0", "texto2": "#9ca4b8", "tenue": "#5b6275",
            "acento": "#aeb9d6", "acento2": "#c79db0", "sobre_acento": "#090b10",
            "alerta": "#e88b9c", "aviso": "#e2bd86", "bien": "#92c9a0",
        },
        "claro": {
            "fondo": "#f3f4f8", "fondo2": "#e6e9f0", "fondo3": "#d5dae6",
            "texto": "#151824", "texto2": "#4b5166", "tenue": "#7d8499",
            "acento": "#46547a", "acento2": "#7c4c63", "sobre_acento": "#f7f8fb",
            "alerta": "#b6384e", "aviso": "#8f6218", "bien": "#2f6f44",
        },
    },
    "catppuccin": {
        "oscuro": {
            "fondo": "#1e1e2e", "fondo2": "#28283d", "fondo3": "#3b3d54",
            "texto": "#cdd6f4", "texto2": "#a6adc8", "tenue": "#6c7086",
            "acento": "#cba6f7", "acento2": "#89b4fa", "sobre_acento": "#1e1e2e",
            "alerta": "#f38ba8", "aviso": "#f9e2af", "bien": "#a6e3a1",
        },
        "claro": {
            "fondo": "#eff1f5", "fondo2": "#e6e9ef", "fondo3": "#ccd0da",
            "texto": "#4c4f69", "texto2": "#5c5f77", "tenue": "#8c8fa1",
            "acento": "#8839ef", "acento2": "#1e66f5", "sobre_acento": "#eff1f5",
            "alerta": "#d20f39", "aviso": "#df8e1d", "bien": "#40a02b",
        },
    },
    "nord": {
        "oscuro": {
            "fondo": "#242933", "fondo2": "#2e3440", "fondo3": "#3b4252",
            "texto": "#eceff4", "texto2": "#d8dee9", "tenue": "#7b88a1",
            "acento": "#88c0d0", "acento2": "#81a1c1", "sobre_acento": "#242933",
            "alerta": "#bf616a", "aviso": "#ebcb8b", "bien": "#a3be8c",
        },
        "claro": {
            "fondo": "#f4f6fa", "fondo2": "#e5e9f0", "fondo3": "#d8dee9",
            "texto": "#2e3440", "texto2": "#4c566a", "tenue": "#7b88a1",
            "acento": "#5e81ac", "acento2": "#4c6a92", "sobre_acento": "#f4f6fa",
            "alerta": "#bf616a", "aviso": "#b5852f", "bien": "#5f8545",
        },
    },
    "tokyo": {
        "oscuro": {
            "fondo": "#1a1b26", "fondo2": "#24283b", "fondo3": "#343b58",
            "texto": "#c0caf5", "texto2": "#9aa5ce", "tenue": "#565f89",
            "acento": "#7aa2f7", "acento2": "#bb9af7", "sobre_acento": "#1a1b26",
            "alerta": "#f7768e", "aviso": "#e0af68", "bien": "#9ece6a",
        },
        "claro": {
            "fondo": "#e6e7ed", "fondo2": "#d5d6db", "fondo3": "#c4c6cf",
            "texto": "#343b58", "texto2": "#4c505e", "tenue": "#737aa2",
            "acento": "#34548a", "acento2": "#5a4a78", "sobre_acento": "#e6e7ed",
            "alerta": "#8c4351", "aviso": "#8f5e15", "bien": "#485e30",
        },
    },
    "gruvbox": {
        "oscuro": {
            "fondo": "#1d2021", "fondo2": "#282828", "fondo3": "#3c3836",
            "texto": "#ebdbb2", "texto2": "#d5c4a1", "tenue": "#928374",
            "acento": "#fabd2f", "acento2": "#fe8019", "sobre_acento": "#1d2021",
            "alerta": "#fb4934", "aviso": "#fabd2f", "bien": "#b8bb26",
        },
        "claro": {
            "fondo": "#fbf1c7", "fondo2": "#ebdbb2", "fondo3": "#d5c4a1",
            "texto": "#3c3836", "texto2": "#504945", "tenue": "#7c6f64",
            "acento": "#b57614", "acento2": "#af3a03", "sobre_acento": "#fbf1c7",
            "alerta": "#9d0006", "aviso": "#b57614", "bien": "#79740e",
        },
    },
    "everforest": {
        "oscuro": {
            "fondo": "#232a2e", "fondo2": "#2d353b", "fondo3": "#3d484d",
            "texto": "#d3c6aa", "texto2": "#a7c080", "tenue": "#7a8478",
            "acento": "#a7c080", "acento2": "#7fbbb3", "sobre_acento": "#232a2e",
            "alerta": "#e67e80", "aviso": "#dbbc7f", "bien": "#a7c080",
        },
        "claro": {
            "fondo": "#fdf6e3", "fondo2": "#f4f0d9", "fondo3": "#e6e2cc",
            "texto": "#4b565c", "texto2": "#5c6a72", "tenue": "#829181",
            "acento": "#5a8030", "acento2": "#3a94c5", "sobre_acento": "#fdf6e3",
            "alerta": "#c43e41", "aviso": "#b57d15", "bien": "#5a8030",
        },
    },
    "rose-pine": {
        "oscuro": {
            "fondo": "#191724", "fondo2": "#1f1d2e", "fondo3": "#312e47",
            "texto": "#e0def4", "texto2": "#c4a7e7", "tenue": "#6e6a86",
            "acento": "#ebbcba", "acento2": "#9ccfd8", "sobre_acento": "#191724",
            "alerta": "#eb6f92", "aviso": "#f6c177", "bien": "#9ccfd8",
        },
        "claro": {
            "fondo": "#faf4ed", "fondo2": "#f2e9e1", "fondo3": "#dfdad9",
            "texto": "#575279", "texto2": "#797593", "tenue": "#9893a5",
            "acento": "#b4637a", "acento2": "#56949f", "sobre_acento": "#faf4ed",
            "alerta": "#b4637a", "aviso": "#c47d1e", "bien": "#286983",
        },
    },
}

PALETA_NOMBRES = {
    "fondo": ("Del fondo", "Wallpaper"),
    "nocturno": ("Nocturno", "Nocturne"),
    "catppuccin": ("Catppuccin", "Catppuccin"),
    "nord": ("Nord", "Nord"),
    "tokyo": ("Tokyo Night", "Tokyo Night"),
    "gruvbox": ("Gruvbox", "Gruvbox"),
    "everforest": ("Everforest", "Everforest"),
    "rose-pine": ("Rosé Pine", "Rosé Pine"),
}


def paleta_guardada():
    try:
        n = (TEMA / "palette").read_text().strip()
    except OSError:
        return "fondo"
    return n if n in PALETAS else "fondo"


def paleta(ruta, m="oscuro"):
    sel = paleta_guardada()
    if sel in PALETAS:
        return dict(PALETAS[sel][m])
    return paleta_hc(*matiz(ruta), m)


def paleta_hc(h, c, m="oscuro"):
    """La paleta a partir del matiz y el croma (thumbnails.py la guarda para el selector)."""
    c = min(0.13, max(0.02, c))
    t = min(c, 0.022)
    if m == "claro":                      # los mismos papeles al revés: fondo claro, texto y acento oscuros
        ca = max(c, 0.075)                # con un fondo casi gris el acento oscuro quedaba gris sucio: le da un poco de su color
        return {
            "fondo": rgb(0.97, t*.5, h), "fondo2": rgb(0.93, t*.7, h), "fondo3": rgb(0.87, t*.9, h),
            "texto": rgb(0.25, t*.8, h), "texto2": rgb(0.42, t, h), "tenue": rgb(0.56, t, h),
            "acento": rgb(0.50, ca, h), "acento2": rgb(0.48, ca*.9, (h + 35) % 360),
            "sobre_acento": rgb(0.98, t*.3, h),
            "alerta": "#c0304a", "aviso": "#94630a", "bien": "#2e7a3a",   # los mismos avisos, oscuros para leerse
        }
    return {
        "fondo": rgb(0.140, t*.8, h), "fondo2": rgb(0.195, t, h), "fondo3": rgb(0.275, t*1.15, h),
        "texto": rgb(0.92, t*.45, h), "texto2": rgb(0.71, t, h), "tenue": rgb(0.47, t, h),
        "acento": rgb(0.79, c, h), "acento2": rgb(0.68, c*.9, (h + 35) % 360),
        "sobre_acento": rgb(0.145, t, h),
        "alerta": "#f38ba8", "aviso": "#f9c77e", "bien": "#a6d9a0",   # fijos: significan algo
    }


def terminal(p, m="oscuro"):
    """Colores de kitty. El azul toma el acento; rojo, verde y amarillo siguen siendo reconocibles."""
    h = oklch([int(p["acento"][i:i+2], 16) for i in (1, 3, 5)])[2]

    def tono(base):                       # lo aparta del acento para que no se confundan
        d = (base - h + 180) % 360 - 180
        return (h + math.copysign(30, d)) % 360 if abs(d) < 30 else base

    k = {"background": p["fondo"], "foreground": p["texto"], "cursor": p["acento"], "cursor_text_color": p["fondo"],
         "selection_background": p["fondo3"], "selection_foreground": p["texto"], "url_color": p["acento2"],
         "active_border_color": p["acento"], "inactive_border_color": p["fondo3"],
         # Pestañas: la activa con el acento del mundo, las otras apagadas sobre la barra del fondo
         "active_tab_background": p["acento"], "active_tab_foreground": p["sobre_acento"],
         "inactive_tab_background": p["fondo2"], "inactive_tab_foreground": p["texto2"], "tab_bar_background": p["fondo"],
         "color0": p["fondo2"], "color8": rgb(0.62, 0.02, h), "color7": p["texto"], "color15": rgb(0.97, 0.006, h),
         "color4": p["acento"], "color12": rgb(0.89, 0.07, h)}
    L, L2 = 0.74, 0.84
    if m == "claro":                      # en claro el "negro" es oscuro y el "blanco" se sigue leyendo
        k.update({"color0": p["texto"], "color8": rgb(0.50, 0.02, h), "color7": p["texto2"], "color15": p["texto"],
                  "color12": rgb(0.42, 0.07, h)})
        L, L2 = 0.50, 0.42
    for i, base, c in ((1, 20, .13), (2, 145, .10), (3, 90, .10), (5, 325, .10), (6, 200, .08)):
        k[f"color{i}"], k[f"color{i+8}"] = rgb(L, c, tono(base)), rgb(L2, c*.85, tono(base))
    return "".join(f"{a} {b}\n" for a, b in k.items())


# Lo que cambia con el nivel de efectos: cuánto se ve el fondo a través de kitty y el rastro del cursor
VIDRIO_KITTY = {"ahorro": ("1.0", 0), "equilibrado": ("0.86", 0), "completo": ("0.8", 3)}


def nivel_efectos():
    """El nivel guardado por «remanso efectos»; lo que falte o no se entienda cuenta como equilibrado (igual que effects.lua)."""
    try:
        n = (TEMA / "effects").read_text().strip()
    except OSError:
        return "equilibrado"
    return n if n in VIDRIO_KITTY else "equilibrado"


def kitty_conf(p, m, aviso):
    """El kitty.conf generado: colores del fondo, más la transparencia y el cursor del nivel de efectos."""
    opacidad, rastro = VIDRIO_KITTY[nivel_efectos()]
    return f"# {aviso}\n" + terminal(p, m) + f"background_opacity {opacidad}\ncursor_trail {rastro}\n"


def escribir(p, txt):
    """Escritura atómica: nadie lee un archivo a medias."""
    p.parent.mkdir(parents=True, exist_ok=True)
    tmp = p.with_name(p.name + ".tmp")
    tmp.write_text(txt)
    os.replace(tmp, p)


def rgba(x, a):
    return "rgba(%d, %d, %d, %.2f)" % (*(int(x[i:i+2], 16) for i in (1, 3, 5)), a)


def btop_tema(p, m="oscuro"):
    """Tema de btop con la paleta del fondo (obsidiana sobria en modo oscuro)."""
    bg = p["fondo"]
    fg = p["texto"]
    fg2 = p["texto2"]
    dim = p["tenue"]
    f2 = p["fondo2"]
    f3 = p["fondo3"]
    ac = p["acento"]
    ac2 = p["acento2"]
    ok = p["bien"]
    av = p["aviso"]
    al = p["alerta"]
    oscuro = m == "oscuro"
    sel_bg = f2 if oscuro else f3
    meter = f2 if oscuro else f3
    div = f3 if oscuro else dim
    mem_box = fg2 if oscuro else ok
    net_box = ac2
    proc_box = dim if oscuro else fg2
    return (
        f'theme[main_bg]="{bg}"\n'
        f'theme[main_fg]="{fg}"\n'
        f'theme[title]="{fg}"\n'
        f'theme[hi_fg]="{ac}"\n'
        f'theme[selected_bg]="{sel_bg}"\n'
        f'theme[selected_fg]="{ac}"\n'
        f'theme[inactive_fg]="{dim}"\n'
        f'theme[graph_text]="{fg2}"\n'
        f'theme[meter_bg]="{meter}"\n'
        f'theme[proc_misc]="{fg2}"\n'
        f'theme[cpu_box]="{ac}"\n'
        f'theme[mem_box]="{mem_box}"\n'
        f'theme[net_box]="{net_box}"\n'
        f'theme[proc_box]="{proc_box}"\n'
        f'theme[div_line]="{div}"\n'
        f'theme[temp_start]="{ok}"\n'
        f'theme[temp_mid]="{av}"\n'
        f'theme[temp_end]="{al}"\n'
        f'theme[cpu_start]="{ac2}"\n'
        f'theme[cpu_mid]="{ac}"\n'
        f'theme[cpu_end]="{al}"\n'
        f'theme[free_start]="{ok}"\n'
        f'theme[free_mid]="{ac2}"\n'
        f'theme[free_end]="{ac}"\n'
        f'theme[cached_start]="{fg2}"\n'
        f'theme[cached_mid]="{ac2}"\n'
        f'theme[cached_end]="{ac}"\n'
        f'theme[available_start]="{f2}"\n'
        f'theme[available_mid]="{fg2}"\n'
        f'theme[available_end]="{ok}"\n'
        f'theme[used_start]="{av}"\n'
        f'theme[used_mid]="{av}"\n'
        f'theme[used_end]="{al}"\n'
        f'theme[download_start]="{ac2}"\n'
        f'theme[download_mid]="{ac}"\n'
        f'theme[download_end]="{ok}"\n'
        f'theme[upload_start]="{ac}"\n'
        f'theme[upload_mid]="{av}"\n'
        f'theme[upload_end]="{al}"\n'
        f'theme[process_start]="{ok}"\n'
        f'theme[process_mid]="{av}"\n'
        f'theme[process_end]="{al}"\n'
    )


def shell_theme_zsh(p, m="oscuro"):
    """Tema dinámico para fzf, bat y prompt ligero de zsh sin dependencias pesadas."""
    bg = p["fondo"]
    f2 = p["fondo2"]
    f3 = p["fondo3"]
    fg = p["texto"]
    fg2 = p["texto2"]
    dim = p["tenue"]
    ac = p["acento"]
    ac2 = p["acento2"]
    av = p["aviso"]
    al = p["alerta"]
    return (
        f'# generated by wallpaper-theme.py, do not edit\n'
        f'export REMANSO_ACCENT="{ac}"\n'
        f'export REMANSO_MODE="{m}"\n'
        f'export BAT_THEME="base16"\n'
        f'export FZF_DEFAULT_OPTS="--color=bg:{bg},bg+:{f2},fg:{fg},fg+:{fg},hl:{ac},hl+:{ac},border:{f3},pointer:{ac},prompt:{ac},info:{fg2},marker:{ac2},spinner:{ac},header:{fg2} --border=rounded --prompt=\'❯ \' --pointer=\'▸\'"\n'
        f'if [[ -n "${{ZSH_VERSION:-}}" && -z "${{ZSH_THEME:-}}" ]]; then\n'
        f'  setopt prompt_subst\n'
        f'  _remanso_git_prompt() {{\n'
        f'    local b\n'
        f'    b=$(command git symbolic-ref --short HEAD 2>/dev/null || command git rev-parse --short HEAD 2>/dev/null) || return\n'
        f'    if command git diff --quiet --ignore-submodules HEAD 2>/dev/null && command git diff --cached --quiet --ignore-submodules 2>/dev/null; then\n'
        f'      printf " %%F{{{fg2}}}%s%%f" "$b"\n'
        f'    else\n'
        f'      printf " %%F{{{av}}}%s*%%f" "$b"\n'
        f'    fi\n'
        f'  }}\n'
        f'  PROMPT=\'%F{{{ac}}}%~%f$(_remanso_git_prompt) %(?.%F{{{ac}}}.%F{{{al}}})❯%f \'\n'
        f'  RPROMPT=\'%F{{{dim}}}%(1j.[%j] .)%f\'\n'
        f'fi\n'
    )


def yazi_tema(p, m="oscuro"):
    """Tema dinámico de yazi con la paleta del fondo."""
    bg, f2, f3 = p["fondo"], p["fondo2"], p["fondo3"]
    fg, fg2, dim = p["texto"], p["texto2"], p["tenue"]
    ac, ac2, sa = p["acento"], p["acento2"], p["sobre_acento"]
    al, av, ok = p["alerta"], p["aviso"], p["bien"]
    return (
        f'# generated by wallpaper-theme.py, do not edit\n'
        f'[mgr]\n'
        f'cwd = {{ fg = "{ac}" }}\n'
        f'hovered = {{ bg = "{f3}", fg = "{fg}", bold = true }}\n'
        f'preview_hovered = {{ bg = "{f2}", fg = "{fg}" }}\n'
        f'find_keyword = {{ fg = "{av}", bold = true }}\n'
        f'find_position = {{ fg = "{ac2}" }}\n'
        f'marker_copied = {{ fg = "{ok}", bg = "{ok}" }}\n'
        f'marker_cut = {{ fg = "{al}", bg = "{al}" }}\n'
        f'marker_selected = {{ fg = "{ac}", bg = "{ac}" }}\n'
        f'border_symbol = "│"\n'
        f'border_style = {{ fg = "{f3}" }}\n\n'
        f'[tabs]\n'
        f'active = {{ fg = "{sa}", bg = "{ac}", bold = true }}\n'
        f'inactive = {{ fg = "{fg2}", bg = "{f2}" }}\n\n'
        f'[mode]\n'
        f'normal_main = {{ fg = "{sa}", bg = "{ac}", bold = true }}\n'
        f'normal_alt = {{ fg = "{fg}", bg = "{f3}" }}\n'
        f'select_main = {{ fg = "{sa}", bg = "{ac2}", bold = true }}\n'
        f'select_alt = {{ fg = "{fg}", bg = "{f3}" }}\n'
        f'unset_main = {{ fg = "{sa}", bg = "{al}", bold = true }}\n'
        f'unset_alt = {{ fg = "{fg}", bg = "{f3}" }}\n\n'
        f'[status]\n'
        f'overall = {{ fg = "{fg2}", bg = "{bg}" }}\n'
        f'sep_left = {{ open = "", close = "" }}\n'
        f'sep_right = {{ open = "", close = "" }}\n'
        f'progress_label = {{ fg = "{fg}", bold = true }}\n'
        f'progress_normal = {{ fg = "{ac}", bg = "{f2}" }}\n'
        f'progress_error = {{ fg = "{al}", bg = "{f2}" }}\n\n'
        f'[input]\n'
        f'border = {{ fg = "{ac}" }}\n'
        f'title = {{ fg = "{fg}" }}\n'
        f'value = {{ fg = "{fg}" }}\n'
        f'selected = {{ reversed = true }}\n\n'
        f'[pick]\n'
        f'border = {{ fg = "{f3}" }}\n'
        f'active = {{ fg = "{ac}", bold = true }}\n'
        f'inactive = {{ fg = "{fg2}" }}\n\n'
        f'[which]\n'
        f'mask = {{ bg = "{bg}" }}\n'
        f'cand = {{ fg = "{ac}" }}\n'
        f'rest = {{ fg = "{dim}" }}\n'
        f'desc = {{ fg = "{fg2}" }}\n'
        f'separator_style = {{ fg = "{dim}" }}\n\n'
        f'[confirm]\n'
        f'border = {{ fg = "{ac}" }}\n'
        f'title = {{ fg = "{fg}" }}\n'
        f'content = {{ fg = "{fg2}" }}\n'
        f'btn_yes = {{ fg = "{sa}", bg = "{ac}", bold = true }}\n'
        f'btn_no = {{ fg = "{fg2}", bg = "{f2}" }}\n\n'
        f'[notify]\n'
        f'title_info = {{ fg = "{ac}" }}\n'
        f'title_warn = {{ fg = "{av}" }}\n'
        f'title_error = {{ fg = "{al}" }}\n'
    )


def cava_tema(p, m="oscuro"):
    """Tema dinámico de cava en degradado obsidiana → acento."""
    f3, ac2, ac, fg2, fg = p["fondo3"], p["acento2"], p["acento"], p["texto2"], p["texto"]
    return (
        f'# generated by wallpaper-theme.py, do not edit\n'
        f'[color]\n'
        f'gradient = 1\n'
        f'gradient_count = 6\n'
        f"gradient_color_1 = '{f3}'\n"
        f"gradient_color_2 = '{ac2}'\n"
        f"gradient_color_3 = '{ac}'\n"
        f"gradient_color_4 = '{ac}'\n"
        f"gradient_color_5 = '{fg2}'\n"
        f"gradient_color_6 = '{fg}'\n"
    )


def mundo(imagen, tabla):
    """El mundo de un fondo de Remanso: {"es": {"nombre", "frase"}, "en": {...}}, o None (fondo propio, tabla rota).
    Si existe mundos.custom.json al lado de la tabla, sus entradas se mezclan encima y ganan."""
    base = {}
    tpath = Path(tabla)
    for ruta in (tpath, tpath.with_name("mundos.custom.json")):
        try:
            datos = json.loads(ruta.read_text())
            if isinstance(datos, dict):
                base.update(datos)
        except (OSError, ValueError):
            pass
    m = base.get(Path(str(imagen)).name)
    return m if isinstance(m, dict) else None


def generar(p, imagen, m="oscuro"):
    aviso = "generated by wallpaper-theme.py, do not edit"
    css = f"/* {aviso} */\n" + "".join(f"@define-color {k} {v};\n" for k, v in p.items())
    # El vidrio de la barra: en claro más tupido, o sobre un fondo oscuro queda gris turbio
    css += f"@define-color vidrio alpha(@fondo, {0.82 if m == 'claro' else 0.55});\n"
    escribir(TEMA / "colors.css", css)
    escribir(TEMA / "colors.json", json.dumps({**p, "image": str(imagen), "mode": m, "mundo": mundo(imagen, TEMA / "mundos.json")},
                                              indent=1))

    rampa = [p[k] for k in ("fondo3", "fondo2", "fondo3", "tenue", "tenue", "acento2", "texto2", "texto",
                            "texto2", "fondo2", "fondo3", "acento2", "acento", "acento", "acento2", "texto")]
    # Mismos nombres que usaban wallust y los demás temas de los dots.
    gtk = f"/* {aviso} */\n@define-color foreground {p['texto']};\n@define-color background {p['fondo']};\n"
    gtk += f"@define-color background-alt {rgba(p['fondo2'], .25)};\n@define-color cursor {p['texto']};\n"
    gtk += "".join(f"@define-color color{i} {c};\n" for i, c in enumerate(rampa))
    escribir(CFG / "waybar/wallust/colors-waybar.css", gtk)

    f, t, a, a2, sa, al = (p[k] for k in ("fondo", "texto", "acento", "acento2", "sobre_acento", "alerta"))
    r = {"active-background": a, "active-foreground": sa, "normal-background": f, "normal-foreground": t,
         "urgent-background": al, "urgent-foreground": sa, "selected-normal-background": a,
         "selected-normal-foreground": sa, "selected-active-background": a, "selected-active-foreground": sa,
         "selected-urgent-background": al, "selected-urgent-foreground": sa,
         "alternate-normal-background": f, "alternate-normal-foreground": t,
         "alternate-active-background": a2, "alternate-active-foreground": sa,
         "alternate-urgent-background": al, "alternate-urgent-foreground": sa,
         "background-color": f, "background": rgba(f, .92), "foreground": t, "border-color": a,
         "acento": a, "acento-suave": rgba(a, .22), "acento-borde": rgba(a, .45), "fondo": rgba(f, .95),
         "fondo2": p["fondo2"], "texto2": p["texto2"],
         # El vidrio de la barra, ya con el alfa del modo: rofi no sabe si es claro u oscuro
         "vidrio": rgba(f, .82 if m == "claro" else .55), "vidrio-borde": rgba(t, .25 if m == "claro" else .16)}
    r.update({f"color{i}": c for i, c in enumerate(rampa)})
    escribir(CFG / "rofi/wallust/colors-rofi.rasi",
             f"/* {aviso} */\n* {{\n" + "".join(f"{k}: {v};\n" for k, v in r.items()) + "}\n")

    escribir(TEMA / "kitty.conf", kitty_conf(p, m, aviso))
    escribir(CFG / "btop/themes/remanso.theme", f"# {aviso}\n" + btop_tema(p, m))
    escribir(TEMA / "shell-theme.zsh", shell_theme_zsh(p, m))
    if (CFG / "yazi").is_dir():
        escribir(CFG / "yazi/theme.toml", yazi_tema(p, m))
    if (CFG / "cava").is_dir():
        escribir(CFG / "cava/themes/remanso", cava_tema(p, m))
        subprocess.run(["pkill", "-USR1", "cava"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    h = lambda c, al: f"rgba({c[1:]}{al})"
    lua = (f'hl.config({{ general = {{ col = {{ active_border = {{ colors = {{ "{h(a,"dd")}", "{h(a2,"66")}" }}, angle = 45 }}, '
           f'inactive_border = "{h(p["fondo3"],"55")}" }} }}, '
           f'group = {{ col = {{ border_active = "{h(a,"ee")}", border_inactive = "{h(p["fondo3"],"55")}" }}, '
           f'groupbar = {{ col = {{ active = "{h(p["fondo3"],"e6")}", inactive = "{h(f,"99")}" }} }} }} }})')
    escribir(TEMA / "hypr.lua", f"-- {aviso}\n{lua}\n")
    return lua


NIEBLA = ((0.0, 0.88), (0.28, 0.55), (0.58, 0.0))   # (alto desde abajo, opacidad de la niebla)
LUZ_OSCURO = 0.88                                    # el mundo casi tal cual: apenas más oscuro
LUZ_CLARO = 0.15                                     # en claro, apenas más claro


def niebla_mascara(alto):
    """Una columna de opacidades (0-255) de arriba abajo, lineal entre los puntos de NIEBLA."""
    col = []
    for y in range(alto):
        f = 1 - (y + 0.5) / alto                     # 0 abajo, 1 arriba
        a = 0.0
        for (f0, a0), (f1, a1) in zip(NIEBLA, NIEBLA[1:]):
            if f0 <= f <= f1:
                a = a0 + (a1 - a0) * (f - f0) / (f1 - f0)
                break
        col.append(round(a * 255))
    m = Image.new("L", (1, alto)); m.putdata(col)
    return m


def foto_bloqueo(imagen, nombres, m, fondo=None):
    """Fondo de bloqueo nítido con una niebla del color del tema que sube desde abajo (ahí van las letras).
    Se hace una vez al cambiar de fondo: hyprlock no calcula nada al bloquear. False si la imagen no se pudo leer."""
    try:
        if fondo is None:
            fondo = paleta(imagen, m)["fondo"]
        im = Image.open(imagen)
        im.draft("RGB", (1920, 1920))
        im = im.convert("RGB")
        im.thumbnail((1920, 1920))
        if m == "claro":
            im = Image.blend(im, Image.new("RGB", im.size, (255, 255, 255)), LUZ_CLARO)
        else:
            im = ImageEnhance.Brightness(im).enhance(LUZ_OSCURO)
        color = tuple(int(fondo[i:i + 2], 16) for i in (1, 3, 5))
        im = Image.composite(Image.new("RGB", im.size, color), im, niebla_mascara(im.height).resize(im.size))
        CACHE.mkdir(parents=True, exist_ok=True)
        for n in nombres:
            tmp = CACHE / (n + ".tmp")
            im.save(tmp, "JPEG", quality=88)
            os.replace(tmp, CACHE / (n + ".jpg"))
        return True
    except (OSError, ValueError, KeyError):
        return False                      # sin imagen, el bloqueo usa el color de fondo


def profundidad(imagen=None):
    """La hora detrás del personaje (profundidad.py). Sin imagen rehace el recorte de cada pantalla; con imagen
    pide recortar ese fondo en segundo plano, si está encendido. Nunca impide cambiar el fondo."""
    try:
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        import profundidad as pr
        if imagen:
            pr.lanzar(imagen)
        else:
            pr.rehacer()
    except Exception:             # noqa: BLE001 - es un adorno del bloqueo: si falla, el bloqueo queda como siempre
        pass


def para_pantalla(imagen, monitor):
    """La imagen que muestra esa pantalla: en una más alta que ancha (contando el giro), la versión vertical del
    fondo (verticales/<mismo nombre>, junto al fondo) si existe. Como fondo-pantalla.sh."""
    try:
        f = Path(imagen)
        if not monitor or f.parent.name == "verticales":
            return imagen
        r = subprocess.run(["hyprctl", "monitors", "-j"], capture_output=True, text=True, timeout=5)
        for x in json.loads(r.stdout or "[]"):
            if x.get("name") == monitor:
                an, al = (x["height"], x["width"]) if x.get("transform", 0) % 2 else (x["width"], x["height"])
                if al > an:
                    for e in (".jpg", ".jpeg", ".png", ".webp", ".JPG", ".JPEG", ".PNG", ".WEBP"):
                        v = f.parent / "verticales" / (f.stem + e)
                        if v.is_file() and v.stat().st_size > 0:
                            return str(v)
    except (OSError, ValueError, KeyError, TypeError, subprocess.SubprocessError):
        pass
    return imagen


def foto_pantalla(imagen, monitor, m, fondo):
    """La foto de bloqueo de una pantalla, con la imagen que ella muestra; devuelve cuál fue. Si la versión
    vertical está dañada, el fondo tal cual (como el selector)."""
    propia = para_pantalla(imagen, monitor)
    if not foto_bloqueo(propia, ["lock-" + monitor], m, fondo) and propia != imagen:
        propia = imagen
        foto_bloqueo(imagen, ["lock-" + monitor], m, fondo)
    escribir(CACHE / f"lock-{monitor}.src", str(Path(propia).resolve()))   # al cambiar de modo se rehace desde aquí
    profundidad()
    return propia


def rehacer_pantalla(imagen, monitor):
    """--lock-photo: la pantalla se giró; solo cambia su foto de bloqueo, no los colores."""
    m = modo()
    profundidad(foto_pantalla(imagen, monitor, m, paleta(imagen, m)["fondo"]))


def bloqueo(p, imagen, monitor, m="oscuro"):
    """Las fotos y los colores del bloqueo. Devuelve la imagen que muestra esa pantalla."""
    CACHE.mkdir(parents=True, exist_ok=True)
    foto_bloqueo(imagen, ["lock"], m, p["fondo"])
    propia = foto_pantalla(imagen, monitor, m, p["fondo"]) if monitor else imagen
    c = "".join(f"${k} = rgb({v[1:]})\n" for k, v in p.items())
    c += f"$campo = rgba({p['fondo'][1:]}d9)\n"
    c += f"$vidrio = rgba({p['fondo'][1:]}{'d1' if m == 'claro' else '8c'})\n"   # 82 % en claro, 55 % en oscuro, como la barra
    c += f"$bordeVidrio = rgba({p['texto'][1:]}29)\n"
    bl = lambda m, f, z: f"background {{\n    monitor = {m}\n    path = {f}\n    color = $fondo\n    zindex = {z}\n}}\n"
    c += bl("", "$HOME/.cache/alejodots/lock.jpg", -2)
    for f in sorted(CACHE.glob("lock-*.jpg")):
        c += bl(f.stem[5:], f"$HOME/.cache/alejodots/{f.name}", -1)
    escribir(TEMA / "lockscreen.conf", "# generated by wallpaper-theme.py, do not edit\n" + c)
    return propia


def correr(*cmd):
    try:
        return subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=8).returncode
    except (OSError, subprocess.TimeoutExpired):
        return 1


def recargar_kitty():
    """Pide a cada kitty que relea su configuración. Solo a los que atienden SIGUSR1: a otro lo cerraría."""
    for d in Path(os.environ.get("PROC") or "/proc").glob("[0-9]*"):
        try:
            if (d / "comm").read_text().strip() != "kitty" or d.stat().st_uid != os.getuid():
                continue
            m = {a: int(b, 16) for a, b in (x.split(":") for x in (d / "status").read_text().splitlines() if x[:6] in ("SigBlk", "SigCgt"))}
            if (m["SigBlk"] | m["SigCgt"]) >> (signal.SIGUSR1 - 1) & 1:
                os.kill(int(d.name), signal.SIGUSR1)
        except (OSError, ValueError, KeyError):
            pass                          # se cerró mientras tanto


def solo_terminal():
    """Rehace el kitty.conf con la paleta ya guardada y el nivel de efectos, y recarga las kitty abiertas.
    Lo usan install.sh al actualizar y «remanso efectos» al cambiar de nivel."""
    p = json.loads((TEMA / "colors.json").read_text())
    escribir(TEMA / "kitty.conf", kitty_conf(p, modo(), "generated by wallpaper-theme.py, do not edit"))
    recargar_kitty()


ICONOS, BASE = "alejo-dots", "Flat-Remix-Blue-Dark"
VARIANTE = re.compile(r"^folder-(black|blue|brown|cyan|green|grey|magenta|orange|red|teal|violet|yellow)[-_.]")


def luz(nombre, m):
    """El tema base del modo: Flat-Remix-...-Dark en oscuro, -Light en claro."""
    return nombre.replace("-Dark", "-Light") if m == "claro" else nombre


def carpetas(p, m="oscuro"):
    """Tema de iconos pequeño: solo las carpetas, con el acento. Todo lo demás sale del tema original, que no se toca."""
    datos = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
    BASE_M = luz(BASE, m)
    base = next((b / BASE_M / "places/scalable" for b in (Path.home() / ".icons", datos / "icons", Path("/usr/share/icons"))
                 if (b / BASE_M / "places/scalable/folder.svg").is_file()), None)
    if base is None:
        return False
    d = datos / "icons" / ICONOS
    sello = d / ".color"
    _, c, h = oklch([int(p["acento"][i:i+2], 16) for i in (1, 3, 5)])
    claro, oscuro = rgb(0.66, c * 1.1, h), rgb(0.50, c, h)    # más fuertes que el acento: el dibujo blanco se distingue
    marca = claro if m == "oscuro" else f"claro:{claro}"
    if sello.is_file() and sello.read_text() == marca:
        return True
    for f in base.glob("*.svg"):
        if VARIANTE.match(f.name):
            continue
        t = f.read_text(errors="replace")
        if "#367bf0" in t or "#2b62c0" in t:
            escribir(d / "places/scalable" / f.name, t.replace("#367bf0", claro).replace("#2b62c0", oscuro))
    escribir(d / "index.theme", f"[Icon Theme]\nName=Remanso\nInherits={BASE_M},hicolor\nDirectories=places/scalable\n\n"
             "[places/scalable]\nContext=Places\nSize=128\nMinSize=1\nMaxSize=512\nType=Scalable\n")
    escribir(sello, marca)
    return True


def aplicar_tema(clave, nuestro, base, m="oscuro"):
    """Solo si la persona usa el tema de Remanso (o su base clara u oscura): si eligió otro, se respeta."""
    k = ("org.gnome.desktop.interface", clave)
    try:
        hoy = subprocess.run(["gsettings", "get", *k], capture_output=True, text=True, timeout=5).stdout.strip().strip("'")
    except (OSError, subprocess.TimeoutExpired):
        return
    if hoy == nuestro:                    # las ventanas abiertas solo releen el tema si el nombre cambia
        correr("gsettings", "set", *k, luz(base, m))
    if hoy in (nuestro, base, luz(base, "claro")):
        correr("gsettings", "set", *k, nuestro)


GTK, GTK_BASE = "alejo-dots", "Flat-Remix-GTK-Blue-Dark"
COLOR = re.compile(r"#([0-9a-fA-F]{6})\b|rgba?\((\d+), (\d+), (\d+)(, [\d.]+)?\)")


def ventanas(p, m="oscuro"):
    """Tema de ventanas GTK: copia del original con su azul y sus grises pasados al color del fondo. El original no se toca."""
    datos = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
    GB = luz(GTK_BASE, m)
    base = next((b / GB for b in (Path.home() / ".themes", datos / "themes", Path("/usr/share/themes"))
                 if (b / GB / "gtk-3.0/gtk.css").is_file()), None)
    if base is None:
        return False
    d = datos / "themes" / GTK
    sello = d / ".color"
    marca = p["acento"] if m == "oscuro" else f"claro:{p['acento']}"
    if sello.is_file() and sello.read_text() == marca and (d / "gtk-3.0/gtk.css").is_file():
        return True
    _, c, h = oklch([int(p["acento"][i:i+2], 16) for i in (1, 3, 5)])
    memoria = {}

    def cambia(v):
        if v in memoria:
            return memoria[v]
        L, C, H = oklch(v) if any(v) else (0, 0, 0)
        if C > .06 and 235 < H < 280:        # los azules del tema: mismo contraste, con el tono del fondo
            x = rgb(max(.05, L - .05 if L < .72 else L), min(.17, c * 1.15) * min(1, C / .2), h)
        elif .003 < C <= .06 and 235 < H < 300:    # los grises azulados
            x = rgb(L, min(C, .014), h)
        else:                                # rojos, verdes y naranjas de aviso, blanco y negro
            x = "#%02x%02x%02x" % v
        memoria[v] = x
        return x

    def pon(m):
        if m[1]:
            return cambia(tuple(int(m[1][i:i+2], 16) for i in (0, 2, 4)))
        x = cambia((int(m[2]), int(m[3]), int(m[4])))
        n = ", ".join(str(int(x[i:i+2], 16)) for i in (1, 3, 5))
        return f"rgba({n}{m[5]})" if m[5] else f"rgb({n})"

    for f in ("gtk-3.0/gtk.css", "gtk-3.0/gtk-dark.css", "gtk-4.0/gtk.css", "gtk-4.0/gtk-dark.css"):
        if (base / f).is_file():
            escribir(d / f, COLOR.sub(pon, (base / f).read_text(errors="replace")))
        elif (d / f).is_file():           # lo que la otra base tenía y esta no
            (d / f).unlink()
    for n in ("gtk-2.0", "gtk-3.0/assets", "gtk-4.0/assets"):      # lo que no cambia se usa desde el original
        if (d / n).is_symlink() and os.readlink(d / n) != str(base / n):
            (d / n).unlink()              # venía de la base del otro modo
        if (base / n).is_dir() and not (d / n).exists():
            (d / n).parent.mkdir(parents=True, exist_ok=True)
            if (d / n).is_symlink():
                (d / n).unlink()
            (d / n).symlink_to(base / n)
    escribir(d / "index.theme", f"[Desktop Entry]\nType=X-GNOME-Metatheme\nName=Remanso\nEncoding=UTF-8\n\n[X-GNOME-Metatheme]\nGtkTheme={GTK}\nIconTheme={ICONOS}\n")
    escribir(sello, marca)
    return True


def es():
    try:
        l = (TEMA / "language").read_text().strip()
    except OSError:
        l = ""
    return (l or os.environ.get("LC_ALL") or os.environ.get("LANG") or "en").startswith("es")


def cambiar_modo():
    """SUPER + SHIFT + T: pasa de oscuro a claro o al revés, con el mismo fondo."""
    m = "oscuro" if modo() == "claro" else "claro"
    escribir(TEMA / "mode", m + "\n")
    correr("gsettings", "set", "org.gnome.desktop.interface", "color-scheme", "prefer-light" if m == "claro" else "prefer-dark")
    try:
        imagen = json.loads((TEMA / "colors.json").read_text()).get("image", "")
    except (OSError, ValueError):
        imagen = ""
    if not imagen or not os.path.isfile(imagen):
        correr("notify-send", "Remanso", ("Modo claro" if m == "claro" else "Modo oscuro") + " al elegir un fondo" if es()
               else ("Light" if m == "claro" else "Dark") + " mode on the next wallpaper")
        return
    aplicar(imagen, "", True, m)
    for orden in ("awww", "swww"):       # pantallas cuyo fondo se puso antes de esta versión: el programa de fondos sabe cuál es
        try:
            q = subprocess.run([orden, "query"], capture_output=True, text=True, timeout=5).stdout
        except (OSError, subprocess.TimeoutExpired):
            continue
        for mon, img in re.findall(r"^:?\s*([\w-]+):.*image: (.+)$", q, re.M):
            if (CACHE / f"lock-{mon}.jpg").is_file() and not (CACHE / f"lock-{mon}.src").is_file():
                escribir(CACHE / f"lock-{mon}.src", img.strip())
        break
    for f in sorted(CACHE.glob("lock-*.src")):    # cada pantalla con su propio fondo
        try:
            foto_bloqueo(f.read_text().strip(), [f.stem], m)
        except OSError:
            pass
    profundidad()
    tit = ("Modo claro" if m == "claro" else "Modo oscuro") if es() else ("Light mode" if m == "claro" else "Dark mode")
    correr(str(CFG / "hypr/UserScripts/isla.sh"), "estado", tit, "", "\uf185" if m == "claro" else "\uf186")


def cambiar_paleta(nombre):
    """Aplica una paleta fija o vuelve a extraer colores del fondo actual."""
    if nombre != "fondo" and nombre not in PALETAS:
        sys.exit(2)
    escribir(TEMA / "palette", nombre + "\n")
    m = modo()
    try:
        imagen = json.loads((TEMA / "colors.json").read_text()).get("image", "")
    except (OSError, ValueError):
        imagen = ""
    if imagen and os.path.isfile(imagen):
        aplicar(imagen, "", True, m)
    elif nombre in PALETAS:
        p = dict(PALETAS[nombre][m])
        lua = generar(p, "", m)
        correr("hyprctl", "eval", lua)
        correr("pkill", "-USR2", "-x", "waybar")
        correr("swaync-client", "-rs")
        recargar_kitty()
        try:
            if carpetas(p, m):
                aplicar_tema("icon-theme", ICONOS, BASE, m)
            if ventanas(p, m):
                aplicar_tema("gtk-theme", GTK, GTK_BASE, m)
        except OSError:
            pass
    etq = PALETA_NOMBRES[nombre][0 if es() else 1]
    tit = f"Paleta: {etq}" if es() else f"Palette: {etq}"
    correr(str(CFG / "hypr/UserScripts/isla.sh"), "estado", tit, "", "\uf1fc")


def aplicar(imagen, monitor, en_vivo, m):
    p = paleta(imagen, m)
    lua = generar(p, Path(imagen).resolve() if imagen else "", m)
    if en_vivo:
        correr("hyprctl", "eval", lua)               # bordes al instante, sin recargar Hyprland
        correr("pkill", "-USR2", "-x", "waybar")     # Waybar relee su estilo
        correr("swaync-client", "-rs")               # SwayNC relee su estilo
        recargar_kitty()
    try:
        listos = carpetas(p, m), ventanas(p, m)
        if listos[0] and en_vivo:
            aplicar_tema("icon-theme", ICONOS, BASE, m)
        if listos[1] and en_vivo:
            aplicar_tema("gtk-theme", GTK, GTK_BASE, m)
    except OSError:
        pass                              # sin permiso o sin espacio: carpetas y ventanas quedan como estaban
    if imagen and os.path.isfile(imagen):
        profundidad(bloqueo(p, imagen, "".join(x for x in monitor if x.isalnum() or x in "-_"), m))
    return p


def main():
    if sys.argv[1:] == ["--terminal"]:
        return solo_terminal()
    if sys.argv[1:] == ["--folders"]:
        return carpetas(json.loads((TEMA / "colors.json").read_text()), modo()) and aplicar_tema("icon-theme", ICONOS, BASE, modo())
    if sys.argv[1:] == ["--windows"]:
        return ventanas(json.loads((TEMA / "colors.json").read_text()), modo()) and aplicar_tema("gtk-theme", GTK, GTK_BASE, modo())
    if sys.argv[1:] == ["--toggle"]:
        return cambiar_modo()
    if len(sys.argv) == 3 and sys.argv[1] == "--palette":
        return cambiar_paleta(sys.argv[2])
    if len(sys.argv) == 4 and sys.argv[1] == "--lock-photo" and os.path.isfile(sys.argv[2]):
        return rehacer_pantalla(sys.argv[2], "".join(x for x in sys.argv[3] if x.isalnum() or x in "-_"))
    args = [x for x in sys.argv[1:] if not x.startswith("--")]
    if len(args) != 1 or not os.path.isfile(args[0]):
        sys.exit("usage: wallpaper-theme.py IMAGE [--no-apply] | --toggle | --palette NAME")
    monitor = next((x[10:] for x in sys.argv if x.startswith("--monitor=")), "")
    print(json.dumps(aplicar(args[0], monitor, "--no-apply" not in sys.argv, modo())))


if __name__ == "__main__":
    main()

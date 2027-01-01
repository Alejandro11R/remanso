#!/usr/bin/env bash
# ==================================================
#  Remanso: installs the whole desktop (Hyprland 0.57+)
#  For Arch, CachyOS and similar, and Fedora 45+. Safe to run again.
#
#    ./install.sh                  install everything
#    ./install.sh --no-packages    configuration only
#    ./install.sh --dry-run        list planned configuration changes
#    ./install.sh --reset          replace the files you edited too (a backup is made)
#    ./install.sh --lang es|en     language (default: the system's)
# ==================================================
set -euo pipefail
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
: "${HOME:?}"; CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
PAQ=1; SIM=0; REINI=0; AVISOS=()
IDI="$(cat "$CFG/alejodots/language" 2>/dev/null || true)"; IDI="${IDI:-${LC_ALL:-${LC_MESSAGES:-${LANG:-en}}}}"
t() { if [[ "$IDI" == es* ]]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }
while (( $# )); do case "$1" in
  --no-packages|--sin-paquetes) PAQ=0 ;; --dry-run|--simular) SIM=1 ;; --reset) REINI=1 ;;
  --lang) IDI="${2:-}"; [[ "$IDI" == es || "$IDI" == en ]] || { echo "--lang es|en"; exit 2; }; shift ;;
  -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
  *) echo "$(t "Opción desconocida" "Unknown option"): $1"; exit 2 ;; esac; shift; done
paso() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
ojo()  { printf '\033[1;33m  ! %s\033[0m\n' "$*"; AVISOS+=("$*"); }
pregunta() { local r=""; [[ -t 0 ]] && read -rp "$1 [$(t s y)/N] " r; [[ "$r" == [sSyY]* ]]; }
[[ $EUID -ne 0 ]] || { echo "$(t "No lo corras con sudo: el script lo pide cuando haga falta." "Do not run it with sudo: it asks when needed.")"; exit 1; }
# El camino depende del programa de paquetes: pacman (Arch, CachyOS…) o dnf (Fedora)
if command -v pacman >/dev/null; then GESTOR=pacman
elif command -v rpm-ostree >/dev/null; then GESTOR=ostree
elif command -v dnf >/dev/null; then GESTOR=dnf
else GESTOR=ninguno; fi
if (( PAQ )); then case $GESTOR in
  ostree) echo "$(t "Fedora Atomic (Silverblue, Sway Atomic…) instala programas con rpm-ostree y este instalador no sabe hacerlo. Instala tú los programas de installer/packages.txt y corre: ./install.sh --sin-paquetes" "Fedora Atomic (Silverblue, Sway Atomic…) installs programs with rpm-ostree and this installer cannot do that. Install the programs of installer/packages.txt yourself and run: ./install.sh --no-packages")"; exit 1 ;;
  ninguno) echo "$(t "Este instalador sabe instalar programas en Arch, CachyOS y Fedora. En otra distribución instala tú los programas de installer/packages.txt (con Hyprland 0.57 o más nuevo) y corre: ./install.sh --sin-paquetes" "This installer can install programs on Arch, CachyOS and Fedora. On another distribution install the programs of installer/packages.txt yourself (with Hyprland 0.57 or newer) and run: ./install.sh --no-packages")"; exit 1 ;;
esac; fi

perfil="${PERFIL:-}"
if [[ -z "$perfil" ]]; then
  # .personal guarda el modelo del equipo del autor; no existe en la versión pública
  if [[ -f "$AQUI/installer/.personal" && "$(cat /sys/class/dmi/id/product_name 2>/dev/null)" == "$(cat "$AQUI/installer/.personal")" ]]; then perfil=propio; else perfil=generico; fi
fi
if [[ $perfil == propio ]]; then echo "$(t "Equipo: el del autor (se conservan sus pantallas)" "Machine: the author's (keeps its screens)")"; else echo "$(t "Equipo: otro PC (se adapta solo)" "Machine: another PC (adapts itself)")"; fi

# ---------- 1. Programas ----------
mapfile -t lista < <(grep -v '^#' "$AQUI/installer/packages.txt" | tr ' ' '\n' | grep .)
if grep -qs 0x8086 "${SYSFS:-/sys}"/class/drm/card*/device/vendor; then lista+=(intel-media-driver); fi
# Temas: solo si no están ya copiados en la carpeta personal
hay() { [[ -d "$HOME/.icons/$1" || -d "$HOME/.themes/$1" || -d "/usr/share/icons/$1" || -d "/usr/share/themes/$1" ]]; }
hay Bibata-Modern-Ice || lista+=(bibata-cursor-theme-bin)
hay Flat-Remix-Blue-Dark || lista+=(flat-remix)
hay Flat-Remix-GTK-Blue-Dark || lista+=(flat-remix-gtk)
programas_arch() {
falta=(); for p in "${lista[@]}"; do pacman -T "$p" >/dev/null 2>&1 || falta+=("$p"); done
if (( PAQ )); then
  paso "$(t "Programas que faltan: ${#falta[@]}" "Missing programs: ${#falta[@]}")"
  (( ${#falta[@]} == 0 )) || echo "  ${falta[*]}"
  if (( ! SIM && ${#falta[@]} )); then
    sudo pacman -Syu      # en Arch, instalar sin actualizar todo puede dañar programas
    ofi=(); aur=()
    for p in "${falta[@]}"; do if pacman -Si "$p" >/dev/null 2>&1; then ofi+=("$p"); else aur+=("$p"); fi; done
    (( ${#ofi[@]} == 0 )) || sudo pacman -S --needed "${ofi[@]}"
    if (( ${#aur[@]} )); then
      ay=""; for x in paru yay; do if command -v $x >/dev/null; then ay=$x; break; fi; done
      if [[ -z "$ay" ]] && pregunta "$(t "Faltan programas de AUR (${aur[*]}). ¿Instalo yay para bajarlos?" "Some programs are only in AUR (${aur[*]}). Install yay to get them?")"; then
        sudo pacman -S --needed base-devel git; t="$(mktemp -d)"
        if git clone -q https://aur.archlinux.org/yay-bin.git "$t/yay" && (cd "$t/yay" && makepkg -si); then ay=yay; fi
      fi
      if [[ -n "$ay" ]]; then "$ay" -S --needed "${aur[@]}" || ojo "$(t "No se instaló todo lo de AUR: ${aur[*]}" "Not everything from AUR was installed: ${aur[*]}")"
      else ojo "$(t "Quedaron sin instalar (AUR): ${aur[*]}" "Not installed (AUR): ${aur[*]}")"; fi
    fi
  fi
fi
}
# shellcheck source=installer/fedora.sh
source "$AQUI/installer/fedora.sh"
case $GESTOR in
  pacman) programas_arch ;;
  dnf) if (( PAQ )); then programas_fedora; fi ;;
esac
if [[ $GESTOR == dnf ]]; then ACTUALIZA="sudo dnf upgrade --refresh"; else ACTUALIZA="sudo pacman -Syu"; fi
if command -v Hyprland >/dev/null; then
  v="$(Hyprland --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1 || true)"
  if [[ -n "$v" && "$(printf '%s\n0.57.0\n' "$v" | sort -V | head -1)" != 0.57.0 ]]; then
    echo "$(t "Tienes Hyprland $v y hace falta 0.57 o más nuevo. Actualiza con: $ACTUALIZA" "You have Hyprland $v and 0.57 or newer is needed. Update with: $ACTUALIZA")"; exit 1
  fi
fi
for c in python3 rsync; do command -v $c >/dev/null || { echo "$(t "Falta $c. Corre el instalador sin --no-packages." "$c is missing. Run the installer without --no-packages.")"; exit 1; }; done

# ---------- 2. Copia adaptada a este PC ----------
T="$(mktemp -d)"; trap 'rm -rf "${T:?}"' EXIT
carpetas=(hypr waybar rofi swaync wlogout quickshell kitty fastfetch fontconfig)
if git -C "$AQUI" rev-parse --git-dir >/dev/null 2>&1; then   # solo lo guardado en git, no archivos sueltos
  mkdir "$T/r"; git -C "$AQUI" ls-files -z config bin | rsync -a --from0 --files-from=- "$AQUI/" "$T/r/"
  for d in "${carpetas[@]}" alejodots systemd; do mv "$T/r/config/$d" "$T/"; done
  mv "$T/r/bin" "$T/bin"; rm -rf "${T:?}/r"
else
  for d in "${carpetas[@]}" alejodots systemd; do cp -a "$AQUI/config/$d" "$T/"; done
  mkdir -p "$T/bin"; find "$AQUI/bin" -maxdepth 1 -type f -exec cp -a {} "$T/bin/" \;   # solo archivos: una carpeta como __pycache__ no se instala
fi
python3 "$AQUI/installer/adapt.py" "$T" "$HOME" "$perfil" "$IDI"

# ---------- 3. Respaldo y copia ----------
EST="${XDG_STATE_HOME:-$HOME/.local/state}/alejodots"
R="$CFG/_alejodots_backup_$(date +%Y%m%d-%H%M%S)"
(cd "$T" && find "${carpetas[@]}" -type f ! -path 'hypr/monitors.*' ! -path 'hypr/custom/*' ! -path 'waybar/wallust/*' ! -path 'rofi/wallust/*' -print0 | sort -z | xargs -0 sha256sum) > "$T/l.files"
plan() { printf '  %-16s %s\n' "$1" "$2"; }

# Conserva las ediciones hechas desde la última instalación. En la simulación
# solo se modifica la copia temporal para que rsync no anuncie esos archivos otra vez.
respeta_ediciones() {
  if [[ -s "$EST/files" && -d "$CFG" ]] && (( ! REINI )); then
    local f
    while IFS= read -r f; do
      if [[ -L "$CFG/${f%%/*}" || ! -f "$T/$f" ]] || cmp -s "$T/$f" "$CFG/$f"; then continue; fi
      if grep -qxF "$(grep -F "  $f" "$T/l.files" | awk -v f="$f" 'substr($0,67)==f')" "$EST/files"; then
        if (( SIM )); then plan "$(t 'Conservar' 'Keep')" "$f"; fi
      elif (( SIM )); then
        plan "$(t 'Guardar .new' 'Save .new')" "$f.new"
      else
        cp -a "$T/$f" "$CFG/$f.new"
        ojo "$(t 'Conservé tu archivo. La versión nueva está en' 'Kept your file. The new version is in') $CFG/$f.new"
      fi
      rm "$T/$f"
    done < <(cd "$CFG" && LC_ALL=C sha256sum -c "$EST/files" 2>/dev/null | sed -n 's/: FAILED$//p')
  fi
}

# Pasa a hypr/custom lo que la persona editó en las carpetas de versiones anteriores
traslada() {
  local que f g
  while IFS='|' read -r que f g; do
    case "$que:$f" in
      mover:*) plan "$(t 'Mover' 'Move')" "$f" ;;
      aviso:hyprland) ojo "$(t 'Tu hyprland.lua quedó guardado en' 'Your hyprland.lua was saved in') $CFG/hypr/$g. $(t 'No se carga: pasa tus líneas a hypr/custom' 'It is not loaded: move your lines to hypr/custom')" ;;
      aviso:sin_lugar) ojo "$(t 'Este archivo ya no se usa. Tu versión está en el respaldo:' 'This file is no longer used. Your version is in the backup:') hypr/$g" ;;
      aviso:quedan) ojo "$(t 'Dejé hypr/UserConfigs y hypr/configs porque tienen archivos tuyos. Los ajustes nuevos van en hypr/custom' 'Left hypr/UserConfigs and hypr/configs because they have files of yours. New settings go in hypr/custom')" ;;
    esac
  done < <(python3 "$AQUI/installer/migrate.py" "$CFG" "$T" "$EST/files" "$R" "$SIM" "$REINI")
}

copia_directorio() {
  local d="$1" solo_nuevos="$2" destino="$CFG/$1" cambio f
  shift 2
  if (( ! SIM )); then
    if (( solo_nuevos )); then set -- "$@" --ignore-existing; fi
    mkdir -p "$destino"
    rsync -a "$@" "$T/$d/" "$destino/"
    return
  fi
  if [[ -L "$CFG/${d%%/*}" ]]; then
    # La instalación reemplaza el enlace, no escribe en el directorio al que apunta.
    if [[ "$d" != */* ]]; then plan "$(t 'Reemplazar' 'Replace')" "$d ($(t 'enlace simbólico' 'symbolic link'))"; fi
    destino="$T/destino-vacio"
  elif [[ ! -d "$destino" ]]; then
    if [[ -e "$destino" ]]; then
      ojo "$(t 'El destino debe ser un directorio' 'The destination must be a directory'): $destino"
      return 1
    fi
    destino="$T/destino-vacio"
  fi
  rsync -acin --out-format='%i|%n' "$@" "$T/$d/" "$destino/" > "$T/plan-copia"
  while IFS='|' read -r cambio f; do
    # Solo contenido y enlaces. Rsync también anuncia directorios, fechas y permisos.
    [[ "$cambio" == '>f'* || "$cambio" == 'cL'* ]] || continue
    if [[ -e "$destino/$f" || -L "$destino/$f" ]]; then
      if (( solo_nuevos )); then plan "$(t 'Conservar' 'Keep')" "$d/$f"
      else plan "$(t 'Reemplazar' 'Replace')" "$d/$f"; fi
    else
      plan "$(t 'Copiar' 'Copy')" "$d/$f"
    fi
  done < "$T/plan-copia"
}

copia_dotfiles() {
  local d f
  local -a ex
  # Un Remanso anterior dejaba el overview corriendo (qs -c overview): con los archivos nuevos se recargaría
  # y se abriría solo. El de ahora se cierra del todo al ocultarlo.
  if (( ! SIM )); then pkill -u "$(id -u)" -f '^qs -c overview$' 2>/dev/null || true; fi
  for d in "${carpetas[@]}"; do
    ex=()
    if [[ $d == hypr && ! -L "$CFG/$d" && -e "$CFG/$d/monitors.lua" ]]; then
      ex+=(--exclude=/monitors.lua --exclude=/monitors.conf)
      if (( SIM )); then
        for f in monitors.lua monitors.conf; do
          if [[ -e "$CFG/$d/$f" ]]; then plan "$(t 'Conservar' 'Keep')" "$d/$f"; fi
        done
      fi
    fi
    if [[ $d == waybar || $d == rofi ]]; then ex+=(--exclude=/wallust); fi
    if [[ $d == hypr ]]; then ex+=(--exclude=/custom); fi      # lo de cada persona: solo se agrega lo que falte
    copia_directorio "$d" 0 "${ex[@]}"
  done
  if (( ! SIM )); then cp "$T/l.files" "$EST/files"; echo "$AQUI" > "$EST/repo"; fi
  # Versiones anteriores dejaban las animaciones en custom: ahora van en alejo/ y cambian con el nivel de efectos.
  # Solo se aparta si nadie la editó.
  f="$CFG/hypr/custom/animations.lua"
  if [[ -f "$f" && "$(sha256sum < "$f")" == 09ea56b9f3d010d6c3a86c073731df3d7c94609ce7372ec49a0c35e402302059* ]]; then
    if (( SIM )); then plan "$(t 'Reemplazar' 'Replace')" hypr/custom/animations.lua
    else mkdir -p "$R/replaced/hypr/custom" && mv "$f" "$R/replaced/hypr/custom/"; fi
  fi
  # Un preset del menú de Animaciones copiado con una versión vieja: se cambia por el de Remanso que más se le parece
  # (ya no prende las animaciones en Ahorro, y tres giraban el borde más rápido de lo que Hyprland 0.57 acepta).
  declare -A presets_viejos=(
  [a48215aea40f9d5302741026bb516040f392995c20aa96e0ded090087aa2b410]="Brisa"
  [3187148d81bd2eab772b280dcc4cf1ba888ad9b49ba6b213db55a680e8bdbefe]="Brisa"
  [80e2410328ab555a2fde6720620ecc2da1cdb8a522df89c45d68eaa55e594c64]="Marea"
  [5b2159bb9386981b7ffe718529fabb02ec46f0274e0eb353850b58ba9354b261]="Marea"
  [2e7fc2a4ef61446e8ae92b5e87fc81ed0e4e112ed4b16aaa8db83715baee154d]="Gota"
  [164f4297a8da43f5a78c14fb7e5aaefe6cea42a037bd5df6508b1ce086b97a87]="Chispa"
  [e726665130daa7ca2a28240eac857f52fc2815712a67ead6fcca3684760b12a8]="Chispa"
  [0a9d9c8ce1a93590122d70b3027ab7244a773a9a2c499a5018333264deb24c93]="Brisa"
  [7979c4369d163b9a9d025c8b1871f26e39ef295459ed10f90c468d90ce1c8df2]="Brisa"
  [ed4283b34ed38bb5dd0f793ec9f846d1d76e9d1dcdc2335f6773e287464fcc46]="Gota"
  [59c013eaa2fa911913f1e7dcaacb25397cd5ebb01b29042fafb1aa14c582b703]="Chispa"
  [49819d58aa431e34b53131d01925f3670468f4b26f68566d4bfd5561e37fe979]="Marea"
  [85d1519c6b193f37990a613b786ab291e29d729a5b906f747107067de1e86a84]="Gota"
  [fe4e032f4f25c3df73356daadbb5fba524f5404257493e116a0738e065d999a0]="Brisa"
  [f0f2ab6951f01517679bc6d7afa37d3765cf384731275fe862b41fdb3bbec942]="Gota"
  [87551e3ed96d753f06522ebae393b5b3bf94c10f65af72d5512f3c9ec29f466f]="Brisa"
  [8f62ec996d39fd4757091e11b48823ff028d7bca180f4556ca887558e2797fe2]="Marea"
  )
  if [[ -f "$f" ]]; then
    h="$(sha256sum < "$f")"; h="${h%% *}"; nombre="${presets_viejos[$h]:-}"
    if [[ -n "$nombre" && -f "$CFG/hypr/animations/$nombre.lua" ]]; then
      if (( SIM )); then plan "$(t 'Actualizar' 'Update')" "hypr/custom/animations.lua ($nombre)"
      else mkdir -p "$R/replaced/hypr/custom" && mv "$f" "$R/replaced/hypr/custom/" && cp "$CFG/hypr/animations/$nombre.lua" "$f"; fi
    fi
  fi
  # El fonts.conf que copiaba una versión anterior (ahora va en conf.d/50-remanso.conf): se aparta si nadie lo editó
  f="$CFG/fontconfig/fonts.conf"
  if [[ -f "$f" && "$(sha256sum < "$f")" == 808e8f69c53f284d87b3ef67bea92f1bce4b5193ecc9f09a860661ed2c35e2e5* ]]; then
    if (( SIM )); then plan "$(t 'Apartar' 'Move aside')" fontconfig/fonts.conf
    else mkdir -p "$R/replaced/fontconfig" && mv "$f" "$R/replaced/fontconfig/"; fi
  fi
  for d in hypr/custom waybar/wallust rofi/wallust alejodots; do copia_directorio "$d" 1; done
}

if (( SIM )); then
  mkdir "$T/destino-vacio"
  paso "$(t 'Plan de archivos de configuración' 'Configuration file plan')"
  traslada
  respeta_ediciones
  copia_dotfiles
  paso "$(t "Simulación terminada: no se cambió nada" "Dry run finished: nothing was changed")"; exit 0
fi
paso "$(t "Configuración (respaldo en $R)" "Configuration (backup in $R)")"
mkdir -p "$R/bin" "$R/systemd-user" "$HOME/.local/bin"
for d in "${carpetas[@]}" alejodots; do
  if [[ -e "$CFG/$d" || -L "$CFG/$d" ]]; then cp -a "$CFG/$d" "$R/"; fi
done
for f in "$T"/systemd/user/*.service; do n="$(basename "$f")"; if [[ -e "$CFG/systemd/user/$n" ]]; then cp -a "$CFG/systemd/user/$n" "$R/systemd-user/"; fi; done
for b in "$T"/bin/*; do n="$(basename "$b")"; if [[ -e "$HOME/.local/bin/$n" ]]; then cp -a "$HOME/.local/bin/$n" "$R/bin/"; fi; done
# Registro para uninstall.sh: cuál respaldo es el de antes de Remanso y qué se instaló
mkdir -p "$EST"; PRIMERA=1; if [[ -s "$EST/original" || -d "$CFG/alejodots" ]]; then PRIMERA=0; fi
if [[ ! -s "$EST/original" ]]; then
  o="$R"
  if [[ -d "$CFG/alejodots" ]]; then for b in "$CFG"/_alejodots_backup_*/; do o="${b%/}"; break; done; fi   # ya estaba instalado: el respaldo más viejo
  if [[ -z "${SIN_SERVICIOS:-}" ]]; then
    for k in color-scheme gtk-theme icon-theme; do printf '%s %s\n' "$k" "$(gsettings get org.gnome.desktop.interface $k 2>/dev/null || true)"; done > "$EST/gsettings"
  fi
  echo "$o" > "$EST/original"
fi
for f in "$T"/bin/*; do basename "$f"; done | sort -u - <(cat "$EST/bin" 2>/dev/null) > "$T/l"; cp "$T/l" "$EST/bin"
for f in "$T"/systemd/user/*.service; do basename "$f"; done | sort -u - <(cat "$EST/units" 2>/dev/null) > "$T/l"; cp "$T/l" "$EST/units"
for d in "${carpetas[@]}" alejodots; do if [[ -L "$CFG/$d" ]]; then rm "$CFG/$d"; fi; done    # solo el enlace; ya está en el respaldo
traslada
respeta_ediciones
copia_dotfiles
mkdir -p "$CFG/systemd/user"
for f in "$T"/systemd/user/*.service; do n="$(basename "$f")"
  install -m644 "$f" "$CFG/systemd/user/$n"; done
for b in "$T"/bin/*; do n="$(basename "$b")"
  install -m755 "$b" "$HOME/.local/bin/$n"; done
# Las paletas de otros proyectos pasan a la de Remanso que más se les parece
if [[ -f "$CFG/alejodots/palette" ]]; then
  case "$(tr -d '[:space:]' < "$CFG/alejodots/palette")" in
    catppuccin) echo ciruela ;; nord) echo glaciar ;; tokyo) echo tinta ;; gruvbox) echo arena ;; everforest) echo musgo ;; rose-pine) echo coral ;;
  esac > "$T/paleta"
  if [[ -s "$T/paleta" ]]; then cp "$T/paleta" "$CFG/alejodots/palette"; fi
fi
ln -sfn "$CFG/waybar/configs/Remanso.jsonc" "$CFG/waybar/config"
ln -sfn "$CFG/waybar/style/Remanso.css" "$CFG/waybar/style.css"
find "$CFG/hypr/scripts" "$CFG/hypr/UserScripts" -type f \( -name '*.sh' -o -name '*.py' \) -exec chmod +x {} +
[[ -e "$CFG/alejodots/weather.json" ]] || echo '{"city": ""}' > "$CFG/alejodots/weather.json"
if [[ "$IDI" == es* ]]; then echo es; else echo en; fi > "$CFG/alejodots/language"
# Nivel de efectos según el equipo (solo la primera vez: luego manda el que la persona elija)
"$HOME/.local/bin/remanso" efectos auto || echo equilibrado > "$CFG/alejodots/effects"

# ---------- 4. Fondo inicial ----------
IMG="$(xdg-user-dir PICTURES 2>/dev/null || true)"; if [[ -z "$IMG" || "$IMG" == "$HOME" ]]; then IMG="$HOME/Pictures"; fi
W="$IMG/wallpapers"; mkdir -p "$W" "$CFG/hypr/wallpaper_effects"
if [[ -z "$(find -L "$W" -type f -print -quit)" ]]; then
  paso "$(t "No hay fondos en $W: copio los de Remanso" "No wallpapers in $W: copying the ones from Remanso")"
  cp "$AQUI"/assets/wallpapers/*.jpg "$W/" || ojo "$(t "Pon una imagen en $W" "Put an image in $W")"
fi
if [[ ! -e "$CFG/rofi/.current_wallpaper" ]]; then
  f="$(find -L "$W" -type f -not -path '*/verticales/*' \( -iname '*.jpg' -o -iname '*.png' -o -iname '*.webp' \) | sort | head -1)"
  if [[ -n "$f" ]]; then
    ln -sfn "$f" "$CFG/rofi/.current_wallpaper"; cp -f "$f" "$CFG/hypr/wallpaper_effects/.wallpaper_current"
    "$CFG/hypr/UserScripts/wallpaper-theme.py" "$f" --no-apply >/dev/null || ojo "$(t "No se pudieron sacar los colores del fondo" "Could not get colors from the wallpaper")"
  fi
fi
# ---------- Letras de Remanso (Instrument Serif e Inter, OFL): no vienen en Arch ni en Fedora ----------
LETRAS="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/remanso"
mkdir -p "$LETRAS" && cp -f "$AQUI"/assets/fonts/*.ttf "$LETRAS/" || ojo "$(t "No se pudieron copiar las letras de Remanso" "Could not copy the Remanso fonts")"
if command -v fc-cache >/dev/null; then fc-cache -f "$LETRAS" >/dev/null 2>&1 || true; fi
# La terminal toma los colores ya guardados y la transparencia del nivel de efectos. Se rehace en cada
# actualización: así una instalación anterior también recibe lo nuevo (transparencia, pestañas)
if [[ -e "$CFG/alejodots/colors.json" ]]; then
  "$CFG/hypr/UserScripts/wallpaper-theme.py" --terminal 2>/dev/null || ojo "$(t "No se pudieron crear los colores de la terminal" "Could not create the terminal colors")"
fi

# ---------- 5. Servicios ----------
if [[ -z "${SIN_SERVICIOS:-}" ]]; then
  paso "$(t "Servicios y tema" "Services and theme")"
  esquema=prefer-dark; [[ "$(cat "$CFG/alejodots/mode" 2>/dev/null)" == claro ]] && esquema=prefer-light   # el modo claro sigue al actualizar
  gsettings set org.gnome.desktop.interface color-scheme "$esquema" 2>/dev/null || true
  if (( PRIMERA )) && hay Flat-Remix-GTK-Blue-Dark; then gsettings set org.gnome.desktop.interface gtk-theme Flat-Remix-GTK-Blue-Dark 2>/dev/null || true; fi
  # Al actualizar no se tocan los iconos ni el tema de ventanas que la persona haya elegido
  if (( PRIMERA )) && hay Flat-Remix-Blue-Dark; then gsettings set org.gnome.desktop.interface icon-theme Flat-Remix-Blue-Dark 2>/dev/null || true; fi
  "$CFG/hypr/UserScripts/wallpaper-theme.py" --folders >/dev/null 2>&1 || ojo "$(t "No se pudieron pintar las carpetas" "Could not color the folders")"
  "$CFG/hypr/UserScripts/wallpaper-theme.py" --windows >/dev/null 2>&1 || ojo "$(t "No se pudieron pintar las ventanas" "Could not color the windows")"
  systemctl --user daemon-reload 2>/dev/null || true
  systemctl --user enable heat-monitor.service hypr-auto-power.service >/dev/null 2>&1 || ojo "$(t "Activa luego: systemctl --user enable --now heat-monitor hypr-auto-power" "Enable later: systemctl --user enable --now heat-monitor hypr-auto-power")"
  energia=power-profiles-daemon   # Fedora trae tuned-ppd en su lugar: se respeta
  if [[ $GESTOR == dnf ]] && rpm -q tuned-ppd >/dev/null 2>&1; then energia=tuned-ppd; fi
  for s in bluetooth $energia; do
    systemctl is-enabled -q $s 2>/dev/null || sudo systemctl enable --now $s || ojo "$(t "No se activó $s" "Could not enable $s")"
  done
  red=0; for s in NetworkManager systemd-networkd iwd dhcpcd; do if systemctl is-active -q $s 2>/dev/null; then red=1; fi; done
  if (( ! red )); then sudo systemctl enable NetworkManager || ojo "$(t "No se activó NetworkManager" "Could not enable NetworkManager")"; fi
  if ! systemctl is-enabled -q display-manager 2>/dev/null && pregunta "$(t "No hay pantalla de inicio de sesión. ¿Instalo SDDM?" "There is no login screen. Install SDDM?")"; then
    if [[ $GESTOR == dnf ]]; then sddm_ins=(sudo dnf install sddm); else sddm_ins=(sudo pacman -S --needed sddm); fi
    if ! { "${sddm_ins[@]}" && sudo systemctl enable sddm; }; then ojo "$(t "SDDM no quedó activo" "SDDM was not enabled")"; fi
  fi
fi

# ---------- 6. Revisión ----------
paso "$(t "Revisión" "Checks")"
if [[ $GESTOR == dnf ]] && command -v sway >/dev/null; then
  ojo "$(t "Sway usa la misma carpeta de la barra (~/.config/waybar): ahora tiene la de Remanso. La tuya quedó en $R" "Sway uses the same bar folder (~/.config/waybar): it now has Remanso's. Yours is in $R")"
fi
mal=0; conf_mal=0
if command -v Hyprland >/dev/null; then
  if Hyprland --verify-config --config "$CFG/hypr/hyprland.lua" >"$T/v.log" 2>&1; then echo "$(t "  Hyprland: configuración correcta" "  Hyprland: configuration is valid")"
  else tail -15 "$T/v.log"; ojo "$(t "Hyprland encontró errores en la configuración" "Hyprland found errors in the configuration")"; mal=1; conf_mal=1; fi
fi
# Al actualizar (update.sh), una configuración que Hyprland rechaza no se queda puesta:
# lo nuevo se aparta en _alejodots_roto_FECHA y vuelve lo que había, desde el respaldo de arriba.
if (( conf_mal )) && [[ -n "${REMANSO_VOLVER_SI_FALLA:-}" ]]; then
  ROTO="$CFG/_alejodots_roto_$(date +%Y%m%d-%H%M%S)"; mkdir -p "$ROTO/bin" "$ROTO/systemd-user"
  for d in "${carpetas[@]}" alejodots; do
    if [[ -e "$CFG/$d" || -L "$CFG/$d" ]]; then mv "$CFG/$d" "$ROTO/"; fi
    if [[ -e "$R/$d" || -L "$R/$d" ]]; then cp -a "$R/$d" "$CFG/"; fi
  done
  for f in "$T"/systemd/user/*.service; do n="$(basename "$f")"
    if [[ -e "$CFG/systemd/user/$n" ]]; then mv "$CFG/systemd/user/$n" "$ROTO/systemd-user/"; fi
    if [[ -e "$R/systemd-user/$n" ]]; then cp -a "$R/systemd-user/$n" "$CFG/systemd/user/"; fi
  done
  for b in "$T"/bin/*; do n="$(basename "$b")"
    if [[ -e "$HOME/.local/bin/$n" ]]; then mv "$HOME/.local/bin/$n" "$ROTO/bin/"; fi
    if [[ -e "$R/bin/$n" ]]; then cp -a "$R/bin/$n" "$HOME/.local/bin/"; fi
  done
  if [[ -z "${SIN_SERVICIOS:-}" ]]; then systemctl --user daemon-reload 2>/dev/null || true; fi
  if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then hyprctl reload >/dev/null 2>&1 || true; fi
  printf '\n'
  echo "$(t "La versión nueva tenía errores: volví a la que tenías. No se perdió nada." "The new version had errors: I went back to the one you had. Nothing was lost.")"
  echo "$(t "  Lo que trajo la versión nueva quedó aparte en: $ROTO" "  What the new version brought is kept aside in: $ROTO")"
  exit 3
fi
# La versión vertical de cada fondo de Remanso que tengas, para una pantalla girada. Va después de la revisión:
# si se vuelve a la versión anterior, no quedan ahí. Nunca pisa ni tapa una tuya, y un fondo propio que solo
# comparte el nombre no la recibe.
sin_v=0
for v in "$AQUI"/assets/wallpapers/verticales/*.jpg; do
  n="${v##*/}"; d="$W/verticales"
  if [[ ! -f "$v" || ! -f "$W/$n" || "$(sha256sum < "$W/$n")" != "$(sha256sum < "$AQUI/assets/wallpapers/$n")" ]]; then continue; fi
  ya=0; for e in jpg jpeg png webp JPG JPEG PNG WEBP; do if [[ -e "$d/${n%.*}.$e" || -L "$d/${n%.*}.$e" ]]; then ya=1; fi; done
  if (( ya )); then continue; fi
  if ! { mkdir -p "$d" && cp "$v" "$d/.$n.tmp" && mv "$d/.$n.tmp" "$d/$n"; } 2>/dev/null; then rm -f "$d/.$n.tmp" 2>/dev/null || true; sin_v=1; fi
done
if (( sin_v )); then ojo "$(t "No se pudieron copiar las versiones verticales de los fondos a $W/verticales" "Could not copy the vertical versions of the wallpapers to $W/verticales")"; fi
for c in Hyprland waybar rofi swaync awww qs kitty jq playerctl wlogout hyprlock; do command -v $c >/dev/null || { ojo "$(t "Falta el programa: $c" "Missing program: $c")"; mal=1; }; done
printf '\n'
if (( ${#AVISOS[@]} )); then echo "$(t "Pendientes:" "To do:")"; printf '  - %s\n' "${AVISOS[@]}"; fi
if (( mal )); then echo "$(t "Instalación incompleta. Respaldo: $R" "Installation incomplete. Backup: $R")"; exit 1; fi
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then echo "$(t "Para usar el comando remanso, agrega ~/.local/bin a tu PATH." "To use the remanso command, add ~/.local/bin to your PATH.")"; fi
git -C "$AQUI" rev-parse HEAD > "$EST/commit" 2>/dev/null || rm -f "$EST/commit"
if [[ "$IDI" == es* ]]; then cat <<FIN
Listo. Cierra sesión y entra eligiendo Hyprland.
  SUPER+W fondos · SUPER+X panel · SUPER+F3 trabajo pesado · SUPER+H ayuda
  Pantallas: nwg-displays     Clima: $CFG/alejodots/weather.json
  Respaldo de lo anterior: $R
FIN
else cat <<FIN
Done. Log out and choose Hyprland.
  SUPER+W wallpapers · SUPER+X panel · SUPER+F3 heavy work · SUPER+H help
  Screens: nwg-displays     Weather: $CFG/alejodots/weather.json
  Backup of what you had: $R
FIN
fi

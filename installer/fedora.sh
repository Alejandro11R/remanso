# shellcheck shell=bash disable=SC2154  # lista, AQUI, PAQ, SIM… vienen de install.sh
# Fedora path of install.sh (sourced by it). Translates the Arch names of lista[] with
# installer/packages-fedora.txt, enables the COPR repos only for what is missing, and installs.
# Uses from install.sh: AQUI PAQ SIM lista[] t paso ojo pregunta.

# Which COPR repo brings each Fedora package that the official repos lack
declare -A COPR_DE=(
  [hyprland]=sdegler/hyprland [hypridle]=sdegler/hyprland [hyprlock]=sdegler/hyprland
  [hyprsunset]=sdegler/hyprland [xdg-desktop-portal-hyprland]=sdegler/hyprland
  [nwg-look]=sdegler/hyprland
  [awww]=alebastr/sway-extras [nwg-displays]=yselkowitz/nwg-shell
)
COPR_TODOS="sdegler/hyprland alebastr/sway-extras yselkowitz/nwg-shell"

# lista[] (Arch names) → fed[] (Fedora names), desc[] (downloaded apart), rpmf[] (RPM Fusion)
fedora_traduce() {
  fed=(); desc=(); rpmf=()
  local p linea n
  for p in "${lista[@]}"; do
    linea="$(grep -v '^#' "$AQUI/installer/packages-fedora.txt" | awk -v p="$p" '$1 == p { $1 = ""; print; exit }')"
    for n in $linea; do
      case "$n" in
        -) ;;
        @descarga) desc+=("$p") ;;
        @rpmfusion) rpmf+=("$p") ;;
        *) fed+=("$n") ;;
      esac
    done
  done
}

# falta[]: the names of fed[] that rpm does not have. "a|b": either one counts (Fedora's tuned-ppd,
# RPM Fusion's ffmpeg); if neither is there, a is installed.
fedora_faltan() {
  falta=(); local p a hay alts
  for p in "${fed[@]}"; do
    IFS='|' read -ra alts <<< "$p"; hay=0
    for a in "${alts[@]}"; do if rpm -q "$a" >/dev/null 2>&1; then hay=1; fi; done
    (( hay )) || falta+=("${alts[0]}")
  done
}

# Downloads apart (fonts, cursor, themes): installer/descargas-fedora.txt. Each file is checked
# against its sha256 and only then extracted and copied; a failure skips that item with a warning.
fedora_descargas() {
  (( ${#desc[@]} )) || return 0
  local tabla="${DESCARGAS_FEDORA:-$AQUI/installer/descargas-fedora.txt}" n url sum dest keep k d dst tmp fuente=0 i=0
  local -a baja=() modo=(-fsSL)
  [[ -t 2 ]] && modo=(-fL --progress-bar)   # en una terminal se ve cuánto falta; en un registro, nada
  paso "$(t "Descargas (fuentes, cursor y tema)" "Downloads (fonts, cursor and theme)")"
  for n in "${desc[@]}"; do   # las fuentes están siempre en la lista: solo las que no están ya
    read -r _ _ dest keep < <(grep -v '^#' "$tabla" | awk -v n="$n" '$1 == n { $1 = ""; print; exit }') || true
    if [[ $dest == fonts ]]; then
      for k in $keep; do if compgen -G "$HOME/.local/share/fonts/$k" >/dev/null || fc-list : file 2>/dev/null | grep -q "/${k%%\**}"; then continue 2; fi; done
    fi
    baja+=("$n")
  done
  (( ${#baja[@]} )) || return 0
  printf '  %s\n' "$(t "Puede tardar unos minutos, según tu internet." "It can take a few minutes, depending on your internet.")"
  for n in "${baja[@]}"; do
    read -r url sum dest keep < <(grep -v '^#' "$tabla" | awk -v n="$n" '$1 == n { $1 = ""; print; exit }') || true
    case "$dest" in
      fonts) dst="$HOME/.local/share/fonts" ;; icons) dst="$HOME/.icons" ;; themes) dst="$HOME/.themes" ;;
      *) ojo "$(t "No sé de dónde bajar $n" "I do not know where to download $n from")"; continue ;;
    esac
    printf '  \342\206\223 (%d/%d) %s\n' "$((++i))" "${#baja[@]}" "$n"
    tmp="$(mktemp -d)"
    if ! curl "${modo[@]}" --retry 2 --max-time 600 -o "$tmp/a" "$url"; then
      ojo "$(t "No se pudo bajar $n (¿hay internet?). Corre el instalador otra vez más tarde." "Could not download $n (is there internet?). Run the installer again later.")"; rm -rf "$tmp"; continue
    fi
    if [[ "$(sha256sum "$tmp/a" | cut -c1-64)" != "$sum" ]]; then
      ojo "$(t "$n no es el archivo esperado: no lo instalé" "$n is not the expected file: not installed")"; rm -rf "$tmp"; continue
    fi
    mkdir "$tmp/x"
    if ! tar -xf "$tmp/a" -C "$tmp/x"; then ojo "$(t "No se pudo abrir $n" "Could not open $n")"; rm -rf "$tmp"; continue; fi
    mkdir -p "$dst"
    for k in $keep; do
      if [[ $dest == fonts ]]; then
        find "$tmp/x" -type f -name "$k" -exec cp -f {} "$dst/" \; ; fuente=1
      else
        d="$(find "$tmp/x" -maxdepth 3 -type d -name "$k" | head -1)"
        if [[ -n "$d" ]]; then rm -rf "${dst:?}/$k"; cp -a "$d" "$dst/$k"; else ojo "$(t "$k no venía en $n" "$k was not in $n")"; fi
      fi
    done
    rm -rf "$tmp"
  done
  if (( fuente )); then fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true; fi
}

programas_fedora() {
  fedora_traduce; fedora_faltan
  local p r repos=() rf=()
  for p in "${rpmf[@]}"; do rpm -q "$p" >/dev/null 2>&1 || rf+=("$p"); done
  paso "$(t "Programas que faltan: $(( ${#falta[@]} + ${#desc[@]} + ${#rf[@]} ))" "Missing programs: $(( ${#falta[@]} + ${#desc[@]} + ${#rf[@]} ))")"
  (( ${#falta[@]} + ${#desc[@]} + ${#rf[@]} == 0 )) || echo "  ${falta[*]} ${desc[*]} ${rf[*]}"
  (( ! SIM )) || return 0
  for p in "${falta[@]}"; do
    r="${COPR_DE[$p]:-}"; [[ -z "$r" || " ${repos[*]} " == *" $r "* ]] || repos+=("$r")
  done
  if (( ${#repos[@]} )); then
    echo "$(t "Fedora no trae Hyprland 0.57 ni algunos programas de Remanso. Vienen de estos repositorios de la comunidad (COPR):" "Fedora does not ship Hyprland 0.57 nor some Remanso programs. They come from these community repositories (COPR):")"
    for r in $COPR_TODOS; do echo "    $r"; done
    if ! pregunta "$(t "¿Los activo?" "Enable them?")"; then
      echo "$(t "Sin esos repositorios no hay Hyprland 0.57 en Fedora. No instalé ni cambié nada." "Without those repositories there is no Hyprland 0.57 on Fedora. Nothing was installed or changed.")"
      exit 1
    fi
    # Un Fedora mínimo puede no traer el complemento de dnf que maneja COPR
    dnf copr --help >/dev/null 2>&1 || sudo dnf install dnf5-plugins
    for r in "${repos[@]}"; do sudo dnf copr enable -y "$r"; done
  fi
  (( ${#falta[@]} == 0 )) || sudo dnf install "${falta[@]}"
  if (( ${#rf[@]} )); then
    if pregunta "$(t "El controlador de video de Intel está en RPM Fusion. ¿Activo RPM Fusion y lo instalo? (sin él todo funciona, solo sin aceleración de video)" "The Intel video driver is in RPM Fusion. Enable RPM Fusion and install it? (everything works without it, just without video acceleration)")"; then
      local v; v="$(rpm -E %fedora 2>/dev/null || true)"
      sudo dnf install "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$v.noarch.rpm" \
        "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$v.noarch.rpm" \
        && sudo dnf install "${rf[@]}" || ojo "$(t "No se instaló el controlador de video de Intel" "The Intel video driver was not installed")"
    fi
  fi
  fedora_descargas
}

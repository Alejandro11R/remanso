#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# ==================================================
#  Energía según el cargador y la batería
#  - Al desconectar el cargador: modo Eco. Al conectarlo: equilibrado.
#  - Sin cargador y con 20 % o menos: pasa al ambiente Ligero; vuelve todo al conectar el cargador.
#  - Un ambiente elegido a mano manda: no se toca. «remanso bateria apagar» quita el paso a Ligero.
#  AutoPowerProfile.sh --daemon | --toggle | --check (una revisión) | (sin nada: aplica el perfil)
# ==================================================

SYS="${SYSFS:-/sys}/class/power_supply"
RUN="${XDG_RUNTIME_DIR:-/run/user/$UID}"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
ESTADO="$RUN/alejodots-battery"            # "<cargador> <auto>": lo último visto y si el Ligero lo puso la batería
APAGADO="$CFG/alejodots/battery-care"      # "off": no pasa a Ligero con batería baja
NIVEL="$CFG/alejodots/effects"             # ahorro, equilibrado o completo (remanso efectos)
BAJA=20
ALEJO="$HOME/.local/bin/remanso"

fuente() {   # la primera fuente de ese tipo (Mains o Battery); las baterías de ratón o teclado no cuentan
  local d
  for d in "$SYS"/*; do
    [[ "$(cat "$d/type" 2>/dev/null)" == "$1" && "$(cat "$d/scope" 2>/dev/null)" != Device ]] && { echo "$d"; return 0; }
  done
  return 1
}
cargador() { local d; d=$(fuente Mains) && cat "$d/online" 2>/dev/null || echo 1; }   # sin cargador conocido: como conectado
bateria() { local d; d=$(fuente Battery) && cat "$d/capacity" 2>/dev/null; }
nivel() { local n; n=$(cat "$NIVEL" 2>/dev/null); echo "${n:-equilibrado}"; }
ambiente() { sed -n 's/.*"ambiente": *"\([a-z]*\)".*/\1/p' "$RUN/alejodots-ambiente.json" 2>/dev/null | head -n1; }
# El desenfoque no vuelve si lo quitó el cuidado del calor o el modo de trabajo pesado, ni en el nivel Ahorro
blur_libre() { [[ "$(nivel)" != ahorro && ! -e "$RUN/heavy-work-mode" ]] && ! grep -q '"blur"' "$RUN/alejodots-heat.json" 2>/dev/null; }

PERFIL="$(dirname "$(readlink -f "$0")")/../UserScripts/perfil-energia.sh"   # powerprofilesctl o tuned-ppd

set_profile() (
  local profile="$1" previous blur fps title icon result
  exec 9>"$RUN/hypr-power-profile.lock" || return 1
  flock -w 3 9 || return 1

  previous=$("$PERFIL" get) || return 1
  if [[ "$profile" == toggle ]]; then
    if [[ "$previous" == power-saver ]]; then
      profile=balanced
    else
      profile=power-saver
    fi
  fi
  case "$profile" in
    balanced)
      blur=false; blur_libre && blur=true
      case "$(nivel)" in ahorro) fps=10 ;; completo) fps=30 ;; *) fps=15 ;; esac
      title="$(t "Perfil equilibrado" "Balanced profile")"
      icon=battery-charging
      ;;
    power-saver)
      blur=false
      fps=10
      title="$(t "Modo Eco" "Eco mode")"
      icon=battery-low
      ;;
  esac

  if ! "$PERFIL" set "$profile"; then
    notify-send -u normal -a "Power Manager" "$(t "No se pudo cambiar el perfil de energía" "Could not change the power profile")"
    return 1
  fi

  if ! result=$(hyprctl eval "hl.config({ decoration = { blur = { enabled = $blur } }, misc = { render_unfocused_fps = $fps } })") || [[ "$result" != ok ]]; then
    "$PERFIL" set "$previous" || true
    notify-send -u normal -a "Power Manager" "$(t "No se pudo aplicar el perfil en Hyprland" "Could not apply the profile in Hyprland")"
    return 1
  fi

  notify-send -u low -a "Power Manager" -i "$icon" "$title" || true
)

apply_profile() {
  if [[ "$(cargador)" == 1 ]]; then
    set_profile balanced
  else
    set_profile power-saver
  fi
}

# Una revisión por cada aviso del kernel. La batería avisa cada vez que cambia el porcentaje:
# solo se actúa cuando cambia el cargador o cuando la batería llega a la marca.
revisar() {
  local ahora antes auto amb n
  ahora=$(cargador)
  antes=""; auto=0
  [[ -r "$ESTADO" ]] && read -r antes auto < "$ESTADO"
  [[ "$auto" == 1 ]] || auto=0
  amb=$(ambiente)
  if [[ "$ahora" != "$antes" ]]; then
    if [[ "$ahora" == 1 && "$auto" == 1 ]]; then
      auto=0
      if [[ "$amb" == ligero && -x "$ALEJO" ]] && "$ALEJO" ambiente normal >/dev/null 2>&1; then amb=normal; fi
    fi
    if [[ -z "$amb" || "$amb" == normal ]]; then
      if [[ "$ahora" == 1 ]]; then set_profile balanced; else set_profile power-saver; fi
    fi
  fi
  if [[ "$ahora" == 0 && "$auto" == 0 && "$amb" != ligero && "$(cat "$APAGADO" 2>/dev/null)" != off && -x "$ALEJO" ]]; then
    n=$(bateria)
    if [[ "$n" =~ ^[0-9]+$ ]] && (( n <= BAJA )) && "$ALEJO" ambiente ligero >/dev/null 2>&1; then
      auto=1
      notify-send -u normal -a "Remanso" -i battery-low "$(t "Batería baja ($n %)" "Low battery ($n %)")" \
        "$(t "Pasé a Ligero para que dure más. Al conectar el cargador vuelve todo." "I switched to Light so it lasts longer. Everything comes back when you plug in the charger.")" || true
    fi
  fi
  echo "$ahora $auto" > "$ESTADO"
}

case "${1:-}" in
  --toggle) set_profile toggle; exit $? ;;
  --check) revisar; exit 0 ;;
  --daemon) ;;
  *) apply_profile; exit $? ;;
esac

# Escucha los avisos del kernel sobre el cargador y la batería (no gasta CPU mientras espera)
revisar
udevadm monitor --subsystem-match=power_supply --udev | while read -r line; do
  [[ "$line" == *change* ]] || continue
  sleep 0.5
  revisar
done

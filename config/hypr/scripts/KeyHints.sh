#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# ==================================================
#  alejo dots (2026) - Custom Key Hints Cheat Sheet
#  Project: https://github.com/Alejandro11R/alejodots
# ==================================================

BACKEND=wayland

# Check if rofi or yad is running and kill them if they are
if pidof rofi >/dev/null; then
  pkill rofi
fi

if pidof yad >/dev/null; then
  pkill yad
fi

if [[ "$ALEJO_LANG" == es* ]]; then filas=(
  "ESC" "Cerrar esta ventana" " Salir"
  "SUPER = " "Tecla Windows / Modificador principal" "(SUPER KEY)"
  "SUPER + O" "OpenCode AI Scratchpad" "Terminal flotante con IA integrada"
  "SUPER + ALT + A" "Auditor UI con OpenCode" "Captura región y audita interfaz"
  "SUPER + Z" "Modo Zen / Enfoque Puro" "Oculta Waybar, luz cálida y maximiza"
  "SUPER + A" "Quickshell Overview" "Vista aérea interactiva de ventanas y escritorios"
  "SUPER + V" "Alternar División (Split)" "Cambia división Horizontal ↔ Vertical (Dwindle)"
  "SUPER + ALT + T" "Screen Text Grabber (OCR)" "Copia texto de videos/imágenes al portapapeles"
  "SUPER + Enter" "Terminal Principal" "Kitty con los colores del fondo"
  "SUPER + SHIFT + Enter" "Dropdown Terminal" "Terminal desplegable rápida"
  "SUPER + Space" "Cyber-Spotlight" "Buscador y lanzador estilo macOS"
  "SUPER + Y" "Quick Look (Vista Previa)" "Vista previa flotante sin abrir apps"
  "SUPER + D" "Lanzador de Aplicaciones" "Rofi Wayland"
  "SUPER + E" "Explorador de Archivos" "Thunar"
  "SUPER + B" "Navegador Web" "Brave / Navegador predeterminado"
  "SUPER + Q" "Cerrar ventana activa" "Cierre limpio"
  "SUPER + SHIFT + Q" "Forzar cierre de proceso" "Kill proceso activo"
  "SUPER + SHIFT + SPACE" "Alternar ventana flotante" "Toggle float"
  "SUPER + ALT + SPACE" "Flotar todas las ventanas" "Float all"
  "SUPER + F" "Maximizar ventana" "Smart maximize"
  "SUPER + SHIFT + F" "Pantalla completa real" "Fullscreen real"
  "SUPER + G" "Agrupar ventanas (Pestañas)" "Tabbed group"
  "SUPER + CTRL + Tab" "Cambiar de pestaña en el grupo" ""
  "SUPER + Tab" "Espacio siguiente" ""
  "SUPER + SHIFT + Tab" "Espacio anterior" ""
  "SUPER + W" "Cambiar fondo de pantalla" "Los colores cambian con él"
  "SUPER + X" "Panel" "Reloj, clima, música y estado del PC"
  "SUPER + SHIFT + W" "Efectos de wallpaper" "Efectos visuales"
  "SUPER + SHIFT + N" "Panel de Notificaciones" "SwayNC Notification Center"
  "ALT + SHIFT + S" "Captura de pantalla (Región)" "Hyprshot / Swappy"
  "SUPER + Print" "Captura de pantalla completa" "Grim"
  "SUPER + ALT + V" "Portapapeles con Imágenes" "Cliphist visual con miniaturas en Rofi"
  "SUPER + ALT + M" "Selector de Salida de Audio" "Alternar Laptop / HDMI / Auriculares"
  "SUPER + ALT + P" "Media Play / Pausa HUD" "Reproductor flotante con carátula real"
  "SUPER + ALT + Flechas" "Intercambiar ventanas" ""
  "Teclas multimedia" "Pista siguiente / anterior" ""
  "SUPER + N" "Luz Nocturna / Calidez" "Hyprsunset (Filtro de luz azul)"
  "SUPER + SHIFT + H" "Silenciar audio de ventana activa" "Mute individual por app/ventana"
  "SUPER + ." "Selector de Emojis" "Menú universal de emojis y símbolos"
  "SUPER + SHIFT + P" "Pomodoro y reloj" "Pomodoro, temporizador y cronómetro en una pestaña lateral"
  "SUPER + SHIFT + Z" "Perfil de estudio" "Espacio 3, modo Zen y Pomodoro"
  "SUPER + SHIFT + R" "Grabador de Pantalla (MP4)" "wf-recorder con selección de región"
  "SUPER + SHIFT + C" "Limpieza del Sistema" "Purga de caché pacman, logs y memoria"
  "SUPER + F1" "Modo Rendimiento / Game Mode" "Apaga animaciones/blur para máxima CPU"
  "SUPER + F2" "Alternar Perfil de Energía" "Modo Ahorro 🌱 ↔ Equilibrado ⚡"
  "SUPER + F3" "Modo de trabajo pesado" "Apaga efectos y limita agentes"
  "SUPER + ALT + N" "QuickNotes (Bloc Rápido)" "Guardar o copiar notas rápidas en Rofi"
  "CTRL + ALT + P" "Menú de Apagado / Salida" "Wlogout (o botón ⏻ en Waybar)"
  "CTRL + ALT + L" "Bloquear pantalla" "Hyprlock"
  "SUPER + H" "Abrir esta Guía de Atajos" "Cheat Sheet alejo dots"
  "" "" ""
  "Repositorio:" "https://github.com/Alejandro11R/alejodots" "Configuración y Documentación"
)
else filas=(
  "ESC" "Close this window" "Exit"
  "SUPER = " "Windows key / main modifier" "(SUPER KEY)"
  "SUPER + O" "OpenCode AI scratchpad" "Floating terminal with AI"
  "SUPER + ALT + A" "OpenCode UI audit" "Captures an area and reviews it"
  "SUPER + Z" "Zen mode" "Hides the bar, warm light, maximizes"
  "SUPER + A" "Overview" "Windows and workspaces"
  "SUPER + V" "Toggle split" "Horizontal / vertical"
  "SUPER + ALT + T" "Copy text from the screen (OCR)" "To the clipboard"
  "SUPER + Enter" "Terminal" "Kitty"
  "SUPER + SHIFT + Enter" "Dropdown terminal" "Quick terminal"
  "SUPER + Space" "Launcher" "Search apps"
  "SUPER + Y" "Quick Look" "Preview without opening apps"
  "SUPER + D" "App launcher" "Rofi"
  "SUPER + E" "File manager" "Thunar"
  "SUPER + B" "Web browser" "Default browser"
  "SUPER + Q" "Close window" "Clean close"
  "SUPER + SHIFT + Q" "Force quit" "Kills the active process"
  "SUPER + SHIFT + SPACE" "Toggle floating" ""
  "SUPER + ALT + SPACE" "Float all windows" ""
  "SUPER + F" "Maximize window" ""
  "SUPER + SHIFT + F" "Fullscreen" ""
  "SUPER + G" "Group windows (tabs)" ""
  "SUPER + CTRL + Tab" "Change tab in group" ""
  "SUPER + Tab" "Next workspace" ""
  "SUPER + SHIFT + Tab" "Previous workspace" ""
  "SUPER + W" "Change wallpaper" "Colors follow it"
  "SUPER + X" "Panel" "Clock, weather, music and system"
  "SUPER + SHIFT + W" "Wallpaper effects" ""
  "SUPER + SHIFT + N" "Notifications" "SwayNC"
  "ALT + SHIFT + S" "Screenshot (area)" ""
  "SUPER + Print" "Screenshot (full)" "Grim"
  "SUPER + ALT + V" "Clipboard with images" "Cliphist"
  "SUPER + ALT + M" "Audio output" ""
  "SUPER + ALT + P" "Play / pause" ""
  "SUPER + ALT + Arrows" "Swap windows" ""
  "Media keys" "Next / previous track" ""
  "SUPER + N" "Night light" "Hyprsunset"
  "SUPER + SHIFT + H" "Mute active window" ""
  "SUPER + ." "Emoji picker" ""
  "SUPER + SHIFT + P" "Pomodoro and clock" "Pomodoro, timer and stopwatch in a side tab"
  "SUPER + SHIFT + Z" "Study mode" "Workspace 3, Zen mode and Pomodoro"
  "SUPER + SHIFT + R" "Screen recorder (MP4)" ""
  "SUPER + SHIFT + C" "System clean-up" "Package cache and logs"
  "SUPER + F1" "Game mode" "Turns effects off"
  "SUPER + F2" "Power profile" "Saver / balanced"
  "SUPER + F3" "Heavy work mode" "Effects off, limits agents"
  "SUPER + ALT + N" "Quick notes" ""
  "CTRL + ALT + P" "Power menu" "Wlogout"
  "CTRL + ALT + L" "Lock screen" "Hyprlock"
  "SUPER + H" "Open this help" ""
  "" "" ""
  "Repository:" "https://github.com/Alejandro11R/alejodots" "Configuration and docs"
)
fi

# Launch yad with calculated width and height
GDK_BACKEND=$BACKEND yad \
  --center \
  --title="alejo dots - Shortcuts" \
  --width=720 \
  --height=620 \
  --no-buttons \
  --list \
  --column="$(t Tecla Key):" \
  --column="$(t Acción Action):" \
  --column="$(t Detalles Details):" \
  --timeout-indicator=bottom \
  "${filas[@]}"

#!/usr/bin/env bash
# La ayuda de atajos (SUPER + H). Otra vez, y se cierra. Cada fila: tecla|español|inglés
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
pkill -x rofi
pkill -x yad && exit 0

filas=()
while IFS='|' read -r tecla es en; do filas+=("$tecla" "$(t "$es" "$en")"); done <<'FILAS'
ESC|Cerrar esta ventana|Close this window
SUPER|La tecla con el logo de Windows|The key with the Windows logo
SUPER + O|Terminal flotante con IA (OpenCode)|Floating terminal with AI (OpenCode)
SUPER + ALT + A|Revisar una zona de la pantalla con IA|Review an area of the screen with AI
SUPER + Z|Modo Zen: sin barra, luz cálida y ventana grande|Zen mode: no bar, warm light, big window
SUPER + A|Vista general de ventanas y escritorios|Overview
SUPER + V|Cambiar la división: horizontal o vertical|Toggle split
SUPER + ALT + T|Copiar el texto que se ve en la pantalla|Copy text from the screen (OCR)
SUPER + Enter|Terminal|Terminal
SUPER + SHIFT + Enter|Terminal desplegable|Dropdown terminal
SUPER + Space|Buscador|Launcher
SUPER + Y|Vista previa de un archivo|Quick Look
SUPER + D|Lanzador de Aplicaciones|App launcher
SUPER + E|Explorador de Archivos|File manager
SUPER + B|Navegador Web|Web browser
SUPER + Q|Cerrar ventana activa|Close window
SUPER + SHIFT + Q|Forzar el cierre de la ventana|Force quit
SUPER + SHIFT + SPACE|Alternar ventana flotante|Toggle floating
SUPER + ALT + SPACE|Flotar todas las ventanas|Float all windows
SUPER + F|Maximizar ventana|Maximize window
SUPER + SHIFT + F|Pantalla completa|Fullscreen
SUPER + G|Agrupar ventanas (Pestañas)|Group windows (tabs)
SUPER + CTRL + Tab|Cambiar de pestaña en el grupo|Change tab in group
SUPER + Tab|Espacio siguiente|Next workspace
SUPER + SHIFT + Tab|Espacio anterior|Previous workspace
SUPER + W|Cambiar fondo de pantalla|Change wallpaper
SUPER + X|Panel|Panel
SUPER + SHIFT + W|Efectos de wallpaper|Wallpaper effects
SUPER + SHIFT + N|Panel de Notificaciones|Notifications
ALT + SHIFT + S|Captura de pantalla (Región)|Screenshot (area)
SUPER + Print|Captura de pantalla completa|Screenshot (full)
SUPER + ALT + V|Portapapeles con Imágenes|Clipboard with images
SUPER + ALT + M|Por dónde suena: laptop, HDMI o audífonos|Audio output
SUPER + ALT + P|Reproducir o pausar|Play / pause
SUPER + ALT + ← ↑ ↓ →|Intercambiar ventanas|Swap windows
⏮ ⏭|Pista siguiente / anterior|Next / previous track
SUPER + N|Luz Nocturna / Calidez|Night light
SUPER + SHIFT + H|Silenciar audio de ventana activa|Mute active window
SUPER + .|Selector de Emojis|Emoji picker
SUPER + SHIFT + P|Pomodoro y reloj|Pomodoro and clock
SUPER + SHIFT + Z|Perfil de estudio|Study mode
SUPER + SHIFT + R|Grabar la pantalla|Screen recorder (MP4)
SUPER + SHIFT + C|Limpieza del Sistema|System clean-up
SUPER + F1|Modo juego: apaga los efectos|Game mode: effects off
SUPER + F2|Alternar Perfil de Energía|Power profile
SUPER + F3|Modo de trabajo pesado|Heavy work mode: effects off
SUPER + ALT + N|Notas rápidas|Quick notes
CTRL + ALT + P|Menú de Apagado / Salida|Power menu
CTRL + ALT + L|Bloquear pantalla|Lock screen
SUPER + H|Abrir esta Guía de Atajos|Open this help
FILAS
GDK_BACKEND=wayland exec yad --list --center --no-buttons --width=640 --height=620 --title="Remanso - Shortcuts" \
  --column="$(t Tecla Key)" --column="$(t "Qué hace" "What it does")" "${filas[@]}"

# El programa que pinta el fondo: awww, o swww (como se llamaba antes). Se carga con:  . WallpaperCmd.sh
WWW_CMD=awww; command -v awww >/dev/null || WWW_CMD=swww
WWW_DAEMON="$WWW_CMD-daemon"
WWW_RESIZE="${WALLPAPER_RESIZE_MODE:-crop}"   # crop llena la pantalla; fit muestra la imagen entera
export WWW_CMD WWW_DAEMON WWW_RESIZE

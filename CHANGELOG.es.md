# Lista de cambios

[English](CHANGELOG.md)

## Sin versión todavía

### Nuevo

- `update.sh`: muestra qué hay de nuevo, hace un respaldo y conserva los archivos que hayas cambiado.
- `uninstall.sh`: devuelve lo que tenías antes y no borra nada.
- Pruebas automáticas, guía para colaborar y formularios para avisar de problemas.
- `install.sh --reset`, para reemplazar también los archivos que hayas cambiado.

### Cambios

- `install.sh` conserva los archivos que hayas cambiado. Si alejo dots también cambió alguno, la versión nueva queda al lado, con `.new` al final.
- El botón de actualizar abre `update.sh`. El anterior buscaba un archivo que no existía.

## Primera versión pública (2026-12-02)

- Colores según el fondo, panel, pantalla de bloqueo, aviso de calor y modo de trabajo pesado.
- Instalador que se adapta a cada PC.
- Mensajes principales en inglés y español.
- Basado en [Hyprland-Dots](https://github.com/LinuxBeginnings/Hyprland-Dots). Ver [CREDITS.md](CREDITS.md).

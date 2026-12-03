# alejo dots

[English](README.md) · [Ver la página web](https://alejandro11r.github.io/alejodots/)

Escritorio para **Hyprland 0.57+ (configuración en Lua)** pensado para equipos modestos. Se usa a diario en una laptop con Intel Celeron N4020.

Es una versión modificada de [Hyprland-Dots (KoolDots)](https://github.com/LinuxBeginnings/Hyprland-Dots). Ver [CREDITS.md](CREDITS.md).

## Capturas

| Escritorio | Panel (`SUPER + X`) |
| :---: | :---: |
| ![Escritorio](assets/laptop_preview.png) | ![Panel](assets/panel_preview.png) |

| Fondos (`SUPER + W`) | Pantalla vertical |
| :---: | :---: |
| ![Fondos](assets/wallpapers_preview.png) | <img src="assets/monitor_preview.png" alt="Pantalla vertical" width="180"> |

## Qué trae

- **Colores según el fondo:** barra, bordes, menús, notificaciones, panel y bloqueo.
- **Panel** con reloj, clima, música, calendario y estado del PC. Se cierra del todo al ocultarlo.
- **Aviso de calor:** registra la temperatura y avisa qué programa gasta más. Reporte: `heat-report`.
- **Modo de trabajo pesado:** quita los efectos. Si usas herdr, también limita sus agentes a un núcleo.
- **Pantalla de bloqueo** con el fondo y los colores del escritorio.
- Vista de espacios, portapapeles con miniaturas, terminal desplegable, notas, Pomodoro y grabador.

## Instalar

El instalador automático usa `pacman` y está diseñado para Arch Linux, CachyOS y otros derivados de Arch. La configuración del escritorio requiere Hyprland 0.57 o superior con soporte para Lua.

```bash
git clone https://github.com/Alejandro11R/alejodots.git ~/alejoDots
cd ~/alejoDots
./install.sh --dry-run    # muestra qué haría, sin cambiar nada
./install.sh              # instala todo
```

- Respalda la configuración que reemplaza en `~/.config/_alejodots_backup_FECHA`. Para volver atrás: `./uninstall.sh`. No borra nada.
- Se adapta a la gráfica, la batería, el brillo y el cargador. Las pantallas se acomodan con `nwg-displays`.
- Idioma: `./install.sh --lang es` o `--lang en`.
- Se puede repetir. Respeta las pantallas y los colores que ya tengas.
- El clima es opcional: escribe tu ciudad en `~/.config/alejodots/weather.json`.

Probado en simulaciones de equipos Intel y AMD. Con NVIDIA no se ha probado.

### Debian, Ubuntu y otras distribuciones

Con Hyprland 0.57 o superior, puedes usar estos dotfiles como base para una instalación manual. Hay que adaptar las dependencias y las integraciones del sistema. El instalador sigue requiriendo `pacman` con `--no-packages` y la compatibilidad de alejo dots en estas distribuciones está pendiente de pruebas.

## Atajos

| Atajo | Acción |
| :--- | :--- |
| `SUPER + Enter` | Terminal |
| `SUPER + Espacio` | Buscador |
| `SUPER + W` / `CTRL + ALT + W` | Elegir fondo / fondo al azar |
| `SUPER + X` | Panel |
| `SUPER + A` | Vista de espacios |
| `SUPER + Y` | Vista previa de archivos |
| `SUPER + ALT + V` | Portapapeles |
| `SUPER + SHIFT + Enter` | Terminal desplegable |
| `SUPER + F2` | Modo de energía |
| `SUPER + F3` | Modo de trabajo pesado |
| `CTRL + ALT + L` | Bloquear |
| `SUPER + H` | Ver todos los atajos |

## Actualizar

```bash
cd ~/alejoDots
./update.sh --dry-run    # muestra qué hay nuevo
./update.sh
```

Hace un respaldo primero y conserva los archivos que hayas cambiado. Si alejo dots también cambió alguno, la versión nueva queda al lado, con `.new` al final.

## Desinstalar

```bash
./uninstall.sh --dry-run    # muestra qué haría
./uninstall.sh
```

Devuelve lo que tenías antes y guarda alejo dots en `~/.config/_alejodots_removed_FECHA`. No quita programas, fondos ni servicios del sistema.

## Colaborar

Mira [CONTRIBUTING.es.md](CONTRIBUTING.es.md).

## Licencia

[GPL v3](LICENSE). Algunos archivos tienen otra licencia: ver [CREDITS.md](CREDITS.md).

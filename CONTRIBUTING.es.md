# Cómo colaborar

[English](CONTRIBUTING.md)

Gracias por ayudar. Puedes escribir en español o en inglés.

## Avisar de un problema

Abre un [issue](https://github.com/Alejandro11R/remanso/issues) y cuenta:

- Qué hiciste, qué esperabas y qué pasó.
- Tu distribución, tu tarjeta gráfica y lo que muestra `hyprctl version`.
- Los errores: `hyprctl configerrors`.

Revisa que tu texto y tus capturas no muestren claves ni datos personales.

## Enviar un cambio

1. Haz un fork y crea una rama.
2. Cambia una sola cosa a la vez.
3. Corre las pruebas. Usan carpetas temporales y no tocan tu configuración:

   ```bash
   tests/lint.sh           # errores de escritura
   tests/qml.sh            # abre cada ventana de Quickshell y la pantalla de inicio en un sway sin pantalla, y revisa lo que lee la barra (necesita sway y jq)
   tests/test_install.sh   # instalar, actualizar y desinstalar (unos 6 minutos)
   ```

4. Abre un pull request y explica qué cambiaste y cómo lo probaste. Si cambia cómo se ve, agrega una captura.

## Reglas

- **Que sea liviano.** El equipo de referencia es un Intel Celeron N4020. Evita programas siempre abiertos y efectos pesados.
- **No perder archivos de nadie.** El instalador hace un respaldo primero; el desinstalador no borra nada. Si cambias alguno, agrega una prueba.
- **Los dos idiomas.** En los scripts, escribe los mensajes como `t "español" "english"` (mira `config/hypr/UserScripts/lang.sh`).
- **Sin datos personales:** usa `$HOME` en vez de tu ruta.
- **Conserva los créditos** al inicio de los archivos. Si agregas algo de otra persona, revisa su licencia y ponlo en [CREDITS.md](CREDITS.md).

Tus cambios se publican con [GPL v3](LICENSE).

## Dónde está cada cosa

| Carpeta | Qué tiene |
| :--- | :--- |
| `config/hypr/base` | Lo que viene de Hyprland-Dots |
| `config/hypr/alejo` | Atajos y ajustes propios de Remanso |
| `config/hypr/custom` | Lo de cada persona: actualizar no lo toca |
| `config/hypr/UserScripts` | Scripts hechos para Remanso |
| `config/hypr/scripts` | Scripts, la mayoría de Hyprland-Dots |
| `config/quickshell/panel` | Panel |
| `config/waybar` | Barra |
| `installer` | Lista de programas y adaptación a cada PC |
| `tests` | Pruebas automáticas |

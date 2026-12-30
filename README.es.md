<p align="center"><img src="assets/portada/portada.webp" alt="Remanso: el selector de fondos y los mundos según la hora, en un escritorio Hyprland que toma los colores del fondo" width="100%"></p>

[English](README.md) · [Ver la página web](https://alejandro11r.github.io/remanso/) · [Primeros pasos](#primeros-pasos)

Escritorio para **Hyprland 0.57+ (configuración en Lua)** que toma los colores de tu fondo y se adapta a tu equipo: elige un nivel de efectos para él, baja los efectos si el PC se calienta y ahorra batería cuando hace falta. Se usa a diario en una laptop con Intel Celeron N4020.

Hecho para Remanso: la Isla Dinámica y la barra, el panel, el selector de fondos, la ventana Personalizar, los mundos según la hora, el bloqueo, los niveles de efectos con cuidado del calor y la batería, el comando `remanso`, el instalador y los fondos.

## Capturas

| Ventanas | Isla Dinámica (`SUPER + I`) |
| :---: | :---: |
| ![Tres ventanas ordenadas](assets/capturas/ventanas-es.webp) | ![La Isla Dinámica abierta](assets/capturas/panel-es.webp) |

| Fondos (`SUPER + W`) | Mundos según la hora |
| :---: | :---: |
| ![El selector de fondos con sus colores](assets/capturas/fondos-es.webp) | ![Un fondo para la mañana, el día, la tarde y la noche](assets/capturas/horas-es.webp) |

| Personalizar (`SUPER + ,`) | Bloqueo (`CTRL + ALT + L`) |
| :---: | :---: |
| ![La ventana Personalizar](assets/capturas/personalizar-es.webp) | ![La pantalla de bloqueo](assets/capturas/bloqueo-es.webp) |

## Qué trae

- **Colores según el fondo:** barra, bordes, menús, terminal, carpetas, ventanas, notificaciones, panel, menú de apagado y bloqueo.
- **Selector de fondos** (`SUPER + W`): tus fondos en un arco, búsqueda por nombre, filtro por color con `Tab` y los colores que tomará el escritorio antes de aplicarlo. Se cierra del todo al elegir uno. La animación del cambio sigue el nivel de efectos.
- **Panel** (SUPER + X o clic en el reloj) en vidrio: la fecha y el clima arriba, el calendario con notas, la música (o el mundo del fondo cuando no suena nada) y el ambiente; el estado del PC en una línea que solo se pinta si algo está alto; los efectos detrás de ⚙. Se cierra del todo al ocultarlo. Toca un día para escribirle una nota corta (`Enter` guarda, vacía la borra); los días con nota llevan un punto. También desde la terminal: `remanso nota 2026-12-24 Cena`.
- **Ambientes** en el panel: Estudio, Noche (luz cálida y menos brillo) y Ligero (sin efectos, modo Eco). Normal lo devuelve todo.
- **Aviso de calor:** registra la temperatura y avisa qué programa gasta más. Reporte: `heat-report`.
- **Niveles de efectos:** Ahorro (sin desenfoque, sombras ni animaciones), Equilibrado (pensado para un Celeron) y Completo (desenfoque fuerte, sombras grandes y animaciones suaves y largas). El instalador elige uno para tu equipo; lo cambias en el panel o con `remanso efectos`. En el panel, cada nivel se elige con una miniatura que lo muestra.
- **Barra en dos islas de vidrio:** al centro los espacios, la hora en letra con serifa, la fecha corta y la canción; a la derecha el estado y el botón de apagar. El vidrio toma el color del fondo. La temperatura solo aparece cuando hace calor (ámbar o roja), junto a la batería.
- **Letras de Remanso:** Instrument Serif para la hora y las frases, Inter para lo demás. Las dos son libres (OFL) y el instalador las copia a `~/.local/share/fonts/remanso`.
- **Ventanas con aire:** también con una sola ventana hay espacio alrededor, esquinas suaves y un borde fino del color del fondo; solo la pantalla completa los quita. Las ventanas aparecen creciendo un poquito.
- **Lanzador y menús en vidrio:** `SUPER + D` y `SUPER + Espacio` abren una sola lista al centro, con la búsqueda en letra con serifa y en tu idioma ("¿Qué abrimos?"). Tab cambia entre apps, archivos, terminal y ventanas. Todos los menús de rofi (portapapeles, emojis, atajos, fondos…) usan el mismo estilo; el de antes sigue en el selector de estilos (`SUPER + CTRL + R`).
- **Notificaciones en vidrio:** salen centradas debajo de la isla, con la letra Inter y en tu idioma. El panel (`SUPER + SHIFT + N` o la campanita) se abre a la derecha con lo que llegó, "No molestar", volumen, brillo y cuatro botoncitos (bloquear, avión, silenciar y Bluetooth). Vacío dice "Todo en calma.".
- **Modo claro:** `SUPER + SHIFT + T` pone todo el escritorio claro con los mismos colores del fondo, y lo devuelve a oscuro: barra, panel, terminales, menús, notificaciones, ventanas, carpetas y pantalla de bloqueo. Brave y las páginas web también lo siguen. Se mantiene al reiniciar, al cambiar de fondo y al actualizar.
- **Una terminal que sigue al mundo:** kitty deja ver un poco del fondo en Equilibrado y más en Completo (en Ahorro es opaca); solo el fondo se transparenta, el texto queda nítido. Un nivel nuevo se ve en las terminales que abras después del cambio. Sus pestañas inclinadas y numeradas toman el color de tu mundo.
- **Efectos que siguen el calor:** con 88 °C durante 2 minutos se quitan el desenfoque y las sombras; con 92 °C, también las animaciones. Vuelven cuando el PC se enfría.
- **Cuidado de la batería:** sin cargador usa el modo Eco; con 20 % pasa a Ligero. Al conectar el cargador vuelve todo.
- **Modo de trabajo pesado:** quita los efectos. Si usas herdr, también limita sus agentes a un núcleo.
- **Pantalla de bloqueo** en el mismo lugar tranquilo: tu fondo nítido, con una niebla de su color que sube desde abajo. En la laptop, la hora, la fecha, el nombre del mundo con su frase y la contraseña; en las otras pantallas, solo su mundo. La canción que suena y la batería baja aparecen arriba solo cuando hay algo. Las teclas de música funcionan sin desbloquear. Con `remanso profundidad encender`, en un fondo con personaje la hora grande va detrás de él.
- **La Isla dinámica y barra unificada (Quickshell v2, estilo NotchNook):** tres estilos en vivo (**Notch OLED**, **Notch Vidrio** y **Píldora flotante**) desde `Personalizar`. Píldora central con hora en Instrument Serif, fecha corta, clima opcional, **Burbuja Dividida** (dos actividades vivas), gestos táctiles, OSD de teclado / salida de audio / `submap` y Hub horizontal de 4 pestañas (**Ahora** con calendario semanal, Pomodoro, **Espejo de cámara bajo demanda**, grabación, captura con anotación `swappy`, OCR, reproductor con letras sincronizadas vía `lrclib.net` y selector `#1/#2` · **Bandeja** con Estante visual de archivos, `Ctrl+V` `text/uri-list` y recientes de `cliphist` · **Control** con mezclador de audio por aplicación, selectores inline de Audio/Wi-Fi/Bluetooth, energía, toggles, ambientes y actualizaciones · **Calendario** con clima y notas). Waybar sigue intacto como respaldo en **Ahorro** o con `remanso barra waybar`.
- **Suite nativa en Quickshell (0 MB en reposo):** lanzador unificado estilo Spotlight (`SUPER + Espacio` con Apps + ventanas abiertas + `Scratch`, Portapapeles con filtros e imagen previa, Calculadora `=` y Acciones `>`), menú de apagado nativo (`L/S/E/H/R/U`), cuentagotas con lupa 8× (`SUPER + ALT + K`), notas rápidas (`SUPER + ALT + N`), **6 paletas fijas** (Catppuccin, Nord, Tokyo Night, Gruvbox, Everforest, Rosé Pine) además de *Del fondo* (`remanso paleta`), micro-sonidos opcionales de interfaz, `fontconfig` unificado y tema **SDDM «Remanso»** en Qt6 (`sudo bash installer/sddm-remanso.sh`; con `--quitar` vuelve la pantalla de inicio que tenías, y lo mismo `installer/plymouth-remanso.sh` para la pantalla de arranque).
- **Comportamiento refinado de ventanas:** imantado flotante (`snap`), seguimiento de workspace al abrir apps lentas, `PiP` anclado abajo a la derecha sin atenuar, diálogos localizados flotantes, pila ligera de minimizado (`SUPER + CTRL + M` / `SUPER + CTRL + SHIFT + M`), opacidad rápida (`SUPER + O`) y notificaciones de `swaync` arriba a la derecha sin tapar la Isla.
- **Mundos:** con el escritorio vacío, abajo a la izquierda aparece el nombre del mundo (el fondo de Remanso que tienes puesto) y su frase, en tu idioma. Un fondo tuyo no muestra nada. Al abrir una ventana se va y no gasta memoria. Para quitarlo: `echo no > ~/.config/alejodots/widgets`.
- **Pomodoro, temporizador y cronómetro** (`SUPER + SHIFT + P`) en una pestaña lateral, con pausa. El tiempo sigue corriendo al cerrarla. Mientras corre una cuenta atrás, una línea fina arriba de la pantalla se va llenando; con el nivel Ahorro el tiempo se ve en la barra.
- **Overview** (`SUPER + A`): solo los escritorios en uso, grandes, cada uno con la forma y el fondo de su pantalla, y "+" para uno nuevo, bajo el mundo del fondo. Abre en la pantalla donde estás y se cierra del todo. ← → y `Enter` para ir, `Esc` para cerrar; arrastra una ventana a otro escritorio o a "+", el botón central la cierra.
- Portapapeles con miniaturas, terminal desplegable, notas y grabador.

## Instalar

El instalador automático funciona en Arch Linux, CachyOS y otros derivados de Arch (con `pacman`), y en Fedora 45 o superior (con `dnf`). La configuración del escritorio requiere Hyprland 0.57 o superior con soporte para Lua.

Con una línea: descarga Remanso en `~/remanso`, muestra lo que cambiaría y pregunta antes de instalar.

```bash
curl -fsSL https://alejandro11r.github.io/remanso/instalar | bash
```

Las opciones van después de `bash -s --`, por ejemplo `| bash -s -- --lang es --no-packages`. Puedes [leer el script antes](instalar.sh).

O paso a paso:

```bash
git clone https://github.com/Alejandro11R/remanso.git ~/remanso &&
cd ~/remanso &&
./install.sh --dry-run    # lista los cambios previstos en la configuración
```

Si todo se ve bien, instala:

```bash
./install.sh
```

- Respalda la configuración que reemplaza en `~/.config/_alejodots_backup_FECHA`. Para volver atrás: `./uninstall.sh`. No borra nada.
- Se adapta a la gráfica, la batería, el brillo y el cargador. Las pantallas se acomodan con `nwg-displays`; una pantalla girada usa la versión vertical del fondo si está en `verticales/`.
- Idioma: `./install.sh --lang es` o `--lang en`.
- Se puede repetir. Respeta las pantallas y los colores que ya tengas.
- El clima es opcional: escribe tu ciudad en `~/.config/alejodots/weather.json`.

Probado en simulaciones de equipos Intel y AMD. Con NVIDIA no se ha probado.

### Fedora

Fedora no trae Hyprland 0.57, así que el instalador pregunta antes de activar tres repositorios de la comunidad (COPR): `sdegler/hyprland` (Hyprland y sus herramientas), `alebastr/sway-extras` (`awww`) y `yselkowitz/nwg-shell` (`nwg-displays`). Las fuentes Nerd, el cursor Bibata y el tema Flat-Remix se bajan de sus versiones oficiales y se comprueban antes de usarlos. El controlador de video de Intel está en RPM Fusion y solo se instala si dices que sí. Fedora Atomic (Silverblue, Sway Atomic) no está soportado.

Si usas Sway: Sway y Remanso guardan la barra en la misma carpeta (`~/.config/waybar`), así que después de instalar, la barra de Sway usa la configuración de Remanso. La tuya queda en el respaldo que hace el instalador.

### Debian, Ubuntu y otras distribuciones

Con Hyprland 0.57 o superior, puedes usar estos dotfiles como base para una instalación manual. `./install.sh --sin-paquetes` copia la configuración en cualquier distribución; los programas de `installer/packages.txt` los instalas tú. Remanso no se ha probado en estas distribuciones.

## Primeros pasos

Después de instalar, cierra sesión y elige **Hyprland** en la pantalla de inicio de sesión.

1. Pulsa `SUPER + Espacio` para buscar una aplicación o `SUPER + Enter` para abrir la terminal.
2. Pulsa `SUPER + W` y elige un fondo. La barra, los menús y el panel toman sus colores de la imagen. Puedes [ver el cambio de fondo en la web](https://alejandro11r.github.io/remanso/#escritorio).
3. Abre el panel con `SUPER + X` y consulta todos los atajos con `SUPER + H`.

### Si el portátil se calienta

Pulsa `SUPER + F3` para activar el modo de trabajo pesado y apagar los efectos. En la terminal, ejecuta `heat-report` para ver las temperaturas y los programas que más CPU usaron. El reporte necesita que el monitor haya registrado lecturas.

### Actualizar o recuperar tu configuración

Empieza con la simulación de [Actualizar](#actualizar). Si aparece un archivo `.new`, compáralo con tu archivo actual antes de incorporar cambios. Si quieres recuperar el escritorio anterior, usa la simulación de [Desinstalar](#desinstalar) para ver qué se restaurará y luego ejecuta el desinstalador desde la carpeta del repositorio.

### Avisar de un problema

Incluye qué hiciste, qué esperabas y qué pasó. Añade tu distro, tu gráfica y la salida de `hyprctl version` y `hyprctl configerrors` si la sesión de Hyprland está abierta. Sigue la [guía para reportar problemas](CONTRIBUTING.es.md#avisar-de-un-problema).

## El comando `remanso`

| Comando | Qué hace |
| :--- | :--- |
| `remanso revisar` | Dice si algo está mal y cómo arreglarlo |
| `remanso atajos` | Muestra tus atajos reales |
| `remanso fondo` | Abre el selector de fondos |
| `remanso mundos [encender\|apagar]` | Un fondo para cada momento del día; `remanso mundos tarde 17:30 05-sand.jpg` cambia uno |
| `remanso tema [claro\|oscuro\|alternar]` | Muestra o cambia entre modo claro y oscuro |
| `remanso barra [isla|waybar]` | Cambia entre la barra con Isla Dinámica (Quickshell) y Waybar |
| `remanso paleta [nombre]` | Del fondo o Catppuccin, Nord, Tokyo, Gruvbox, Everforest, Rosé Pine |
| `remanso personalizar` | Abre la ventana visual para ajustar Remanso |
| `remanso ambiente [nombre]` | Cambia el ambiente: normal, estudio, noche o ligero |
| `remanso calor [apagar\|encender]` | Muestra la temperatura; apaga o enciende el cuidado del calor |
| `remanso efectos [ahorro\|equilibrado\|completo]` | Muestra o cambia el nivel de efectos |
| `remanso bateria [apagar\|encender]` | Muestra la batería; apaga o enciende el paso a Ligero con 20 % |
| `remanso profundidad [encender\|apagar]` | La hora detrás del personaje en el bloqueo (descarga unos 640 MB; apagar lo borra) |
| `remanso actualizar` | Busca una versión nueva y pregunta antes de instalarla |

Tus cambios van en `~/.config/hypr/custom`. Actualizar no toca esa carpeta.

## Atajos

| Atajo | Acción |
| :--- | :--- |
| `SUPER + Enter` | Terminal |
| `SUPER + Espacio` | Buscador |
| `SUPER + W` / `CTRL + ALT + W` | Elegir fondo / fondo al azar |
| `SUPER + X` | Panel |
| `SUPER + ,` | Personalizar Remanso |
| `SUPER + SHIFT + T` | Modo claro u oscuro |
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
cd ~/remanso &&
./update.sh --dry-run    # muestra qué hay nuevo
```

Si todo se ve bien, actualiza:

```bash
./update.sh
```

Hace un respaldo primero y conserva los archivos que hayas cambiado. Si Remanso también cambió alguno, la versión nueva queda al lado, con `.new` al final. Si Hyprland encuentra errores en la configuración nueva, vuelve sola la que tenías: lo nuevo queda aparte en `~/.config/_alejodots_roto_FECHA` y la próxima actualización lo intenta otra vez.

## Desinstalar

```bash
./uninstall.sh --dry-run    # muestra qué haría
./uninstall.sh
```

Devuelve lo que tenías antes y guarda Remanso en `~/.config/_alejodots_removed_FECHA`. No quita programas, fondos ni servicios del sistema.

## Colaborar

Mira [CONTRIBUTING.es.md](CONTRIBUTING.es.md).

## Licencia

[GPL v3](LICENSE). La configuración base y buena parte de los scripts vienen de [Hyprland-Dots (KoolDots)](https://github.com/LinuxBeginnings/Hyprland-Dots), modificados. Algunos archivos tienen otra licencia: ver [CREDITS.md](CREDITS.md).

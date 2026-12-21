# Lista de cambios

[English](CHANGELOG.md)

## Sin versión todavía

### Nuevo

- La terminal sigue al mundo. kitty deja ver un poco del fondo en Equilibrado y más en Completo, con un rastro suave del cursor; en Ahorro queda opaca. Solo el fondo se transparenta: Hyprland ya no desvanece toda la ventana, así que el texto queda nítido. Las pestañas son inclinadas y numeradas, la activa con el acento de tu mundo, en modo oscuro y claro. `alejo efectos` cambia los colores al instante; la transparencia nueva sale en las terminales que abras después del cambio (la desplegable, al volver a entrar). Quick Look y las ventanas de opencode siguen opacas. Al actualizar, las instalaciones viejas también reciben la terminal nueva.
- El menú de Animaciones (SUPER + Shift + A) ofrece primero volver a la Niebla y marca la que tienes puesta. Si en custom/animations.lua había algo tuyo, lo guarda en custom/animations.lua.antes antes de reemplazarlo. Sus presets ya no vuelven a prender las animaciones en Ahorro. Arreglado: 00-default, 01-default - v2 y Mahaveer - me-2 rompían la configuración con Hyprland 0.57.
- Etapa 3, cierre: los menús de rofi hablan el idioma de Remanso. Emojis, portapapeles, calculadora, búsqueda web, atajos, música, efectos del fondo, estilos y disposiciones de Waybar, animaciones, temas de zsh, temas de rofi, SSH y perfiles de monitor preguntan en español o en inglés, según tengas Remanso, con voz calmada y sin emojis, y lo mismo los avisos que mandan. Una imagen copiada ahora dice "[Imagen]" (o "[Image]"). El selector de ventanas (`SUPER + Ctrl + S`) también pregunta en tu idioma. Si alguien abre un menú sin su script, su tema queda en un inglés calmo.
- Etapa 3f del nuevo estilo: las transiciones en Niebla. En Equilibrado las ventanas aparecen y se van con un fundido, creciendo apenas; un escritorio se funde en el otro sin deslizarse; el lanzador, las notificaciones, los paneles, el overview y la terminal desplegable se aclaran; y al cambiar de fondo el viejo se disuelve despacio en el nuevo (1,5 s). Al reacomodarse, las ventanas siguen deslizándose a su lugar, pero con la misma curva suave. Completo hace lo mismo, más lento y amplio (el fondo en 2 s), y ya no rebota, tampoco en su vista previa del panel. Ahorro queda igual. Tus animaciones en `custom/animations.lua` siguen ganando.
- Etapa 3e del nuevo estilo: el overview (`SUPER + A`), en calma. Solo los escritorios en uso (y los que están en pantalla), grandes, cada uno con la forma y el fondo de su pantalla, y un "+" angosto para el primero libre; arriba el mundo del fondo y su frase, y una línea de ayuda en tu idioma. Abre ya visible en la pantalla donde estás y el proceso termina al cerrarlo (no queda nada en memoria). ← → eligen, `Enter` va, `Esc` cierra; arrastra una ventana a otro escritorio o a "+", el botón central la cierra. En Ahorro las ventanas son una foto fija. Se fueron la esquina activa y el desenfoque de atrás. Arreglado: ir, mover y cerrar desde el overview vuelven a funcionar con la configuración en Lua de Hyprland 0.57.
- Etapa 3d del nuevo estilo: el panel del reloj, en calma. Vidrio casi sólido, la fecha en Instrument Serif y el resto en Inter. Adelante, el calendario con su nota, la música (o el nombre del mundo y su frase si no suena nada) y las cuatro fichas de ambiente. Se fueron la hora grande, que ya está en la isla, y los anillos: el procesador, la memoria, el calor y la batería van en una línea tenue que se pone amarilla o roja solo si algo está alto. Luz cálida, no molestar y cuidar calor son botoncitos con su nombre al pasar el mouse; los efectos quedan detrás de ⚙. La vista de solo música muestra los tiempos de la canción. En inglés, las letras del calendario ya salen en inglés.
- Etapa 3c del nuevo estilo: la pantalla de bloqueo. El fondo queda nítido, con una niebla del color del tema que sube desde abajo (se pinta una vez al cambiar de fondo). La pantalla de la laptop muestra la hora (12 h, sin AM/PM), la fecha, el nombre del mundo con su frase y la contraseña en vidrio; las demás pantallas, solo su mundo. `bloquear.sh` lo decide justo antes de bloquear (el `lock_cmd` de hypridle), así acierta con un monitor nuevo o con la tapa cerrada y un monitor conectado; si algo falla, hyprlock abre igual con la contraseña en todas las pantallas. Se fueron el clima y el nombre de usuario; la batería sale solo si está baja. Arreglado: sin música ya no sale un cuadro azul donde va la carátula.
- Etapa 3b del nuevo estilo: las notificaciones salen centradas debajo de la isla, en vidrio y con Inter; el panel se abre a la derecha con solo lo que llegó y una fila delgada (volumen, brillo, bloquear, avión, silenciar, Bluetooth). Los textos salen en tu idioma, también cuando la barra despierta las notificaciones. La música y los botones de apagar quedan en el panel del reloj y en la barra.
- Etapa 3a del nuevo estilo: el lanzador (`SUPER + D`), el buscador (`SUPER + Espacio`) y todos los menús de rofi en el mismo vidrio que la barra, una sola lista al centro, la búsqueda en Instrument Serif y en tu idioma, Tab para cambiar de modo.
- Etapa 1 del nuevo estilo (dreamcore calmado): la barra en dos islas de vidrio, la hora en Instrument Serif y la fecha corta en el idioma de Remanso, letras Inter e Instrument Serif incluidas, ventanas con aire y borde fino también cuando están solas, aparecer suave, y el escritorio vacío con el nombre del mundo y su frase en vez de repetir la hora.
- `update.sh`: muestra qué hay de nuevo, hace un respaldo y conserva los archivos que hayas cambiado.
- `uninstall.sh`: devuelve lo que tenías antes y no borra nada.
- Pruebas automáticas, guía para colaborar y formularios para avisar de problemas.
- `install.sh --reset`, para reemplazar también los archivos que hayas cambiado.
- Guía de primeros pasos en los dos README.
- La terminal, el menú de apagado, las carpetas y las ventanas GTK, como Thunar, toman los colores del fondo.
- Cuatro fondos nuevos: ciudad, mar, pinos y montañas. Si ya tenías Remanso, cópialos de `assets/wallpapers`.

### Cambios

- Ambientes: Estudio, Noche y Ligero, desde el panel (`SUPER + X`) o con `alejo ambiente`. El panel también trae luz cálida, no molestar y cuidar el calor.
- Si el PC sigue caliente, el escritorio quita el desenfoque, las sombras y luego las animaciones, y los devuelve al enfriarse. `alejo calor apagar` lo desactiva.
- Nuevo comando `alejo`: revisa el escritorio, muestra tus atajos reales, cambia el fondo y actualiza.
- SUPER + SHIFT + K muestra los atajos que de verdad están cargados. Antes la lista estaba mal.
- Los ajustes están en tres carpetas: `hypr/base`, `hypr/alejo` y `hypr/custom`. Los tuyos van en `custom`, y actualizar no la toca. Los cambios que ya habías hecho se pasan ahí.
- Al instalar se conserva tu teclado. Antes se ponía el latinoamericano a todos.
- Se quitaron 246 archivos sin uso, entre ellos el menú de temas de la terminal: la terminal sigue al fondo. Al actualizar no se borran de tu equipo.
- La ayuda de atajos (`SUPER + H`) ya muestra las teclas correctas del grabador, Pomodoro, espacios, intercambio de ventanas y pistas.
- Los pasos de instalación se detienen si falla la descarga.
- Actualizar ya no cambia los iconos ni el tema de ventanas que hayas elegido.
- Selector de fondos nuevo (`SUPER + W`): los fondos en un arco, búsqueda por nombre, filtro por color con `Tab` y una vista de los colores que tomará el escritorio. Solo gasta memoria mientras está abierto. Si falta Quickshell, se abre el menú de antes.
- `SUPER + SHIFT + P` abre una pestaña lateral con Pomodoro, temporizador y cronómetro, y se pueden pausar. El tiempo sigue corriendo al cerrar la pestaña. Mientras corre una cuenta atrás, una línea fina arriba de la pantalla se va llenando (se cierra sola al terminar); con el nivel Ahorro el tiempo se ve en la barra. Sin Quickshell se abre el menú de rofi, que ahora también trae pausa y cronómetro.
- La animación al cambiar de fondo sigue el nivel de efectos: un fundido corto en Ahorro (y con el PC caliente o en modo de trabajo pesado), un crecimiento suave en Equilibrado y una ola en Completo.
- El proyecto ahora se llama **Remanso** (antes, alejo dots). El repositorio es `Alejandro11R/remanso`, la página está en https://alejandro11r.github.io/remanso/ y el comando sigue siendo `alejo`. Los enlaces y direcciones de `git clone` viejos siguen funcionando.
- Logo nuevo: una ola tranquila que deja caer una gota. Los archivos están en `assets/logo` (para fondos oscuros y claros, y un ícono que se lee a 16 px).
- Portada nueva en los dos README: el logo y el escritorio con su panel abierto. Se rehace desde `assets/portada/portada.html` cuando cambian las capturas.
- Actualizar con marcha atrás: si Hyprland encuentra errores en la configuración nueva, `alejo actualizar` devuelve la que tenías, aparta lo nuevo en `_alejodots_roto_FECHA` y la carpeta vuelve a tu versión para intentarlo otra vez.
- La Isla: el volumen, el brillo, la canción nueva y el Pomodoro aparecen en una píldora arriba al centro, debajo de la barra, que cambia de forma con cada aviso y se recoge sola. Se abre solo mientras se ve; la canción nueva la detecta `isla-musica.sh` (menos de 2 MB). Con el nivel Ahorro siguen las notificaciones.
- La pantalla de bloqueo muestra la canción que suena (título, artista, si está en pausa) y su carátula. Sin música no aparece nada.
- Widgets del escritorio: hora, fecha, clima y canción sobre el fondo, solo con el espacio vacío. `escritorio-vigia.sh` escucha a Hyprland (unos 2 MB) y abre o cierra la pieza; con ventanas no existe. No aparecen con el nivel Ahorro ni si `~/.config/alejodots/widgets` dice `no`.
- Panel: los niveles de efectos se eligen con miniaturas hechas con tu fondo. Ahorro: ventanas planas; Equilibrado: redondeadas y con sombra suave; Completo: de vidrio, con sombra grande y un rebote al pasar el mouse. No usan efectos de GPU.
- Barra nueva: tres islas juntas al centro, colgando del borde de arriba como un notch, con el logo y el botón de apagar en las esquinas. La temperatura y la batería van en su propia cápsula, más grandes, y se pintan de ámbar (80 °C o 30 %) o rojo (88 °C o 15 %). El volumen y el wifi se muestran solo con su icono. Al pasar el mouse los colores cambian suave, el escritorio activo se estira y el logo se enciende con un brillo; nada se mueve solo, así que gasta lo mismo que antes. El logo abre un solo lanzador: otro clic lo cierra.
- Modo claro: `SUPER + SHIFT + T` (`wallpaper-theme.py --toggle`) cambia todo el escritorio entre la paleta oscura y una clara con el mismo tono del fondo. Las ventanas y las carpetas usan los temas Flat-Remix Light, las apps reciben `prefer-light` y la pantalla de bloqueo aclara su imagen en vez de oscurecerla. El modo se guarda en `~/.config/alejodots/mode` y se mantiene al cambiar de fondo y con `install.sh`. El modo oscuro queda igual.
- Notas en el calendario: toca un día del calendario del panel para escribir una nota corta (hasta 80 caracteres); los días con nota llevan un punto y la nota de hoy se ve al abrir el panel. `alejo nota [fecha] [texto]` las lee y escribe en `~/.config/alejodots/notes.json`; un archivo dañado se guarda aparte como `notes.json.roto`. Nada corre en segundo plano.
- La vista de escritorios toma los colores del fondo y sigue el modo claro u oscuro, en vez de unos morados fijos.
- Fedora: las descargas (fuentes, cursor y tema) dicen cuál viene, cuántas faltan y muestran una barra de progreso, para que el instalador no parezca pegado.
- Fedora: respeta `tuned-ppd` (los perfiles de energía de Fedora) y el `ffmpeg` de RPM Fusion, en vez de pedir paquetes que chocan con ellos. Los scripts del perfil de energía funcionan con `tuned-ppd` mediante `perfil-energia.sh`. La ventana de contraseña en Fedora es `mate-polkit`: el `hyprpolkitagent` del COPR pide un Qt más viejo que el `quickshell` de Fedora, y `dnf` dejaba fuera `quickshell` sin avisar.
- Fedora 45 o superior: el mismo instalador traduce cada programa a su nombre en Fedora, pregunta antes de activar tres repositorios COPR y baja las fuentes Nerd, el cursor Bibata y el tema Flat-Remix de sus versiones oficiales, comprobando cada archivo. `--sin-paquetes` ahora funciona en cualquier distribución. El instalador de una línea, la limpieza del sistema y el aviso del OCR también funcionan en Fedora.
- Barra en modo claro: la cápsula de calor y batería es más suave y con letra oscura, los puntos de los escritorios vacíos se ven, y un fondo casi gris le da al acento claro un poco de su color en vez de un gris sucio. Los colores del modo oscuro no cambian.
- Instalar con una línea: `curl -fsSL https://alejandro11r.github.io/remanso/instalar | bash`. Descarga Remanso en `~/remanso`, muestra lo que cambiaría y pregunta antes de instalar.
- Arreglado: en una laptop el instalador se detenía con "adapt.py: no encontré lo que debía cambiar en AutoPowerProfile.sh". El script de energía ya encuentra el cargador solo.
- `install.sh --dry-run` muestra cada archivo de configuración que copiaría, reemplazaría o conservaría.
- `install.sh` conserva los archivos que hayas cambiado. Si Remanso también cambió alguno, la versión nueva queda al lado, con `.new` al final.
- El botón de actualizar abre `update.sh`. El anterior buscaba un archivo que no existía.
- La ventana de contraseña ya no se cierra con error al entrar. Se abrían dos copias y una se cerraba.
- Se quitó `SUPER + T`, que necesitaba `wallust` y no funcionaba: los colores ya siguen al fondo (`SUPER + W`). También se quitaron tres scripts que nada usaba.
- El menú de ajustes (`SUPER + SHIFT + E`) trae 18 opciones que funcionan, en español e inglés. Se quitaron 14 que estaban rotas, no hacían nada o editaban los archivos que se reemplazan al actualizar (tus cambios van en `hypr/custom`), y se juntaron dos que abrían el mismo programa.
- Cuidado de la batería: sin cargador y con 20 % o menos, el escritorio pasa a Ligero, y al conectar el cargador vuelve todo (`alejo bateria apagar` lo desactiva). Antes, cada cambio en el porcentaje de batería volvía a poner el perfil de energía y deshacía el modo Ligero y el cuidado del calor.
- Al entrar a la sesión ya no corre el viejo script de claro/oscuro: reiniciaba la barra, las notificaciones y los menús, probaba temas de ventanas e iconos al azar y abría un segundo programa de fondos. Los colores ya salen del fondo.
- Se quitó lo que nada usaba: 8 scripts (Starship, Ghostty, fondo de SDDM y del bloqueo, unidades del clima, reloj 12/24 h, claro/oscuro), el atajo `SUPER + CTRL + G` de temas de Ghostty, las plantillas de `hypr/lua` y los archivos de módulos de la barra que ningún diseño carga.
- El menú de diseños de la barra (`SUPER + ALT + B`) ya no ofrece el archivo de módulos, que dejaba la barra vacía.
- Niveles de efectos: Ahorro, Equilibrado y Completo. El instalador elige uno según los núcleos y la memoria del equipo, y lo cambias en el panel o con `alejo efectos`. El cuidado del calor y de la batería siguen bajando los efectos desde cualquier nivel. Al actualizar lo elige una sola vez; después se queda el que tú elijas.
- El menú del Pomodoro ya no dice "Search Clipboard" arriba: ahora dice para qué es.
- Panel (`SUPER + X`): el reloj ya no queda aplastado bajo las estadísticas; el alto del panel sale de su contenido. Y si el ambiente, el calor o un atajo cambian algo con el panel abierto, se ve en unos segundos.

## Primera versión pública (2026-12-02)

- Colores según el fondo, panel, pantalla de bloqueo, aviso de calor y modo de trabajo pesado.
- Instalador que se adapta a cada PC.
- Mensajes principales en inglés y español.
- Basado en [Hyprland-Dots](https://github.com/LinuxBeginnings/Hyprland-Dots). Ver [CREDITS.md](CREDITS.md).

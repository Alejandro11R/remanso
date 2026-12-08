(() => {
  const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)], raiz = document.documentElement;
  const guarda = (k, v) => { try { localStorage.setItem(k, v); } catch (e) {} }, lee = k => { try { return localStorage.getItem(k); } catch (e) { return null; } };
  const quieto = matchMedia('(prefers-reduced-motion: reduce)').matches;

  // ---------- Textos en inglés (el español está en la página) ----------
  const EN = { skip: 'Skip to content', menu: 'Sections', n1: 'Screenshots', n2: 'Shortcuts', n3: 'Performance', n4: 'Install', t3d: 'Turn 3D on or off', h1: 'A Hyprland desktop that', h1b: 'changes with your wallpaper', nInc: 'Features',
    incT: 'What the desktop includes', incA: 'One color for everything', incAb: 'The bar, menus, terminal, folders, panel and lock screen follow your wallpaper. Try it here:', incB: 'Clipboard with images', incBb: 'Get back text and images you copied before.', incC: 'Window overview', incCb: 'See all your workspaces at once and jump to any of them.',
    inc1: 'Dropdown terminal', inc2: 'Quick notes', inc3: 'Pomodoro', inc4: 'Screen recorder', inc5: 'Copy text from the screen', inc6: 'Lock screen',
    sub: 'Colors come from your wallpaper and the desktop adapts to your computer: it picks an effects level, turns effects down when the PC gets hot and saves battery when needed. Used every day on a laptop with a Celeron N4020.', cta1: 'Install alejo dots', cta2: 'View the code', m1: 'CPU', m2: 'Memory', m3: 'Heat', pick: 'Pick a wallpaper',
    h2a: 'Screenshots of the real desktop', p2a: 'Taken on that same laptop. Press one to bring it forward.', a1: 'Desktop with terminals and the city wallpaper', a2: 'Panel with clock, weather and calendar', a3: 'Wallpaper picker', a4: 'Desktop on a vertical screen',
    zoom: 'Enlarge screenshot', previousShot: 'Previous screenshot', nextShot: 'Next screenshot', closeViewer: 'Close screenshot viewer',
    h2b: 'Keyboard shortcuts', p2b: 'Pick one to see its keys. You can also press its letter on your keyboard.', cores: '2 cores', h2c: 'Measured on a Celeron N4020', c1: 'of memory for the whole desktop, with two screens', c2: 'of one core, with windows open', c3: 'for heat and battery care', f6t: 'Three effects levels', f6: 'Saver, Balanced or Full. The installer picks one for your computer, and you can change it in the panel or with alejo effects.', req: 'Tested on Intel UHD Graphics 600 with 12 GB of RAM. Real memory (PSS) measured on the author\'s laptop; computers with less memory have not been tested yet.',
    f1t: 'A panel that really closes', f1: 'When you hide it, its program ends and frees the memory.', f3t: 'Heavy work mode', f3: 'Turns effects off with SUPER + F3. Try it: here it turns off the 3D on this page.', heavy: 'Try heavy work mode',
    f4t: 'Takes care of the heat', f4: 'At 88 °C for 2 minutes it turns off blur and shadows. They come back on their own when the PC cools down.', f5t: 'Takes care of the battery', f5: 'Unplugged, it uses Eco mode. At 20 % it switches to Light, and plugging in the charger brings everything back.',
    vivT: 'How it moves', vivP: 'Recorded on the same laptop with a 2-core Celeron, not sped up or edited.', vfondo: 'Pick a wallpaper and the bar, borders and menus take its colors', vventanas: 'Windows arrange themselves, no dragging', vestudio: 'Zen mode: the bar goes away, the window fills the screen and the Pomodoro shows up', vpanel: 'The panel: time, weather, calendar, system and modes',
    ambT: 'A desktop that adapts to what you do', ambP: 'Pick a mode in the panel (SUPER + X) or with the alejo command. Normal brings everything back as it was.', ambN: 'Normal', ambE: 'Study', ambNo: 'Night', ambL: 'Light', ambCmd: 'Example command',
    cmdCheckC: 'alejo check', cmdCheck: 'Says if something is wrong and how to fix it. The first thing to try.', cmdKeysC: 'alejo keys', cmdKeys: 'Shows the shortcuts you really have loaded.', cmdUpdateC: 'alejo update', cmdUpdate: 'Looks for a new version and asks before installing it.',
    navGuide: 'Guide', guideTitle: 'Quick guide', fullGuide: 'Read the full guide',
    tipWallpaper: 'Personalize your desktop', tipWallpaperBody: 'Press SUPER + W to pick a wallpaper. The desktop takes its colors from the image.', tryWallpaper: 'Try wallpapers',
    tipHeat: 'Find out why your laptop gets hot', tipHeatBody: 'Turn off effects with SUPER + F3. Check temperature and CPU history with',
    tipUpdate: 'Update and keep your changes', tipUpdatePreview: 'Preview the changes with', tipUpdateBody: 'If a file you edited also changed in alejo dots, the new version is saved beside it with the suffix',
    h2d: 'Install on Arch and CachyOS', requirement: 'Requires Hyprland 0.57 or later with Lua configuration. The automatic installer uses pacman and is designed for Arch Linux, CachyOS, and other Arch-based distributions.', p2d: 'The installer backs up your configuration, and the uninstaller restores that backup.', tab1: 'Install', tab2: 'Update', tab3: 'Uninstall', copy: 'Copy dry run',
    compatTitle: 'Is my system compatible?', compatDistro: 'Distribution', compatSelect: 'Choose your distribution', compatArch: 'Arch, CachyOS, and derivatives', compatDebian: 'Debian or Ubuntu', compatOther: 'Another distribution',
    compatVersion: 'Hyprland version', compatPaste: 'You can paste the output of', compatOptional: 'Leave this blank if Hyprland is not installed yet.', compatSubmit: 'Check compatibility', compatMore: 'Requirements for other distributions',
    otherTitle: 'Debian, Ubuntu, and other distributions', otherDistros: 'If your distribution has Hyprland 0.57 or later, you can use these dotfiles as a starting point for a manual setup. Dependencies and system integrations need adapting. alejo dots compatibility on these distributions still needs testing.',
    d1: 'Automatic tests for install, update and uninstall', d2: 'Adapts to your graphics, battery and screens', d3: 'Not tested on NVIDIA yet', l1: 'Report a problem', l2: 'Contribute', l3: 'Changelog', leg: 'GPL v3 license. Modified version of', cred: 'See the credits', fon: 'Fonts: JetBrains Mono and Cantarell (OFL).' };
  const ES = {}; $$('[data-t]').forEach(e => ES[e.dataset.t] = e.textContent); $$('[data-t-alt]').forEach(e => ES[e.dataset.tAlt] = e.alt); $$('[data-t-title]').forEach(e => ES[e.dataset.tTitle] = e.title);
  let idi = lee('idioma') || (/^es/i.test(navigator.language || '') ? 'es' : 'en');
  const L = (es, en) => idi === 'es' ? es : en, di = k => (idi === 'es' ? ES : EN)[k];

  // ---------- Navegación en pantallas pequeñas ----------
  const menu = $('#menu-secciones'), secciones = $('#secciones');
  const menuAbierto = () => menu.getAttribute('aria-expanded') === 'true';
  const ponMenu = abierto => menu.setAttribute('aria-expanded', abierto);
  menu.hidden = false;
  menu.addEventListener('click', () => ponMenu(!menuAbierto()));
  document.addEventListener('click', e => {
    if (menuAbierto() && !menu.contains(e.target) && (!secciones.contains(e.target) || e.target.closest('a'))) ponMenu(false);
  });
  document.addEventListener('keydown', e => {
    if (e.key === 'Escape' && menuAbierto() && menu.offsetWidth) {
      ponMenu(false);
      menu.focus();
    }
  });

  // ---------- Fondos ----------
  let tema = TEMAS[lee('tema')] ? lee('tema') : 'sunset', escena = null;
  const fondos = [$('.hero > .fijo'), $('#fondoMesa'), $('#fondo-prueba')];
  const muestras = [];
  for (const caja of $$('.muestras')) {
    for (const k of Object.keys(TEMAS)) {
      const b = document.createElement('button');
      b.type = 'button';
      b.innerHTML = `<img src="img/${k}-s.webp" alt="" width="96" height="54">`;
      b.dataset.k = k;
      b.onclick = () => ponTema(k, b);
      caja.append(b);
      muestras.push(b);
    }
  }
  function aplica(k) {
    tema = k; const t = TEMAS[k]; raiz.dataset.tema = k;
    for (const c of ['fondo', 'fondo2', 'fondo3', 'texto', 'texto2', 'acento', 'acento2', 'sobre']) raiz.style.setProperty('--' + c, t[c]);
    $('meta[name=theme-color]').content = t.fondo;
    fondos.forEach(img => img.src = `img/${k}.webp`);
    muestras.forEach(b => b.setAttribute('aria-pressed', b.dataset.k === k));
    muestras.filter(b => b.dataset.k === k).forEach(b => { const f = b.parentElement; if (f.scrollWidth > f.clientWidth) f.scrollLeft = b.offsetLeft - f.offsetLeft - (f.clientWidth - b.offsetWidth) / 2; });   // en celular, deja a la vista el elegido
    const ks = Object.keys(TEMAS), ini = Math.max(0, Math.min(ks.length - 5, ks.indexOf(k) - 2));   // de 5 en 5, con el elegido a la vista
    $$('.v-fondos img').forEach((im, j) => { const q = ks[ini + j], src = `img/${q}-s.webp`; if (im.getAttribute('src') !== src) im.src = src; im.classList.toggle('on', q === k); });
    escena && escena.theme(t.sky);
  }
  function ponTema(k, b) {
    if (k === tema) return; guarda('tema', k);
    if (b.closest('.hero') && document.startViewTransition && !quieto && tresD && innerWidth > 700) { const r = b.getBoundingClientRect(); raiz.style.setProperty('--x', r.left + r.width / 2 + 'px'); raiz.style.setProperty('--y', r.top + r.height / 2 + 'px'); document.startViewTransition(() => aplica(k)); }
    else aplica(k);
  }

  // ---------- 3D ----------
  let tresD = lee('3d') !== '0', aLaVista = true;
  try { escena = new Escena($('#paisaje'), TEMAS[tema].sky); } catch (e) { $('#paisaje').hidden = true; $('#paisaje').style.display = 'none'; }
  const anima = () => { if (!escena) return; (tresD && aLaVista && !document.hidden && !quieto) ? escena.start() : escena.stop(); };
  function pon3d(v, g = true) { tresD = v; raiz.classList.toggle('plano', !v); $('#b3d').setAttribute('aria-pressed', v); $('#pesado').setAttribute('aria-pressed', !v); $('#pesado span').textContent = v ? di('heavy') : L('Volver a encender el 3D', 'Turn 3D back on'); if (g) guarda('3d', v ? '1' : '0'); if (v && escena) { escena.resize(); } anima(); ponVideos(); }
  if (escena) escena.onGiveUp = () => { $('#aviso').textContent = L('El paisaje se detuvo para no exigirle a tu equipo.', 'The landscape stopped to go easy on your computer.'); };
  $('#b3d').onclick = () => pon3d(!tresD); $('#pesado').onclick = () => pon3d(!tresD);
  new IntersectionObserver(e => { aLaVista = e[0].intersectionRatio > .1; anima(); }, { threshold: [0, .1, .2] }).observe($('.hero')); document.addEventListener('visibilitychange', anima);
  let rz; addEventListener('resize', () => { clearTimeout(rz); rz = setTimeout(() => escena && escena.resize(), 150); });

  // Mouse: inclina las capas. Solo se actualiza una vez por cuadro y solo donde hay ratón.
  if (matchMedia('(hover: hover)').matches && !quieto) { let p = false, x = 0, y = 0; addEventListener('pointermove', e => { x = e.clientX / innerWidth * 2 - 1; y = e.clientY / innerHeight * 2 - 1; if (p || !tresD) return; p = true; requestAnimationFrame(() => { p = false; raiz.style.setProperty('--mx', x.toFixed(2)); raiz.style.setProperty('--my', y.toFixed(2)); escena && escena.pointer(x, y); }); }, { passive: true }); }
  // Al bajar, las capas se juntan y queda el escritorio armado
  { let p = false; addEventListener('scroll', () => { if (p) return; p = true; requestAnimationFrame(() => { p = false; const v = Math.min(1, Math.max(0, scrollY / (innerHeight * .55))); if (tresD && !quieto && (scrollY < innerHeight || raiz.style.getPropertyValue('--sc') !== '1')) $('#mesa').style.setProperty('--sc', v.toFixed(2)); }); }, { passive: true }); }

  // ---------- Capturas ----------
  const fotos = $$('#carrusel button');
  let fotoActiva = 1;
  function frente(n) {
    fotoActiva = n;
    fotos.forEach((f, i) => {
      let d = i - n;
      if (d > 2) d -= fotos.length;
      if (d < -1) d += fotos.length;
      f.style.setProperty('--d', d);
      f.classList.toggle('on', d === 0);
      f.setAttribute('aria-pressed', d === 0);
    });
  }
  fotos.forEach((f, i) => f.onclick = () => frente(fotoActiva === i ? (i + 1) % fotos.length : i));
  frente(fotoActiva);

  const ampliar = $('#ampliar'), visor = $('#visor'), visorImagen = $('#visor-imagen');
  let fotoAmpliada = fotoActiva;
  function ampliaFoto(n) {
    fotoAmpliada = n;
    const foto = $('img', fotos[n]);
    visorImagen.src = foto.src;
    visorImagen.alt = foto.alt;
    $('#visor-titulo').textContent = foto.alt;
  }
  function recorreFotos(direccion) {
    ampliaFoto((fotoAmpliada + direccion + fotos.length) % fotos.length);
    if (tresD && !matchMedia('(prefers-reduced-motion: reduce)').matches) {
      visorImagen.getAnimations().forEach(animacion => animacion.cancel());
      visorImagen.animate([{ opacity: .7 }, { opacity: 1 }], { duration: 150, easing: 'ease-out' });
    }
  }
  if (typeof visor.showModal === 'function') {
    ampliar.hidden = false;
    ampliar.addEventListener('click', () => { ampliaFoto(fotoActiva); visor.showModal(); });
    $('#captura-anterior').addEventListener('click', () => recorreFotos(-1));
    $('#captura-siguiente').addEventListener('click', () => recorreFotos(1));
    $('#cerrar-visor').addEventListener('click', () => visor.close());
    visor.addEventListener('keydown', e => {
      const direccion = { ArrowLeft: -1, ArrowRight: 1 }[e.key];
      if (!direccion) return;
      e.preventDefault();
      recorreFotos(direccion);
    });
    visor.addEventListener('close', () => {
      frente(fotoAmpliada);
      ampliar.focus({ preventScroll: true });
    });
  }

  // ---------- Atajos ----------
  const AT = [[['super', 'w'], 'Elegir fondo', 'Pick a wallpaper'], [['super', 'x'], 'Abrir el panel', 'Open the panel'], [['super', 'a'], 'Ver ventanas y espacios', 'Windows and workspaces'], [['super', 'space'], 'Buscar aplicaciones', 'Search apps'], [['super', 'enter'], 'Abrir la terminal', 'Open the terminal'], [['super', 'y'], 'Ver un archivo sin abrirlo', 'Preview a file'], [['super', 'alt', 'v'], 'Portapapeles con imágenes', 'Clipboard with images'], [['super', 'f3'], 'Modo de trabajo pesado', 'Heavy work mode'], [['ctrl', 'alt', 'l'], 'Bloquear la pantalla', 'Lock the screen'], [['super', 'h'], 'Ver todos los atajos', 'See all shortcuts']];
  const FILAS = ['esc f1 f2 f3 f4 f5 f6 f7 f8 f9 f10 f11 f12', '` 1 2 3 4 5 6 7 8 9 0 - = back:2', 'tab:1.5 q w e r t y u i o p [ ] \\:1.5', 'caps:1.8 a s d f g h j k l ; \' enter:2.2', 'shift:2.3 z x c v b n m , . / shift2:2.7', 'ctrl:1.4 super:1.4 alt:1.4 space:6 alt2:1.4 fn:1.2 ctrl2:1.4'];
  const NOM = { back: '←', super: 'SUPER', alt2: 'alt', ctrl2: 'ctrl', shift2: 'shift', space: '', enter: '↵' };
  for (const f of FILAS) { const d = document.createElement('div'); d.className = 'fila'; for (const q of f.split(' ')) { const [k, w] = q.length > 1 ? q.split(':') : [q]; const s = document.createElement('span'); s.className = 'tecla'; s.dataset.k = k; if (w) s.style.setProperty('--w', w); s.textContent = k in NOM ? NOM[k] : k; d.append(s); } $('#teclado').append(d); }
  let atajo = 0; const lista = $('#lista');
  AT.forEach(([k], i) => { const b = document.createElement('button'); b.innerHTML = '<span></span><span class="ks"></span>'; $('.ks', b).innerHTML = k.map(x => `<kbd>${{ space: L('Espacio', 'Space'), enter: 'Enter', super: 'SUPER' }[x] || x.toUpperCase()}</kbd>`).join(''); b.onclick = () => ponAtajo(i); lista.append(b); });
  function ponAtajo(i) { atajo = i; $$('button', lista).forEach((b, j) => b.setAttribute('aria-pressed', i === j)); $$('.tecla').forEach(t => t.classList.toggle('on', AT[i][0].includes(t.dataset.k))); }
  addEventListener('keydown', e => { if (e.ctrlKey || e.altKey || e.metaKey || e.key.length > 2 || /INPUT|TEXTAREA/.test(document.activeElement.tagName)) return; const r = $('#atajos').getBoundingClientRect(); if (r.bottom < 0 || r.top > innerHeight) return; const k = e.key.toLowerCase(), i = AT.findIndex(a => a[0][a[0].length - 1] === k); if (i >= 0) ponAtajo(i); });

  // ---------- Guía rápida ----------
  const probarFondos = $('#probar-fondos'), guiaCompleta = $('#guia-completa');
  const guiaEs = guiaCompleta.getAttribute('href');
  function abrePruebaFondos() {
    ponAtajo(0);
    $('#prueba-fondos').hidden = false;
  }
  probarFondos.hidden = false;
  probarFondos.addEventListener('click', abrePruebaFondos);
  if (location.hash === probarFondos.getAttribute('href')) abrePruebaFondos();

  // ---------- Comprobación antes de instalar ----------
  const compatForm = $('#compat-form'), compatDistro = $('#compat-distro'), compatVersion = $('#compat-version');
  const compatResultado = $('#compat-resultado'), compatOtras = $('#compat-otras');
  const COMPAT = {
    arch: ['Tu versión cumple el requisito. Puedes empezar por la simulación de instalación que aparece debajo.', 'Your version meets the requirement. Start with the installation dry run below.'],
    manual: ['Tu versión cumple el requisito. En esta distro hay que adaptar las dependencias y probar la configuración de forma manual.', 'Your version meets the requirement. On this distribution, dependencies need adapting and the configuration needs manual testing.'],
    actualizar: ['Actualiza Hyprland a 0.57 o superior antes de aplicar los dotfiles.', 'Update Hyprland to 0.57 or later before applying the dotfiles.'],
    preliminar: ['Es una versión preliminar. Para confirmar el requisito, comprueba una versión estable de Hyprland 0.57 o superior.', 'This is a pre-release. To confirm the requirement, check a stable release of Hyprland 0.57 or later.'],
    sinVersionArch: ['Comprueba que tu distro ofrezca Hyprland 0.57 o superior. La simulación de abajo muestra los paquetes que instalaría.', 'Check that your distribution offers Hyprland 0.57 or later. The dry run below shows which packages would be installed.'],
    sinVersionManual: ['Comprueba que puedas instalar Hyprland 0.57 o superior en tu distro. Consulta los requisitos para una adaptación manual.', 'Check that you can install Hyprland 0.57 or later on your distribution. See the requirements for adapting the configuration manually.'],
    formato: ['Escribe una versión como 0.57.2 o pega la salida de Hyprland --version.', 'Enter a version such as 0.57.2 or paste the output of Hyprland --version.'],
  };
  let estadoCompat = '';
  function revisaCompat(distro, texto) {
    const salida = texto.trim();
    const usaArch = distro === 'arch';
    if (!salida) return usaArch ? 'sinVersionArch' : 'sinVersionManual';
    const version = salida.match(/^(?:hyprland\s+(?:version\s+)?)?v?(\d+)\.(\d+)(?:\.\d+)?(?:-([\da-z.-]+))?(?=$|[\s+])/i);
    if (!version) return 'formato';
    const [, mayor, menor, sufijo = ''] = version;
    if (Number(mayor) === 0 && Number(menor) < 57) return 'actualizar';
    if (/^(alpha|beta|dev|nightly|pre|rc)/i.test(sufijo)) return 'preliminar';
    return usaArch ? 'arch' : 'manual';
  }
  function muestraCompat() {
    const mensaje = COMPAT[estadoCompat];
    compatResultado.textContent = mensaje ? L(...mensaje) : '';
    compatVersion.setAttribute('aria-invalid', estadoCompat === 'formato');
    compatOtras.hidden = !['manual', 'sinVersionManual'].includes(estadoCompat);
  }
  $('#comprobar-compat').hidden = false;
  compatForm.addEventListener('submit', e => {
    e.preventDefault();
    estadoCompat = revisaCompat(compatDistro.value, compatVersion.value);
    muestraCompat();
  });
  compatForm.addEventListener('input', () => {
    estadoCompat = '';
    muestraCompat();
  });

  // ---------- Instalación ----------
  const CMD = { i: [['git clone https://github.com/Alejandro11R/alejodots.git ~/alejoDots &&'], ['cd ~/alejoDots &&'], ['./install.sh --dry-run', 'muestra qué haría, sin cambiar nada', 'shows what it would do, changes nothing'], ['./install.sh']], u: [['cd ~/alejoDots &&'], ['./update.sh --dry-run', 'muestra qué hay de nuevo', 'shows what is new'], ['./update.sh']], d: [['cd ~/alejoDots &&'], ['./uninstall.sh --dry-run', 'muestra qué haría', 'shows what it would do'], ['./uninstall.sh']] };
  let pest = 'i'; const tabs = $$('[role=tab]');
  function ponCmd(k) { pest = k; tabs.forEach(t => { const s = t.dataset.cmd === k; t.setAttribute('aria-selected', s); t.tabIndex = s ? 0 : -1; if (s) $('#cmd').setAttribute('aria-labelledby', t.id); }); $('#cmd').innerHTML = CMD[k].map(([c, es, en]) => `<b>❯</b> ${c.replace(/&/g, '&amp;')}` + (es ? `  <i># ${L(es, en)}</i>` : '')).join('\n'); }
  tabs.forEach((t, i) => { t.onclick = () => ponCmd(t.dataset.cmd); t.onkeydown = e => { const n = { ArrowRight: 1, ArrowLeft: -1 }[e.key]; if (n) { const o = tabs[(i + n + tabs.length) % tabs.length]; o.focus(); ponCmd(o.dataset.cmd); } }; });
  $('#copiar').onclick = async () => { let ok = true; try { await navigator.clipboard.writeText(CMD[pest].map(c => c[0]).slice(0, -1).join('\n')); } catch (e) { ok = false; } const m = ok ? L('Simulación copiada', 'Dry run copied') : L('No se pudo copiar', 'Could not copy'); $('#copiar').textContent = m; $('#aviso').textContent = m; setTimeout(() => $('#copiar').textContent = di('copy'), 1800); };

  // ---------- Dibujos de la guía ----------
  // Sin movimiento o sin 3D quedan terminados desde el principio.
  { const tips = $('.tips'); if (tips && !quieto && tresD && 'IntersectionObserver' in window) { tips.classList.add('anima-dib'); const o = new IntersectionObserver(e => { if (e.some(x => x.isIntersecting)) { tips.classList.add('se-ve'); o.disconnect(); } }, { threshold: .25 }); o.observe(tips); } }

  // ---------- Ambientes: lo mismo que hace «alejo ambiente» en el escritorio ----------
  const AMB = {
    normal: ['Normal', 'Normal', 'Todo como siempre: efectos, brillo y perfil de energía.', 'Everything as usual: effects, brightness and power profile.', 'normal', 'normal'],
    estudio: ['Estudio', 'Study', 'Abre el espacio 3, esconde la barra, silencia los avisos, pone luz cálida y la ventana a pantalla completa, y arranca un Pomodoro.', 'Opens workspace 3, hides the bar, silences notifications, turns on warm light, makes the window fullscreen and starts a Pomodoro.', 'estudio', 'study'],
    noche: ['Noche', 'Night', 'Enciende la luz cálida y baja el brillo al 40 %. Al volver a Normal, el brillo regresa como estaba.', 'Turns on warm light and lowers the brightness to 40 %. Back in Normal, the brightness returns to where it was.', 'noche', 'night'],
    ligero: ['Ligero', 'Light', 'Quita el desenfoque, las sombras y las animaciones, y pone el modo Eco. Ideal con poca batería o mucho calor.', 'Turns off blur, shadows and animations, and switches to Eco mode. Good for low battery or a hot PC.', 'ligero', 'light'] };
  let amb = 'normal';
  const escenaAmb = $('#amb-escena'), botonesAmb = $$('.amb-botones button');
  function ponAmb(k) {
    amb = k; const a = AMB[k]; escenaAmb.dataset.amb = k;
    botonesAmb.forEach(b => b.setAttribute('aria-pressed', b.dataset.amb === k));
    $('#amb-nombre').textContent = L(a[0], a[1]); $('#amb-texto').textContent = L(a[2], a[3]);
    $('#amb-cmd').textContent = L('alejo ambiente ', 'alejo mode ') + L(a[4], a[5]); $('#amb-sale').textContent = L('Ambiente: ', 'Mode: ') + L(a[0], a[1]);
  }
  botonesAmb.forEach(b => b.addEventListener('click', () => ponAmb(b.dataset.amb)));

  // ---------- Hora e idioma ----------
  function hora() { const d = new Date(), l = idi === 'es' ? 'es-CO' : 'en-US'; const h = d.toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit' }); $('#hora').textContent = h.replace(/ .*/, ''); $('#hora2').textContent = h; $('#fecha').textContent = d.toLocaleDateString(l, { weekday: 'long', day: 'numeric', month: 'long' }); }
  // Videos: se reproducen solo a la vista; con menos movimiento o sin 3D quedan quietos con controles
  function ponVideos() { const libre = tresD && !quieto; $$('.videos video').forEach(v => { v.controls = !libre; if (!libre || !v.aLaVista || document.hidden) v.pause(); else v.play().catch(() => {}); }); }
  if ('IntersectionObserver' in window) { const ov = new IntersectionObserver(es => { es.forEach(e => e.target.aLaVista = e.isIntersecting); ponVideos(); }, { threshold: .35 }); $$('.videos video').forEach(v => ov.observe(v)); document.addEventListener('visibilitychange', ponVideos); }
  function ponIdioma() {
    raiz.lang = idi; $$('[data-t]').forEach(e => e.textContent = di(e.dataset.t)); $$('[data-t-alt]').forEach(e => e.alt = di(e.dataset.tAlt)); $$('[data-t-title]').forEach(e => e.title = di(e.dataset.tTitle)); $$('[data-t-label]').forEach(e => e.setAttribute('aria-label', di(e.dataset.tLabel)));
    $('#bidi span').textContent = L('EN', 'ES'); $('#bidi').setAttribute('aria-label', L('Switch to English', 'Cambiar a español')); $$('button', lista).forEach((b, i) => $('span', b).textContent = L(AT[i][1], AT[i][2]));
    muestras.forEach(b => b.setAttribute('aria-label', TEMAS[b.dataset.k][idi]));
    guiaCompleta.href = L(guiaEs, guiaCompleta.dataset.hrefEn);
    muestraCompat();
    document.title = L('alejo dots: escritorio Hyprland que se adapta a tu equipo', 'alejo dots: a Hyprland desktop that adapts to your computer'); ponCmd(pest); ponAmb(amb); hora(); pon3d(tresD, false);
  }
  $('#bidi').onclick = () => { idi = L('en', 'es'); guarda('idioma', idi); ponIdioma(); };
  aplica(tema); ponAtajo(0); ponIdioma(); setInterval(hora, 20000);
  window.__escena = escena;
})();

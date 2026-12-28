/* Remanso — la portada. La niebla la abre y la cierra el CSS; aquí solo van la hora y lo que se mueve al bajar. */
(() => {
  'use strict';

  const lang = document.documentElement.lang === 'en' ? 'en' : 'es';
  // Las pantallas se esconden para aparecer solo si este archivo corrió (sin él, todo queda a la vista)
  if (!window.matchMedia('(prefers-reduced-motion: reduce)').matches && 'IntersectionObserver' in window) document.documentElement.classList.add('revela');
  const DIAS = {
    es: ['domingo', 'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado'],
    en: ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday']
  };
  const MESES = {
    es: ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'],
    en: ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December']
  };

  // Como la pantalla de bloqueo: `date +%-I:%M` y lockscreen-info.sh date
  const hora = d => `${d.getHours() % 12 || 12}:${String(d.getMinutes()).padStart(2, '0')}`;
  const fecha = (d, l = lang) => l === 'en'
    ? `${DIAS.en[d.getDay()]}, ${MESES.en[d.getMonth()]} ${d.getDate()}`
    : `${DIAS.es[d.getDay()]}, ${d.getDate()} de ${MESES.es[d.getMonth()]}`;

  const llegada = document.getElementById('llegada');
  window.Portada = { hora, fecha, mundo: llegada ? llegada.dataset.mundo : '' };

  // ------------------------------------------------------------ El color del mundo baja por toda la portada
  // Las variables --m-* salen de la paleta real del mundo (la misma que usa el escritorio)
  const raiz = document.documentElement;
  const SILUETAS = { '07-sea': 'olas', '02-night': 'olas', '03-forest': 'pinos', '08-pines': 'pinos', '09-mountains': 'pinos',
    '01-sunset': 'lomas', '04-lavender': 'lomas', '05-sand': 'lomas', '06-city': 'lomas',
    '10-rain': 'olas', '11-eclipse': 'pinos' };
  let MUNDOS = {};
  try { MUNDOS = JSON.parse(document.getElementById('mundos').textContent); } catch (_) {}
  let alMundo = () => {};   // la demo de Pruébalo aquí se repinta cuando cambia el mundo
  function ponMundo(id) {
    const P = window.REMANSO_PALETAS && window.REMANSO_PALETAS[id];
    if (!P) return false;
    const d = P.dark;
    for (const [v, k] of [['fondo', 'fondo'], ['fondo2', 'fondo2'], ['acento', 'acento'], ['texto', 'texto'], ['tenue', 'tenue']]) raiz.style.setProperty('--m-' + v, d[k]);
    const tc = document.querySelector('meta[name="theme-color"]'); if (tc) tc.content = d.fondo;
    raiz.dataset.mundo = id; window.Portada.mundo = id;
    raiz.dataset.silueta = SILUETAS[id] || 'lomas';
    raiz.style.setProperty('--m-imagen', `url(/remanso/img/fondos/${id}-1600.webp)`);
    // El inicio también: su imagen y su frase
    if (llegada && llegada.dataset.mundo !== id) {
      llegada.dataset.mundo = id;
      const f = llegada.querySelector('img.llegada__fondo'), b = 'img/fondos/' + id;
      if (f) { f.srcset = `${b}-480.webp 480w, ${b}.webp 960w, ${b}-1600.webp 1600w`; f.src = `${b}-1600.webp`; }
      const fr = llegada.querySelector('.llegada__frase');
      if (fr && MUNDOS[id]) fr.textContent = MUNDOS[id].frase;
    }
    alMundo();
    return true;
  }
  window.Portada.ponMundo = ponMundo;
  ponMundo(window.Portada.mundo);

  try { sessionStorage.setItem('niebla-vista', '1'); } catch (_) { /* sin almacenamiento la niebla se abre cada vez */ }

  // ------------------------------------------------------------ La hora, alineada al minuto
  const elHora = document.querySelector('.llegada__hora .hora');
  const elFecha = document.querySelector('.llegada__hora .fecha');
  function ponHora() {
    const d = new Date();
    if (elHora) { elHora.textContent = hora(d); elHora.dateTime = d.toISOString(); }
    if (elFecha) elFecha.textContent = fecha(d);
    setTimeout(ponHora, 60000 - (d.getSeconds() * 1000 + d.getMilliseconds()) + 50);
  }
  ponHora();

  // ------------------------------------------------------------ La última actualización, dicha como se dice: hoy, ayer, hace 5 días
  // Fuera de 0 a 30 días (o con el reloj mal puesto) queda la fecha escrita por genera.py
  const haceCuanto = (iso, hoy, l) => {
    const [a, m, d] = String(iso).split('-').map(Number);
    if (!a || !m || !d) return null;
    const dias = Math.round((Date.UTC(hoy.getFullYear(), hoy.getMonth(), hoy.getDate()) - Date.UTC(a, m - 1, d)) / 864e5);
    if (!(dias >= 0 && dias <= 30)) return null;
    if (dias === 0) return l === 'en' ? 'today' : 'hoy';
    if (dias === 1) return l === 'en' ? 'yesterday' : 'ayer';
    return l === 'en' ? `${dias} days ago` : `hace ${dias} días`;
  };
  window.Portada.haceCuanto = haceCuanto;
  const actualizado = document.querySelector('#confianza time');
  if (actualizado) { const t = haceCuanto(actualizado.dateTime, new Date(), lang); if (t) actualizado.textContent = t; }

  const quieto = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const hayIO = 'IntersectionObserver' in window;

  // ------------------------------------------------------------ Cada pantalla aparece una vez
  const pantallas = document.querySelectorAll('.pantalla, .final, .confianza');
  if (hayIO && !quieto) {
    const io = new IntersectionObserver(es => es.forEach(e => {
      if (e.isIntersecting) { e.target.classList.add('vista'); io.unobserve(e.target); }
    }), { threshold: 0.12 });
    pantallas.forEach(s => io.observe(s));
  } else pantallas.forEach(s => s.classList.add('vista'));

  // ------------------------------------------------------------ Las capturas: un recuadro señala, una vez, lo que dice el texto
  if (hayIO && !quieto) document.querySelectorAll('figure[data-resalta]').forEach(f => {
    const sec = f.closest('.pantalla'), [x, y, w, h] = f.dataset.resalta.split(',').map(Number);
    if (!sec || [x, y, w, h].some(n => !Number.isFinite(n))) return;
    const pon = () => setTimeout(() => {
      const s = document.createElement('span');
      s.className = y === 0 ? 'resalta resalta--arriba' : 'resalta'; s.setAttribute('aria-hidden', 'true');
      Object.assign(s.style, { left: `${x}%`, top: `${y}%`, width: `${w}%`, height: `${h}%` });
      s.addEventListener('animationend', () => s.remove(), { once: true });
      f.append(s);
    }, 900);
    if (sec.classList.contains('vista')) pon();
    else new MutationObserver((_, o) => { if (sec.classList.contains('vista')) { o.disconnect(); pon(); } }).observe(sec, { attributes: true, attributeFilter: ['class'] });
  });

  // ------------------------------------------------------------ … y se inclinan un poco siguiendo el mouse (solo con mouse de verdad)
  // html.inclina pone la perspectiva en el CSS: sin mouse (celulares) o con movimiento reducido no se crean esas capas
  const inclina = !quieto && window.matchMedia('(hover: hover) and (pointer: fine)').matches;
  if (inclina) document.documentElement.classList.add('inclina');
  if (inclina) document.querySelectorAll('.captura').forEach(f => {
    if (!f.querySelector('img')) return;
    const quita = () => { f.style.setProperty('--rx', '0deg'); f.style.setProperty('--ry', '0deg'); };
    // Eventos de puntero, solo del mouse: en laptops táctiles un dedo también genera eventos de mouse y la dejaba torcida
    f.addEventListener('pointermove', e => {
      if (e.pointerType !== 'mouse') return;
      const b = f.getBoundingClientRect(), px = (e.clientX - b.left) / b.width - .5, py = (e.clientY - b.top) / b.height - .5;
      f.style.setProperty('--ry', `${(Math.max(-.5, Math.min(.5, px)) * 12).toFixed(2)}deg`);
      f.style.setProperty('--rx', `${(Math.max(-.5, Math.min(.5, py)) * -10).toFixed(2)}deg`);
    });
    f.addEventListener('pointerleave', quita);
    f.addEventListener('pointerdown', e => { if (e.pointerType !== 'mouse') quita(); });
  });

  // ------------------------------------------------------------ Pruébalo aquí: las teclas de Remanso en un escritorio pequeño
  const PALETAS_FIJAS = {
    nocturno: {
      dark: { fondo: '#090b10', fondo2: '#11141c', fondo3: '#1c202d', texto: '#e5e8f0', texto2: '#9ca4b8', tenue: '#5b6275', acento: '#aeb9d6', acento2: '#c79db0', sobre_acento: '#090b10', c1: '#e88b9c', c2: '#92c9a0', c3: '#e2bd86', c4: '#aeb9d6', c5: '#c79db0', c6: '#8aa8b8' },
      light: { fondo: '#f3f4f8', fondo2: '#e6e9f0', fondo3: '#d5dae6', texto: '#151824', texto2: '#4b5166', tenue: '#7d8499', acento: '#46547a', acento2: '#7c4c63', sobre_acento: '#f7f8fb', c1: '#b6384e', c2: '#2f6f44', c3: '#8f6218', c4: '#46547a', c5: '#7c4c63', c6: '#366875' }
    },
    catppuccin: {
      dark: { fondo: '#1e1e2e', fondo2: '#28283d', fondo3: '#3b3d54', texto: '#cdd6f4', texto2: '#a6adc8', tenue: '#6c7086', acento: '#cba6f7', acento2: '#89b4fa', sobre_acento: '#1e1e2e', c1: '#f38ba8', c2: '#a6e3a1', c3: '#f9e2af', c4: '#cba6f7', c5: '#89b4fa', c6: '#94e2d5' },
      light: { fondo: '#eff1f5', fondo2: '#e6e9ef', fondo3: '#ccd0da', texto: '#4c4f69', texto2: '#5c5f77', tenue: '#8c8fa1', acento: '#8839ef', acento2: '#1e66f5', sobre_acento: '#eff1f5', c1: '#d20f39', c2: '#40a02b', c3: '#df8e1d', c4: '#8839ef', c5: '#1e66f5', c6: '#179299' }
    },
    nord: {
      dark: { fondo: '#242933', fondo2: '#2e3440', fondo3: '#3b4252', texto: '#eceff4', texto2: '#d8dee9', tenue: '#7b88a1', acento: '#88c0d0', acento2: '#81a1c1', sobre_acento: '#242933', c1: '#bf616a', c2: '#a3be8c', c3: '#ebcb8b', c4: '#88c0d0', c5: '#81a1c1', c6: '#8fbcbb' },
      light: { fondo: '#f4f6fa', fondo2: '#e5e9f0', fondo3: '#d8dee9', texto: '#2e3440', texto2: '#4c566a', tenue: '#7b88a1', acento: '#5e81ac', acento2: '#4c6a92', sobre_acento: '#f4f6fa', c1: '#bf616a', c2: '#5f8545', c3: '#b5852f', c4: '#5e81ac', c5: '#4c6a92', c6: '#3f7c82' }
    },
    tokyo: {
      dark: { fondo: '#1a1b26', fondo2: '#24283b', fondo3: '#343b58', texto: '#c0caf5', texto2: '#9aa5ce', tenue: '#565f89', acento: '#7aa2f7', acento2: '#bb9af7', sobre_acento: '#1a1b26', c1: '#f7768e', c2: '#9ece6a', c3: '#e0af68', c4: '#7aa2f7', c5: '#bb9af7', c6: '#7dcfff' },
      light: { fondo: '#e6e7ed', fondo2: '#d5d6db', fondo3: '#c4c6cf', texto: '#343b58', texto2: '#4c505e', tenue: '#737aa2', acento: '#34548a', acento2: '#5a4a78', sobre_acento: '#e6e7ed', c1: '#8c4351', c2: '#485e30', c3: '#8f5e15', c4: '#34548a', c5: '#5a4a78', c6: '#166775' }
    },
    gruvbox: {
      dark: { fondo: '#1d2021', fondo2: '#282828', fondo3: '#3c3836', texto: '#ebdbb2', texto2: '#d5c4a1', tenue: '#928374', acento: '#fabd2f', acento2: '#fe8019', sobre_acento: '#1d2021', c1: '#fb4934', c2: '#b8bb26', c3: '#fabd2f', c4: '#83a598', c5: '#d3869b', c6: '#fe8019' },
      light: { fondo: '#fbf1c7', fondo2: '#ebdbb2', fondo3: '#d5c4a1', texto: '#3c3836', texto2: '#504945', tenue: '#7c6f64', acento: '#b57614', acento2: '#af3a03', sobre_acento: '#fbf1c7', c1: '#9d0006', c2: '#79740e', c3: '#b57614', c4: '#076678', c5: '#8f3f71', c6: '#af3a03' }
    },
    everforest: {
      dark: { fondo: '#232a2e', fondo2: '#2d353b', fondo3: '#3d484d', texto: '#d3c6aa', texto2: '#a7c080', tenue: '#7a8478', acento: '#a7c080', acento2: '#7fbbb3', sobre_acento: '#232a2e', c1: '#e67e80', c2: '#a7c080', c3: '#dbbc7f', c4: '#7fbbb3', c5: '#d699b6', c6: '#83c092' },
      light: { fondo: '#fdf6e3', fondo2: '#f4f0d9', fondo3: '#e6e2cc', texto: '#4b565c', texto2: '#5c6a72', tenue: '#829181', acento: '#5a8030', acento2: '#3a94c5', sobre_acento: '#fdf6e3', c1: '#c43e41', c2: '#5a8030', c3: '#b57d15', c4: '#3a94c5', c5: '#8f4f73', c6: '#35a77c' }
    },
    'rose-pine': {
      dark: { fondo: '#191724', fondo2: '#1f1d2e', fondo3: '#312e47', texto: '#e0def4', texto2: '#c4a7e7', tenue: '#6e6a86', acento: '#ebbcba', acento2: '#9ccfd8', sobre_acento: '#191724', c1: '#eb6f92', c2: '#9ccfd8', c3: '#f6c177', c4: '#ebbcba', c5: '#c4a7e7', c6: '#31748f' },
      light: { fondo: '#faf4ed', fondo2: '#f2e9e1', fondo3: '#dfdad9', texto: '#575279', texto2: '#797593', tenue: '#9893a5', acento: '#b4637a', acento2: '#56949f', sobre_acento: '#faf4ed', c1: '#b4637a', c2: '#286983', c3: '#c47d1e', c4: '#b4637a', c5: '#907aa9', c6: '#56949f' }
    }
  };
  const demo = document.querySelector('[data-demo]');
  const PAL = window.REMANSO_PALETAS;
  if (demo && PAL) {
    const $ = s => demo.querySelector(s);
    const pantalla = $('.demo__pantalla'), img = $('.demo__fondo'), elige = $('.demo__elige'), ventanas = $('.demo__ventanas'), panel = $('.demo__panel'), bloqueo = $('.demo__bloqueo');
    const islaDin = $('.demo__isla-din'), islaCentro = $('.demo__isla--centro') || $('.demo__barra .demo__isla:first-child');
    const lugarNombre = $('.demo__lugar-nombre'), lugarFrase = $('.demo__lugar-frase');
    const aviso = document.getElementById('prueba-aviso'), plantilla = document.getElementById('prueba-ventanas');
    const botones = demo.querySelectorAll('button[data-fondo]'), modo = $('button[data-modo]');
    const palBtns = demo.querySelectorAll('button[data-paleta]'), estBtns = demo.querySelectorAll('button[data-estilo-isla]');
    const AVISO = {
      es: { w: ['Fondos abiertos', 'Fondos cerrados'], x: ['Panel abierto', 'Panel cerrado'], l: ['Bloqueado', 'Desbloqueado'],
        t: n => `Terminal ${n} de 3`, t0: 'Terminales cerradas', esc: 'Todo cerrado', modo: ['Modo claro', 'Modo oscuro'], musica: 'Marea lenta · Remanso',
        isla: ['Isla abierta', 'Isla cerrada'], tabs: ['Ahora', 'Bandeja', 'Control', 'Calendario'],
        shelf: ['https://github.com/Alejandro11R/remanso', 'remanso revisar', 'paleta.json'], cal: 'Hoy',
        estilos: [['notch', 'Notch'], ['vidrio', 'Vidrio'], ['pildora', 'Píldora']],
        lyric: '«Quietud en la marea, luz sobre el cristal…»', copiado: '✓ Copiado' },
      en: { w: ['Wallpapers open', 'Wallpapers closed'], x: ['Panel open', 'Panel closed'], l: ['Locked', 'Unlocked'],
        t: n => `Terminal ${n} of 3`, t0: 'Terminals closed', esc: 'Everything closed', modo: ['Light mode', 'Dark mode'], musica: 'Slow tide · Remanso',
        isla: ['Island open', 'Island closed'], tabs: ['Now', 'Shelf', 'Control', 'Calendar'],
        shelf: ['https://github.com/Alejandro11R/remanso', 'remanso check', 'palette.json'], cal: 'Today',
        estilos: [['notch', 'Notch'], ['vidrio', 'Glass'], ['pildora', 'Pill']],
        lyric: '“Stillness on the tide, light across the glass…”', copiado: '✓ Copied' }
    }[lang];
    let claro = false, cierraElige = 0, sonando = true, islaTab = 0, paletaFija = 'fondo', estiloIsla = 'notch', letrasOn = false, copiadoIdx = -1, copiadoT = 0;
    const mixer = [{ app: 'Firefox', vol: 78, mute: false }, { app: 'Spotify', vol: 65, mute: false }];
    const pintaIsla = () => {
      if (!islaDin) return;
      const tabs = AVISO.tabs.map((lbl, idx) => `<button type="button" class="di-tab${islaTab === idx ? ' on' : ''}" data-ditab="${idx}">${lbl}</button>`).join('');
      let body = '';
      if (islaTab === 0) {
        body = `<div class="di-body"><span class="di-art" aria-hidden="true">♪</span><span class="di-txt"><span class="di-tit">${AVISO.musica}</span><br><span class="di-sub">${sonando ? (lang === 'es' ? 'Sonando' : 'Playing') : (lang === 'es' ? 'En pausa' : 'Paused')}</span></span><span class="di-actions"><button type="button" class="di-btn di-btn--ghost${letrasOn ? ' on' : ''}" data-dilyr aria-label="Lyrics">♪</button><button type="button" class="di-btn" data-diplay aria-label="${sonando ? (lang === 'es' ? 'Pausar' : 'Pause') : (lang === 'es' ? 'Reproducir' : 'Play')}">${sonando ? '⏸' : '▶'}</button></span></div>${letrasOn ? `<div class="di-lyric">${AVISO.lyric}</div>` : ''}`;
      } else if (islaTab === 1) {
        body = `<div class="di-body di-body--col">${AVISO.shelf.map((s, idx) => `<button type="button" class="di-chip di-chip--btn" data-dishelf="${idx}"><span>${s}</span><span>${copiadoIdx === idx ? AVISO.copiado : '📋'}</span></button>`).join('')}</div>`;
      } else if (islaTab === 2) {
        const estRow = AVISO.estilos.map(([k, lbl]) => `<button type="button" class="di-style${estiloIsla === k ? ' on' : ''}" data-distyle="${k}">${lbl}</button>`).join('');
        const mixRow = mixer.map((m, i) => `<button type="button" class="di-mix-row${m.mute ? ' muted' : ''}" data-dimix="${i}"><span>${m.app}</span><span class="di-mix-bar"><i style="width:${m.mute ? 0 : m.vol}%"></i></span><span>${m.mute ? '✕' : m.vol}</span></button>`).join('');
        body = `<div class="di-body di-body--col"><div class="di-styles">${estRow}</div><div class="di-mix">${mixRow}</div><button type="button" class="di-toggle">${claro ? AVISO.modo[1] : AVISO.modo[0]}</button></div>`;
      } else {
        const d = new Date();
        body = `<div class="di-body di-body--col"><div class="di-chip"><span>${fecha(d)}</span><b>${AVISO.cal}</b></div><div class="di-chip"><span>${lang === 'es' ? 'Nota rápida' : 'Quick note'}</span><span class="d-t2">SUPER + ALT + N</span></div></div>`;
      }
      islaDin.innerHTML = `<div class="di-tabs">${tabs}</div>${body}`;
      islaDin.querySelectorAll('.di-tab').forEach(tb => tb.addEventListener('click', e => {
        e.stopPropagation(); islaTab = Number(tb.dataset.ditab) || 0; pintaIsla();
      }));
      const lyr = islaDin.querySelector('[data-dilyr]');
      if (lyr) lyr.addEventListener('click', e => { e.stopPropagation(); letrasOn = !letrasOn; pintaIsla(); });
      const b = islaDin.querySelector('[data-diplay]');
      if (b) b.addEventListener('click', e => { e.stopPropagation(); sonando = !sonando; pintaIsla(); });
      islaDin.querySelectorAll('[data-dishelf]').forEach(sh => sh.addEventListener('click', e => {
        e.stopPropagation(); copiadoIdx = Number(sh.dataset.dishelf); clearTimeout(copiadoT);
        copiadoT = setTimeout(() => { copiadoIdx = -1; if (!islaDin.hidden && islaTab === 1) pintaIsla(); }, 1200);
        pintaIsla();
      }));
      islaDin.querySelectorAll('[data-distyle]').forEach(st => st.addEventListener('click', e => {
        e.stopPropagation(); estiloIsla = st.dataset.distyle; pinta(); pintaIsla();
      }));
      islaDin.querySelectorAll('[data-dimix]').forEach(mx => mx.addEventListener('click', e => {
        e.stopPropagation(); const i = Number(mx.dataset.dimix); mixer[i].mute = !mixer[i].mute; pintaIsla();
      }));
      const tg = islaDin.querySelector('.di-toggle');
      if (tg) tg.addEventListener('click', e => { e.stopPropagation(); claro = !claro; pinta(); pintaIsla(); avisa(AVISO.modo[claro ? 0 : 1]); });
    };
    const alternaIsla = () => {
      if (!islaDin) return;
      const si = islaDin.hidden;
      if (si) pintaIsla();
      islaDin.hidden = !si;
      avisa(AVISO.isla[si ? 0 : 1]);
    };
    if (islaCentro) islaCentro.addEventListener('click', alternaIsla);
    const avisa = t => { if (aviso) aviso.textContent = t; };
    const tecla = k => demo.querySelector(`.tecla[data-tecla="${k}"]`);

    const pinta = () => {
      const id = PAL[window.Portada.mundo] ? window.Portada.mundo : '07-sea';
      const srcPal = (paletaFija !== 'fondo' && PALETAS_FIJAS[paletaFija]) ? PALETAS_FIJAS[paletaFija] : PAL[id];
      const p = srcPal[claro ? 'light' : 'dark'];
      for (const k in p) demo.style.setProperty('--d-' + k, p[k]);
      if (pantalla) pantalla.dataset.estilo = estiloIsla;
      if (img && !img.src.includes(`/${id}.webp`)) { img.srcset = `img/fondos/${id}-480.webp 480w, img/fondos/${id}.webp 960w`; img.src = `img/fondos/${id}.webp`; }
      const m = MUNDOS[id] || {};
      if (lugarNombre) lugarNombre.textContent = m.nombre || '';
      if (lugarFrase) lugarFrase.textContent = m.frase || '';
      botones.forEach(b => b.setAttribute('aria-pressed', String(b.dataset.fondo === id)));
      palBtns.forEach(b => b.setAttribute('aria-pressed', String(b.dataset.paleta === paletaFija)));
      estBtns.forEach(b => b.setAttribute('aria-pressed', String(b.dataset.estiloIsla === estiloIsla)));
      // El texto queda fijo ("Modo claro"); aria-pressed dice si está puesto
      if (modo) { modo.dataset.modo = claro ? 'light' : 'dark'; modo.setAttribute('aria-pressed', String(claro)); }
    };

    // Lo que se abre y se cierra: la fila de fondos (W), el panel (X) y el bloqueo (L)
    const pon = (k, el, si) => {
      const t = tecla(k);
      // Si el foco estaba adentro de lo que se cierra, vuelve a su tecla (si no, se perdería en <body>)
      if (!si && t && el.contains(document.activeElement)) t.focus({ preventScroll: true });
      el.hidden = !si; if (t) t.setAttribute('aria-pressed', String(si));
      // Al abrir los fondos, el foco va al fondo activo (nunca a un chip de paleta)
      if (si && k === 'w') { const b = el.querySelector('button[data-fondo][aria-pressed="true"]') || el.querySelector('button[data-fondo]'); if (b) b.focus({ preventScroll: true }); }
    };
    const abreCierra = (k, el, llena) => {
      const si = el.hidden;
      if (si && llena) llena();
      pon(k, el, si); avisa(AVISO[k][si ? 0 : 1]);
    };
    const MESES_CORTOS = { es: ['L', 'M', 'M', 'J', 'V', 'S', 'D'], en: ['M', 'T', 'W', 'T', 'F', 'S', 'S'] }[lang];
    const llenaPanel = () => {
      const d = new Date(), y = d.getFullYear(), m = d.getMonth(), hoy = d.getDate();
      const primero = (new Date(y, m, 1).getDay() + 6) % 7, dias = new Date(y, m + 1, 0).getDate();
      let cal = MESES_CORTOS.map(x => `<i class="d-t2">${x}</i>`).join('') + '<i></i>'.repeat(primero);
      for (let n = 1; n <= dias; n++) cal += n === hoy ? `<i class="hoy">${n}</i>` : `<i>${n}</i>`;
      panel.innerHTML = `<p class="demo__grande">${hora(d)}</p><p class="d-t2">${fecha(d)}</p><div class="demo__cal">${cal}</div><p class="demo__musica"><span class="d-a">♪</span> ${AVISO.musica}</p>`;
    };
    const esc = t => String(t).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
    const llenaBloqueo = () => {
      const d = new Date(), M = MUNDOS[window.Portada.mundo] || {};
      bloqueo.innerHTML = `<p class="demo__grande">${hora(d)}</p><p>${fecha(d)}</p><p class="demo__mundo">${esc(M.nombre || '')}</p><p class="demo__frase">${esc(M.frase || '')}</p>`;
    };
    const terminal = () => {
      const n = ventanas.children.length;
      if (n >= 3) { ventanas.replaceChildren(); ventanas.dataset.n = '0'; avisa(AVISO.t0); return; }
      const v = plantilla && plantilla.content.children[n];
      if (v) ventanas.append(v.cloneNode(true));
      ventanas.dataset.n = String(n + 1); avisa(AVISO.t(n + 1));
    };

    function pulsa(k) {
      const t = tecla(k);
      if (t) { t.classList.add('pulsa'); setTimeout(() => t.classList.remove('pulsa'), 140); }
      if (k === 'w') { clearTimeout(cierraElige); abreCierra('w', elige); }
      else if (k === 'x') abreCierra('x', panel, llenaPanel);
      else if (k === 'l') abreCierra('l', bloqueo, llenaBloqueo);
      else if (k === 't') { claro = !claro; pinta(); avisa(AVISO.modo[claro ? 0 : 1]); }
      else if (k === 'm' || k === 'i') alternaIsla();
      else if (k === 'enter') terminal();
      else if (k === 'escape') {
        clearTimeout(cierraElige); pon('w', elige, false); pon('x', panel, false); pon('l', bloqueo, false);
        if (islaDin) islaDin.hidden = true;
        ventanas.replaceChildren(); ventanas.dataset.n = '0'; avisa(AVISO.esc);
      }
    }
    window.Portada.tecla = pulsa;
    const hayAbierto = () => !elige.hidden || !panel.hidden || !bloqueo.hidden || (islaDin && !islaDin.hidden) || ventanas.children.length > 0;
    // El teclado de verdad también, pero solo con Pruébalo aquí a la vista y sin pisar nada:
    // ni atajos del navegador (Ctrl/Alt/Meta), ni campos de texto, ni Enter sobre un enlace o un botón
    const seccion = document.getElementById('prueba');
    document.addEventListener('keydown', e => {
      const k = (e.key || '').toLowerCase();
      if (!['w', 'x', 'l', 't', 'm', 'i', 'enter', 'escape'].includes(k) || e.ctrlKey || e.altKey || e.metaKey || e.defaultPrevented) return;
      const b = seccion.getBoundingClientRect();
      if (!(b.top < innerHeight && b.bottom > 0)) return;
      const f = document.activeElement;
      if (f && f.closest('input, textarea, select, [contenteditable]:not([contenteditable="false"])')) return;
      if (k === 'enter' && f && f.closest('a, button')) return;
      if (k === 'escape' && !hayAbierto()) return;   // sin nada abierto, Escape sigue siendo del navegador
      e.preventDefault(); pulsa(k);
    });
    demo.querySelectorAll('.tecla').forEach(t => t.addEventListener('click', () => pulsa(t.dataset.tecla)));

    // Elegir un fondo cambia toda la portada; vuelve a paleta del fondo y cierra sola al rato
    botones.forEach(b => b.addEventListener('click', () => {
      paletaFija = 'fondo';
      ponMundo(b.dataset.fondo);
      clearTimeout(cierraElige); cierraElige = setTimeout(() => pon('w', elige, false), 500);
    }));
    palBtns.forEach(b => b.addEventListener('click', () => {
      clearTimeout(cierraElige);
      paletaFija = b.dataset.paleta;
      pinta();
      if (islaDin && !islaDin.hidden) pintaIsla();
    }));
    estBtns.forEach(b => b.addEventListener('click', () => {
      clearTimeout(cierraElige);
      estiloIsla = b.dataset.estiloIsla;
      pinta();
      if (islaDin && !islaDin.hidden) pintaIsla();
    }));
    if (modo) modo.addEventListener('click', () => { claro = !claro; pinta(); });
    alMundo = pinta;
    pinta();
  }

  // ------------------------------------------------------------ Galería de la suite Quickshell + SDDM (#panel)
  const panelImg = document.getElementById('panel-img');
  const vistasBtns = [...document.querySelectorAll('[data-vista]')];
  if (panelImg && vistasBtns.length) {
    const VISTAS_ALT = {
      es: {
        panel: 'El panel abierto: fecha, clima, calendario con notas, la canción y los ambientes.',
        lanzador: 'El buscador de Remanso con sus acciones rápidas.',
        personalizar: 'Ventana de personalización con paletas, estilos de Isla y ajustes en vivo.',
        cuentagotas: 'Cuentagotas con lupa 8× sobre el fondo del escritorio y formato de color.',
        notas: 'Notas rápidas, guardadas en tu equipo.',
        bloqueo: 'La pantalla de bloqueo: la hora grande, la fecha y el campo de contraseña.',
        sddm: 'La pantalla de inicio de sesión de Remanso, con el mismo estilo que el escritorio.'
      },
      en: {
        panel: 'The open panel: date, weather, calendar with notes, the song and the moods.',
        lanzador: 'The Remanso launcher with its quick actions.',
        personalizar: 'Customize window with palettes, Island styles and live switches.',
        cuentagotas: 'Color picker with 8× loupe over the desktop wallpaper.',
        notas: 'Quick notes, saved on your computer.',
        bloqueo: 'The lock screen: the big time, the date and the password field.',
        sddm: 'Remanso login screen, matching the desktop.'
      }
    }[lang];
    const ponVista = (b, enfocar) => {
      const v = b.dataset.vista;
      vistasBtns.forEach(x => { const si = x === b; x.setAttribute('aria-selected', si); x.tabIndex = si ? 0 : -1; });
      if (enfocar) b.focus();
      const cap = panelImg.closest('.captura');
      if (cap) cap.querySelectorAll('.resalta').forEach(r => r.remove());
      panelImg.srcset = `img/portada/${v}-${lang}-640.webp 640w, img/portada/${v}-${lang}.webp 1366w`;
      panelImg.src = `img/portada/${v}-${lang}.webp`;
      if (VISTAS_ALT[v]) panelImg.alt = VISTAS_ALT[v];
    };
    vistasBtns.forEach((b, i) => {
      b.addEventListener('click', () => ponVista(b));
      b.addEventListener('keydown', e => {
        const d = { ArrowRight: 1, ArrowLeft: -1 }[e.key];
        if (d) { e.preventDefault(); ponVista(vistasBtns[(i + d + vistasBtns.length) % vistasBtns.length], true); }
      });
    });
  }

  // Pestañas: clic, y flechas para pasar de una a otra
  const pestanear = (bs, elige) => bs.forEach((b, i) => {
    const ir = (x, foco) => { bs.forEach(y => { const si = y === x; y.setAttribute('aria-selected', si); y.tabIndex = si ? 0 : -1; }); if (foco) x.focus(); elige(x, bs.indexOf(x)); };
    b.addEventListener('click', () => ir(b));
    b.addEventListener('keydown', e => {
      const d = { ArrowRight: 1, ArrowLeft: -1 }[e.key];
      if (d) { e.preventDefault(); ir(bs[(i + d + bs.length) % bs.length], true); }
    });
  });

  // ------------------------------------------------------------ Un mundo para cada hora: empieza en el momento de quien mira
  const linea = document.querySelector('.horas'), escena = document.getElementById('horas-escena');
  if (linea && escena) {
    const momentos = [...linea.querySelectorAll('[data-momento]')];
    const elHoraE = escena.querySelector('.escena__hora'), elNombreE = escena.querySelector('.escena__nombre');
    // La imagen nueva aparece encima de la anterior cuando ya cargó: nunca se ve un hueco
    const cambiaImg = (caja, src, srcset) => {
      const n = new Image(), base = caja.querySelector('img');
      n.alt = ''; n.width = base.width; n.height = base.height; n.sizes = base.sizes;
      const turno = caja.dataset.turno = String(Number(caja.dataset.turno || 0) + 1);
      n.onload = () => {
        if (caja.dataset.turno !== turno) return;   // ya se eligió otro momento
        const antes = [...caja.querySelectorAll('img')], limpia = () => antes.forEach(x => x.remove());
        antes[antes.length - 1].after(n);
        if (quieto) limpia(); else { n.classList.add('entra'); setTimeout(limpia, 950); }   // la animación dura .9 s
      };
      if (srcset) n.srcset = srcset;
      n.src = src;
    };
    const ponMomento = (b, i) => {
      const id = b.dataset.momento, r = 'img/fondos/' + id;
      linea.dataset.i = i; elHoraE.textContent = b.dataset.hora; elNombreE.textContent = MUNDOS[id] ? MUNDOS[id].nombre : '';
      cambiaImg(escena.querySelector('.escena__pc'), `${r}.webp`, `${r}-480.webp 480w, ${r}.webp 960w`);
      cambiaImg(escena.querySelector('.escena__alta'), `${r}-vertical.webp`);
    };
    pestanear(momentos, (b, i) => { ponMomento(b, i); ponMundo(b.dataset.momento); });
    // Como mundos-hora.py: el último momento que ya empezó; antes del primero sigue la noche
    const momentoDe = d => { const hm = `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`, k = momentos.filter(b => b.dataset.hora <= hm).length; return k ? k - 1 : momentos.length - 1; };
    window.Portada.momentoDe = momentoDe;
    const k = momentoDe(new Date());   // no toca el color de la página: ese es el del mundo que salió al llegar
    momentos.forEach((b, i) => { b.setAttribute('aria-selected', i === k); b.tabIndex = i === k ? 0 : -1; });
    ponMomento(momentos[k], k);
  }

  // ------------------------------------------------------------ Tu distribución: la nota y el comando de cada una
  const distros = document.querySelector('.distros'), nota = document.getElementById('distro-nota'), comando = document.getElementById('comando');
  if (distros && nota && comando) {
    const NOTAS = {
      es: { arch: nota.textContent, cachyos: 'Instala igual que en Arch. Es la que uso a diario, en la laptop del Celeron.',
        fedora: 'Instala con dnf. Pregunta antes de activar los tres repositorios COPR que traen Hyprland y sus herramientas. Las pruebas corren en Fedora 45 con cada cambio.',
        otra: 'Con Hyprland 0.57 o superior, este comando copia solo la configuración: los programas los instalas tú. Todavía no se ha probado en otras.' },
      en: { arch: nota.textContent, cachyos: 'Installs just like on Arch. It is the one I use every day, on the Celeron laptop.',
        fedora: 'Installs with dnf. It asks before enabling the three COPR repositories that bring Hyprland and its tools. The tests run on Fedora 45 with every change.',
        otra: 'With Hyprland 0.57 or later, this command copies only the configuration: you install the programs. It has not been tested on others yet.' }
    }[lang];
    const base = comando.textContent, bs = [...distros.querySelectorAll('[data-distro]')], luz = distros.querySelector('.distros__luz');
    const alumbra = () => {
      const b = distros.querySelector('[aria-selected="true"]');
      luz.style.setProperty('--x', `${b.offsetLeft}px`); luz.style.setProperty('--w', `${b.offsetWidth}px`);
      luz.style.setProperty('--distro', b.style.getPropertyValue('--distro'));
    };
    pestanear(bs, b => {
      alumbra();
      nota.textContent = NOTAS[b.dataset.distro];
      comando.textContent = b.dataset.distro === 'otra' ? `${base} -s -- --no-packages` : base;
      nota.classList.remove('entra'); void nota.offsetWidth; nota.classList.add('entra');
    });
    alumbra();
    requestAnimationFrame(() => distros.classList.add('distros--lista'));   // la primera vez no se desliza
    window.addEventListener('resize', alumbra);
    if (document.fonts) document.fonts.ready.then(alumbra);
  }

  // ------------------------------------------------------------ Comparador de consumo (#liviano)
  const cifrasDl = document.getElementById('liviano-cifras');
  const nivelesBtns = [...document.querySelectorAll('[data-nivel]')];
  if (cifrasDl && nivelesBtns.length) {
    const NIVELES = {
      es: {
        ahorro: [['360 MB', 'de memoria con el escritorio en reposo'], ['< 8 %', 'de un núcleo con ventanas abiertas'], ['12 MB', 'para cuidar el calor y la batería'], ['88 °C', 'durante 2 minutos y se apaga el desenfoque']],
        equilibrado: [['410 MB', 'de memoria con el escritorio en reposo'], ['≈ 4 %', 'de un núcleo para la barra en reposo'], ['0 MB', 'gastan las ventanas cerradas'], ['Waybar', 'de respaldo, por si falta Quickshell']],
        completo: [['Desenfoque', 'activo en ventanas, barra y vidrio'], ['Rastro', 'suave en el cursor de kitty'], ['1–2 W', 'extra según brillo y GPU integrada'], ['88 °C', 'baja a Ahorro si se calienta']]
      },
      en: {
        ahorro: [['360 MB', 'of memory with the desktop at rest'], ['< 8 %', 'of one core with windows open'], ['12 MB', 'to look after heat and battery'], ['88 °C', 'for 2 minutes and the blur turns off']],
        equilibrado: [['410 MB', 'of memory with the desktop at rest'], ['≈ 4 %', 'of one core for the bar at rest'], ['0 MB', 'for windows while closed'], ['Waybar', 'as backup, if Quickshell is missing']],
        completo: [['Blur on', 'across windows, bar and glass'], ['Trail', 'soft cursor trail inside kitty'], ['1–2 W', 'extra depending on GPU and screen'], ['88 °C', 'drops to Saver when running hot']]
      }
    }[lang];
    const ponNivel = (b, enfocar) => {
      const datos = NIVELES[b.dataset.nivel];
      if (!datos) return;
      nivelesBtns.forEach(x => { const si = x === b; x.setAttribute('aria-selected', si); x.tabIndex = si ? 0 : -1; });
      if (enfocar) b.focus();
      cifrasDl.innerHTML = datos.map(([dt, dd]) => `<div><dt>${dt}</dt><dd>${dd}</dd></div>`).join('');
    };
    nivelesBtns.forEach((b, i) => {
      b.addEventListener('click', () => ponNivel(b));
      b.addEventListener('keydown', e => {
        const d = { ArrowRight: 1, ArrowLeft: -1 }[e.key];
        if (d) { e.preventDefault(); ponNivel(nivelesBtns[(i + d + nivelesBtns.length) % nivelesBtns.length], true); }
      });
    });
  }

  // ------------------------------------------------------------ Así se mueve: una pestaña por video
  const video = document.getElementById('video');
  const pestanas = [...document.querySelectorAll('[data-video]')];
  let pausadoAMano = false;   // si la persona lo pausó, no vuelve a arrancar solo
  const elige = (b, enfocar) => {
    pestanas.forEach(x => { const si = x === b; x.setAttribute('aria-selected', si); x.tabIndex = si ? 0 : -1; });
    if (enfocar) b.focus();
    const n = `video/${b.dataset.video}-${lang}`;
    video.pause();
    video.poster = `${n}.jpg`;
    video.setAttribute('aria-label', b.textContent.trim());
    video.querySelectorAll('source').forEach(s => { s.src = `${n}.${s.type.split('/')[1]}`; });
    video.load();
    pausadoAMano = false;
    video.play().catch(() => {});
  };
  // Corre solo, en silencio y en bucle mientras se ve; sin JavaScript quedan los controles del navegador
  const boton = document.querySelector('.video__pausa');
  if (video && boton) {
    video.removeAttribute('controls'); video.loop = true; boton.hidden = false;
    const pinta = () => { const corre = !video.paused; boton.classList.toggle('corre', corre); boton.setAttribute('aria-label', corre ? boton.dataset.pausar : boton.dataset.reproducir); };
    video.addEventListener('play', pinta); video.addEventListener('pause', pinta); pinta();
    boton.addEventListener('click', () => {
      if (video.paused) { pausadoAMano = false; video.play().catch(pinta); } else { pausadoAMano = true; video.pause(); }
      pinta();   // ya: el aviso de pausa del video llega un instante después
    });
    // Corre con la mitad a la vista. Se mira cuánto se ve: en Firefox y Safari isIntersecting ya es verdadero con un pixel
    if (hayIO && !quieto) new IntersectionObserver(es => es.forEach(e => {
      const aLaVista = e.intersectionRatio >= 0.5;
      if (aLaVista && !pausadoAMano) video.play().catch(pinta);
      else if (!aLaVista) video.pause();
      pinta();
    }), { threshold: [0, 0.5] }).observe(video);
  }
  pestanas.forEach((b, i) => {
    b.addEventListener('click', () => elige(b));
    b.addEventListener('keydown', e => {   // flechas entre pestañas, como en cualquier lista de pestañas
      const d = { ArrowRight: 1, ArrowLeft: -1 }[e.key];
      if (d) { e.preventDefault(); elige(pestanas[(i + d + pestanas.length) % pestanas.length], true); }
    });
  });

  // ------------------------------------------------------------ Los enlaces de la página vieja (README, videos) llegan a su parte
  const VIEJOS = { colores: 'prueba', escritorio: 'movimiento', isla: 'barra', notas: 'panel', bloqueo: 'panel', rendimiento: 'liviano', atajos: 'atajos', preguntas: 'preguntas', top: 'llegada' };
  const irViejo = () => {
    const id = VIEJOS[decodeURIComponent(location.hash.slice(1))];
    const el = id && document.getElementById(id);
    if (!el) return;
    if (el.tagName === 'DETAILS') el.open = true;
    // La pantalla de destino aparece ya, sin la entrada de 12 px: con ella el navegador, que también salta al cargar, quedaba corrido
    const sec = el.closest('.pantalla, .final');
    if (sec) sec.classList.add('vista', 'ya');
    el.scrollIntoView({ block: 'start', behavior: 'instant' });
  };
  irViejo();
  // Al llegar las letras cambia el alto de lo de arriba: se acomoda otra vez, si la persona todavía no se movió
  if (document.fonts && document.fonts.status !== 'loaded') {
    let quieta = true; const y = () => { quieta = false; };
    for (const ev of ['wheel', 'touchstart', 'keydown', 'pointerdown']) window.addEventListener(ev, y, { once: true, passive: true });
    document.fonts.ready.then(() => { if (quieta) irViejo(); });
  }
  window.addEventListener('hashchange', irViejo);

  // ------------------------------------------------------------ Copiar el comando
  document.querySelectorAll('[data-copiar]').forEach(btn => {
    btn.addEventListener('click', async () => {
      const target = document.getElementById(btn.dataset.copiar);
      if (!target) return;
      const original = btn.textContent;
      try {
        await navigator.clipboard.writeText(target.textContent.trim());
        btn.textContent = btn.dataset.listo || 'Copied';
      } catch (_) {
        const range = document.createRange(); range.selectNodeContents(target);
        const sel = window.getSelection(); sel.removeAllRanges(); sel.addRange(range);
      }
      setTimeout(() => { btn.textContent = original; }, 1800);
    });
  });

  // ------------------------------------------------------------ La terminal que se escribe sola (la salida es la real)
  const pre = document.getElementById('c-inst');
  const typed = pre && pre.querySelector('[data-typed]');
  if (typed && hayIO && !quieto) {
    const full = typed.textContent;
    const vis = document.createElement('span');
    const hid = document.createElement('span');
    hid.className = 't-h'; hid.textContent = full;
    typed.replaceChildren(vis, hid);
    const lines = [...pre.querySelectorAll('.ln')];
    pre.classList.add('is-armed');
    const wait = ms => new Promise(resolve => setTimeout(resolve, ms));
    const io = new IntersectionObserver(async entries => {
      if (!entries.some(e => e.isIntersecting)) return;
      io.disconnect();
      // Empieza apenas asoma y escribe ligero: así no queda un recuadro negro esperando
      await wait(80);
      for (let i = 1; i <= full.length; i++) { vis.textContent = full.slice(0, i); hid.textContent = full.slice(i); await wait(6); }
      for (const line of lines) { await wait(line.dataset.wait ? Number(line.dataset.wait) * .35 : 55); line.classList.add('is-on'); }   // las pausas de la salida real, más cortas
    }, { threshold: 0.15 });
    io.observe(pre);
  }
})();

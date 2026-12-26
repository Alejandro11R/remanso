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
    '01-sunset': 'lomas', '04-lavender': 'lomas', '05-sand': 'lomas', '06-city': 'lomas' };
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
      s.className = 'resalta'; s.setAttribute('aria-hidden', 'true');
      Object.assign(s.style, { left: `${x}%`, top: `${y}%`, width: `${w}%`, height: `${h}%` });
      s.addEventListener('animationend', () => s.remove(), { once: true });
      f.append(s);
    }, 900);
    if (sec.classList.contains('vista')) pon();
    else new MutationObserver((_, o) => { if (sec.classList.contains('vista')) { o.disconnect(); pon(); } }).observe(sec, { attributes: true, attributeFilter: ['class'] });
  });

  // ------------------------------------------------------------ … y se inclinan un poco siguiendo el mouse (solo con mouse de verdad)
  if (!quieto && window.matchMedia('(hover: hover) and (pointer: fine)').matches) document.querySelectorAll('.captura').forEach(f => {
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
  const demo = document.querySelector('[data-demo]');
  const PAL = window.REMANSO_PALETAS;
  if (demo && PAL) {
    const $ = s => demo.querySelector(s);
    const img = $('.demo__fondo'), elige = $('.demo__elige'), ventanas = $('.demo__ventanas'), panel = $('.demo__panel'), bloqueo = $('.demo__bloqueo');
    const islaDin = $('.demo__isla-din'), islaCentro = $('.demo__isla--centro') || $('.demo__barra .demo__isla:first-child');
    const lugarNombre = $('.demo__lugar-nombre'), lugarFrase = $('.demo__lugar-frase');
    const aviso = document.getElementById('prueba-aviso'), plantilla = document.getElementById('prueba-ventanas');
    const botones = demo.querySelectorAll('button[data-fondo]'), modo = $('button[data-modo]');
    const AVISO = {
      es: { w: ['Fondos abiertos', 'Fondos cerrados'], x: ['Panel abierto', 'Panel cerrado'], l: ['Bloqueado', 'Desbloqueado'],
        t: n => `Terminal ${n} de 3`, t0: 'Terminales cerradas', esc: 'Todo cerrado', modo: ['Modo claro', 'Modo oscuro'], musica: 'Marea lenta · Remanso',
        isla: ['Isla abierta', 'Isla cerrada'], tabs: ['Ahora', 'Bandeja', 'Control', 'Calendario'],
        shelf: ['https://github.com/Alejandro11R/remanso', 'alejo revisar'], cal: 'Hoy' },
      en: { w: ['Wallpapers open', 'Wallpapers closed'], x: ['Panel open', 'Panel closed'], l: ['Locked', 'Unlocked'],
        t: n => `Terminal ${n} of 3`, t0: 'Terminals closed', esc: 'Everything closed', modo: ['Light mode', 'Dark mode'], musica: 'Slow tide · Remanso',
        isla: ['Island open', 'Island closed'], tabs: ['Now', 'Shelf', 'Control', 'Calendar'],
        shelf: ['https://github.com/Alejandro11R/remanso', 'alejo check'], cal: 'Today' }
    }[lang];
    let claro = false, cierraElige = 0, sonando = true, islaTab = 0;
    const pintaIsla = () => {
      if (!islaDin) return;
      const tabs = AVISO.tabs.map((lbl, idx) => `<button type="button" class="di-tab${islaTab === idx ? ' on' : ''}" data-ditab="${idx}">${lbl}</button>`).join('');
      let body = '';
      if (islaTab === 0) {
        body = `<div class="di-body"><span class="di-art" aria-hidden="true">♪</span><span class="di-txt"><span class="di-tit">${AVISO.musica}</span><br><span class="di-sub">${sonando ? (lang === 'es' ? 'Sonando' : 'Playing') : (lang === 'es' ? 'En pausa' : 'Paused')}</span></span><button type="button" class="di-btn" aria-label="${sonando ? (lang === 'es' ? 'Pausar' : 'Pause') : (lang === 'es' ? 'Reproducir' : 'Play')}">${sonando ? '⏸' : '▶'}</button></div>`;
      } else if (islaTab === 1) {
        body = `<div class="di-body di-body--col">${AVISO.shelf.map(s => `<div class="di-chip"><span>${s}</span><span>📌</span></div>`).join('')}</div>`;
      } else if (islaTab === 2) {
        body = `<div class="di-body di-body--col"><div class="di-chip"><span>${lang === 'es' ? 'Energía' : 'Power'}</span><b>${lang === 'es' ? 'Equilibrado' : 'Balanced'}</b></div><button type="button" class="di-toggle">${claro ? AVISO.modo[1] : AVISO.modo[0]}</button></div>`;
      } else {
        const d = new Date();
        body = `<div class="di-body di-body--col"><div class="di-chip"><span>${fecha(d)}</span><b>${AVISO.cal}</b></div></div>`;
      }
      islaDin.innerHTML = `<div class="di-tabs">${tabs}</div>${body}`;
      islaDin.querySelectorAll('.di-tab').forEach(tb => tb.addEventListener('click', e => {
        e.stopPropagation(); islaTab = Number(tb.dataset.ditab) || 0; pintaIsla();
      }));
      const b = islaDin.querySelector('.di-btn');
      if (b) b.addEventListener('click', e => { e.stopPropagation(); sonando = !sonando; pintaIsla(); });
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
      const p = PAL[id][claro ? 'light' : 'dark'];
      for (const k in p) demo.style.setProperty('--d-' + k, p[k]);
      if (img && !img.src.includes(`/${id}.webp`)) { img.srcset = `img/fondos/${id}-480.webp 480w, img/fondos/${id}.webp 960w`; img.src = `img/fondos/${id}.webp`; }
      const m = MUNDOS[id] || {};
      if (lugarNombre) lugarNombre.textContent = m.nombre || '';
      if (lugarFrase) lugarFrase.textContent = m.frase || '';
      botones.forEach(b => b.setAttribute('aria-pressed', String(b.dataset.fondo === id)));
      // El texto queda fijo ("Modo claro"); aria-pressed dice si está puesto
      if (modo) { modo.dataset.modo = claro ? 'light' : 'dark'; modo.setAttribute('aria-pressed', String(claro)); }
    };

    // Lo que se abre y se cierra: la fila de fondos (W), el panel (X) y el bloqueo (L)
    const pon = (k, el, si) => {
      const t = tecla(k);
      // Si el foco estaba adentro de lo que se cierra, vuelve a su tecla (si no, se perdería en <body>)
      if (!si && t && el.contains(document.activeElement)) t.focus({ preventScroll: true });
      el.hidden = !si; if (t) t.setAttribute('aria-pressed', String(si));
      // Al abrir los fondos, el foco va al que está puesto: con Tab se recorre el selector, como en el escritorio
      if (si && k === 'w') { const b = el.querySelector('button[aria-pressed="true"]') || el.querySelector('button'); if (b) b.focus({ preventScroll: true }); }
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

    // Elegir un fondo cambia toda la portada; la fila se cierra sola al rato
    botones.forEach(b => b.addEventListener('click', () => {
      ponMundo(b.dataset.fondo);
      clearTimeout(cierraElige); cierraElige = setTimeout(() => pon('w', elige, false), 500);
    }));
    if (modo) modo.addEventListener('click', () => { claro = !claro; pinta(); });
    alMundo = pinta;
    pinta();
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
    if (hayIO && !quieto) new IntersectionObserver(es => es.forEach(e => {
      if (e.isIntersecting && !pausadoAMano) video.play().catch(pinta);
      else if (!e.isIntersecting) video.pause();
      pinta();
    }), { threshold: 0.5 }).observe(video);
  }
  pestanas.forEach((b, i) => {
    b.addEventListener('click', () => elige(b));
    b.addEventListener('keydown', e => {   // flechas entre pestañas, como en cualquier lista de pestañas
      const d = { ArrowRight: 1, ArrowLeft: -1 }[e.key];
      if (d) { e.preventDefault(); elige(pestanas[(i + d + pestanas.length) % pestanas.length], true); }
    });
  });

  // ------------------------------------------------------------ Los enlaces de la página vieja (README, videos) llegan a su parte
  const VIEJOS = { colores: 'prueba', escritorio: 'movimiento', isla: 'barra', notas: 'panel', rendimiento: 'liviano', atajos: 'atajos', preguntas: 'preguntas', top: 'llegada' };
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

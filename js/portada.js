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
  const ponFondo = (i, id) => { if (!i) return; const f = window.fondoDe(id); Object.assign(i, { width: f.w, height: f.h, sizes: f.sizes, srcset: f.srcset, src: f.src }); };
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
      ponFondo(llegada.querySelector('img.llegada__fondo'), id);
      const fr = llegada.querySelector('.llegada__frase');
      if (fr && MUNDOS[id]) fr.textContent = MUNDOS[id].frase;
    }
    alMundo();
    return true;
  }
  window.Portada.ponMundo = ponMundo;
  ponMundo(window.Portada.mundo);
  // Al girar la pantalla, el otro dibujo
  window.matchMedia('(max-aspect-ratio: 1/1)').addEventListener('change', () => { if (llegada) ponFondo(llegada.querySelector('img.llegada__fondo'), window.Portada.mundo); });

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

  // ------------------------------------------------------------ Entrar al agua
  // Al bajar, el paisaje de la llegada se encoge hasta ser una poza (la misma orilla que SUPER + A en el escritorio) y salen
  // las demás, cada una con un mundo. Al tocar una, crece hasta llenar la pantalla y toda la página toma sus colores.
  const viaje = document.querySelector('.viaje'), caja = document.querySelector('.pozas');
  if (viaje && caja && llegada) {
    const escena = llegada.querySelector('.llegada__escena'), texto = llegada.querySelector('.llegada__texto'), titulo = caja.querySelector('.pozas__texto');
    const orillas = caja.querySelector('.pozas__orilla'), trazos = [...orillas.children], hilos = llegada.querySelector('.pozas__hilos'), luz = llegada.querySelector('.pozas__luz');
    const ORDEN = ['07-sea', '01-sunset', '03-forest', '11-eclipse', '05-sand', '02-night', '04-lavender', '06-city', '10-rain'];
    const entre = (x, a, b) => Math.max(0, Math.min(1, (x - a) / (b - a)));
    const suave = x => x * x * (3 - 2 * x), sale = x => 1 - Math.pow(1 - x, 3);
    let W = 0, H = 0, C = null, LUGARES = [], otras = [], tuya = null, antes = -1, dentro = false, pedido = 0;

    // La orilla: con agua = 0 es la pantalla entera, con 1 un óvalo casi rectangular y un poco irregular
    const orilla = (w, h, agua, semilla, aire = 0) => {
      const e = Math.max(.004, .6 * agua); let d = '';
      for (let i = 0; i < 96; i++) {
        const t = 2 * Math.PI * (i + .5) / 96, co = Math.cos(t), se = Math.sin(t);
        const r = 1 + agua * (.012 * Math.sin(2 * t + semilla) + .008 * Math.sin(3 * t + 2 * semilla) - .01);
        d += (i ? 'L' : 'M') + (w / 2 + (w / 2 + aire) * r * Math.sign(co) * Math.pow(Math.abs(co), e)).toFixed(1)
          + ' ' + (h / 2 + (h / 2 + aire) * r * Math.sign(se) * Math.pow(Math.abs(se), e)).toFixed(1);
      }
      return d + 'Z';
    };

    const hazPoza = (id, clase) => {
      const b = document.createElement('button'), n = (MUNDOS[id] || {}).nombre || id, mia = clase === 'poza--tuya';
      b.type = 'button'; b.className = 'poza ' + clase; b.dataset.mundo = id;
      b.setAttribute('aria-label', mia ? `${n}, ${caja.dataset.aqui}` : `${caja.dataset.entra} ${n}`);
      b.innerHTML = (mia ? '' : `<svg aria-hidden="true"><path/><path/></svg><span class="poza__agua"><img src="img/fondos/${id}${H > W ? '-alto-540' : ''}.webp" width="${H > W ? 540 : 960}" height="${H > W ? 960 : 540}" alt="" decoding="async"></span>`)
        + `<span class="poza__nombre">${n}${mia ? ` <small>· ${caja.dataset.aqui}</small>` : ''}</span>`;
      const P = window.REMANSO_PALETAS && window.REMANSO_PALETAS[id];
      if (P) b.style.setProperty('--c', P.dark.acento);
      b.addEventListener('click', () => mia ? window.scrollTo({ top: 0, behavior: quieto ? 'instant' : 'smooth' }) : sumerge(b));
      if (!mia) for (const [ev, si] of [['pointerenter', true], ['focus', true], ['pointerleave', false], ['blur', false]])
        b.addEventListener(ev, () => { if (si) luz.style.setProperty('--luz', b.style.getPropertyValue('--c')); luz.classList.toggle('on', si && !dentro); });
      caja.append(b); return b;
    };
    const llena = () => {
      caja.querySelectorAll('.poza').forEach(b => b.remove());
      const aqui = window.Portada.mundo;
      tuya = hazPoza(aqui, 'poza--tuya');
      otras = ORDEN.filter(id => id !== aqui && MUNDOS[id]).slice(0, 6).map(id => hazPoza(id, ''));
    };
    const mide = () => {
      const giro = H && (H > W) !== (llegada.clientHeight > llegada.clientWidth);
      W = llegada.clientWidth; H = llegada.clientHeight;
      if (giro) llena();
      const ancha = W > H * .9;
      C = ancha ? { x: .5, y: .565, f: .5 } : { x: .5, y: .585, f: .35 };
      LUGARES = ancha
        ? [{ x: .125, y: .225, f: .18 }, { x: .875, y: .215, f: .19 }, { x: .105, y: .54, f: .165 }, { x: .895, y: .53, f: .165 }, { x: .135, y: .845, f: .19 }, { x: .87, y: .84, f: .18 }]
        : [{ x: .18, y: .295, f: .19 }, { x: .82, y: .285, f: .19 }, { x: .5, y: .28, f: .17 }, { x: .18, y: .86, f: .19 }, { x: .82, y: .865, f: .19 }, { x: .5, y: .88, f: .165 }];
      if (!ancha && H < 720) LUGARES.slice(0, 3).forEach(l => { l.y += .03; l.f = .155; });   // teléfonos bajos: lugar para el título
      otras.forEach((b, i) => {
        const l = LUGARES[i], w = Math.round(W * l.f), h = Math.round(H * l.f), d = orilla(w, h, 1, i + 2);
        Object.assign(b.style, { width: w + 'px', height: h + 'px' });
        b.querySelector('.poza__agua').style.clipPath = `path('${d}')`;
        const [p1, p2] = b.querySelectorAll('path'); p1.setAttribute('d', d); p2.setAttribute('d', orilla(w, h, 1, i + 2, 7));
      });
      Object.assign(tuya.style, { width: W * C.f + 'px', height: H * C.f + 'px', transform: `translate(${W * (C.x - C.f / 2)}px, ${H * (C.y - C.f / 2)}px)` });
      hilos.innerHTML = LUGARES.slice(0, otras.length).map(l => [26, 15, 6].map(g =>
        `<path stroke-width="${g}" d="M${W * C.x} ${H * C.y}Q${W * (C.x + l.x) / 2} ${H * l.y} ${W * l.x} ${H * l.y}"/>`).join('')).join('');
      [14, 32, 54].forEach((a, i) => { trazos[i + 1].setAttribute('d', orilla(W, H, 1, 1, a / C.f * (ancha ? 1 : .6))); });
      antes = -1; pinta();
    };
    // Un marco: la pantalla entera encogida a `f` con su centro en (x, y); `agua` es cuánto tiene ya de poza
    const marco = (x, y, f) => `translate(${(W * (x - .5)).toFixed(2)}px, ${(H * (y - .5)).toFixed(2)}px) scale(${f.toFixed(4)})`;
    const avance = () => {
      const p = entre(-viaje.getBoundingClientRect().top, 0, viaje.offsetHeight - H);
      return quieto ? (p < .3 ? 0 : 1) : p;   // sin movimiento: o el paisaje o las pozas, nada en medio
    };
    const pinta = () => {
      pedido = 0;
      if (dentro) return;
      const p = avance();
      if (p === antes) return;
      antes = p;
      llegada.classList.toggle('baja', p > 0);   // mientras bajas la niebla se queda quieta: un movimiento a la vez
      const a = suave(entre(p, 0, .6));
      escena.style.transform = a ? marco(.5 + (C.x - .5) * a, .5 + (C.y - .5) * a, 1 + (C.f - 1) * a) : '';
      const d = a ? orilla(W, H, a, 1) : '';
      escena.style.clipPath = a ? `path('${d}')` : '';
      orillas.style.transform = escena.style.transform;
      if (a) trazos[0].setAttribute('d', d);
      trazos[0].style.opacity = entre(a, .04, .5);
      [.3, .18, .09].forEach((o, i) => { trazos[i + 1].style.opacity = o * entre(p, .5 + i * .07, .7 + i * .07); });
      const t = 1 - entre(p, .02, .2);
      texto.style.opacity = t === 1 ? '' : t; texto.style.visibility = t ? '' : 'hidden';
      texto.style.transform = t === 1 ? '' : `translateY(${-40 * (1 - t)}px)`;
      caja.classList.toggle('hay', p > .02);
      hilos.style.opacity = entre(p, .5, .8);
      const q = suave(entre(p, .42, .66));
      titulo.style.opacity = q; titulo.style.visibility = q ? '' : 'hidden';
      titulo.style.transform = `translate(-50%, ${14 * (1 - q)}px)`;
      tuya.style.opacity = entre(p, .5, .66); tuya.style.visibility = p > .5 ? '' : 'hidden';
      otras.forEach((b, i) => {
        const e = sale(entre(p, .34 + i * .045, .62 + i * .045)), l = LUGARES[i], k = .5 + .5 * e;
        b.style.opacity = entre(e, 0, .7); b.style.visibility = e ? '' : 'hidden';
        b.style.transform = `translate(${(W * (C.x + (l.x - C.x) * k - l.f / 2)).toFixed(1)}px, ${(H * (C.y + (l.y - C.y) * k - l.f / 2)).toFixed(1)}px) scale(${(.6 + .4 * e).toFixed(3)})`;
      });
    };
    const pide = () => { if (!pedido) pedido = requestAnimationFrame(pinta); };

    const espera = (img, ms) => Promise.race([img.decode().catch(() => {}), new Promise(r => setTimeout(r, ms))]);
    async function sumerge(b) {
      if (dentro) return;
      dentro = true;
      const id = b.dataset.mundo, l = LUGARES[otras.indexOf(b)];
      const capa = document.createElement('div'), img = new Image();
      capa.className = 'inmersion'; capa.dataset.mundo = id; capa.setAttribute('aria-hidden', 'true');
      img.alt = ''; ponFondo(img, id); capa.append(img);
      await espera(img, 2500);
      if (!quieto) {
        const pon = x => { capa.style.setProperty('--velo', x); capa.style.transform = marco(l.x + (.5 - l.x) * x, l.y + (.5 - l.y) * x, l.f + (1 - l.f) * x); capa.style.clipPath = `path('${orilla(W, H, 1 - x, otras.indexOf(b) + 2)}')`; };
        // Tres ondas salen de donde tocaste
        for (let i = 0; i < 3; i++) {
          const o = document.createElementNS('http://www.w3.org/2000/svg', 'svg'), t = document.createElementNS('http://www.w3.org/2000/svg', 'path');
          o.setAttribute('class', 'onda'); t.setAttribute('d', orilla(W, H, 1, otras.indexOf(b) + 2)); o.style.setProperty('--c', b.style.getPropertyValue('--c')); o.append(t); llegada.append(o);
          o.animate([{ transform: marco(l.x, l.y, l.f), opacity: .8 }, { transform: marco(l.x, l.y, l.f * 3.2), opacity: 0 }], { duration: 1100, delay: i * 170, easing: 'cubic-bezier(.2,.6,.3,1)', fill: 'both' }).finished.then(() => o.remove(), () => o.remove());
        }
        pon(0); llegada.append(capa); b.style.visibility = 'hidden';
        await new Promise(fin => {
          const t0 = performance.now(), DURA = 1150;
          const paso = t => {
            const x = Math.max(0, Math.min(1, (t - t0) / DURA)), s = x < .5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2;
            pon(s); titulo.style.opacity = 1 - entre(x, .1, .5);
            x < 1 ? requestAnimationFrame(paso) : fin();
          };
          requestAnimationFrame(paso);
        });
      }
      // Ya se ve solo el mundo nuevo: debajo, la página cambia de colores y vuelve a la llegada sin que se note
      ponMundo(id);
      const f = llegada.querySelector('img.llegada__fondo'); if (f) await espera(f, 2500);
      window.scrollTo({ top: 0, behavior: 'instant' });
      luz.classList.remove('on'); llena(); dentro = false; mide();
      if (!quieto) texto.animate([{ opacity: 0, transform: 'translateY(14px)' }, { opacity: 1, transform: 'none' }], { duration: 900, easing: 'ease-out' });
      capa.remove();
      const baja = llegada.querySelector('.llegada__baja'); if (baja) baja.focus({ preventScroll: true });
    }

    W = llegada.clientWidth; H = llegada.clientHeight;
    llena(); mide();
    window.addEventListener('scroll', pide, { passive: true });
    window.addEventListener('resize', () => { if (!dentro && (llegada.clientWidth !== W || llegada.clientHeight !== H)) mide(); });
    // Si el mundo se cambia en otra parte (Pruébalo aquí), las pozas lo siguen
    new MutationObserver(() => { if (!dentro && tuya.dataset.mundo !== window.Portada.mundo) { llena(); mide(); } }).observe(raiz, { attributes: true, attributeFilter: ['data-mundo'] });
  }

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
    musgo: {
      dark: { fondo: '#0e150f', fondo2: '#19221b', fondo3: '#2a352c', texto: '#e3e8e4', texto2: '#a6afa8', tenue: '#68716a', acento: '#a0cd91', acento2: '#b8a868', sobre_acento: '#080f0a', c1: '#ef8891', c2: '#91d099', c3: '#ebc07b', c4: '#a0cd91', c5: '#b8a868', c6: '#76c7d0' },
      light: { fondo: '#f2f6f3', fondo2: '#e4eae5', fondo3: '#cfd7d0', texto: '#1e2720', texto2: '#49534b', tenue: '#747d75', acento: '#3c642d', acento2: '#6a5a18', sobre_acento: '#f7f9f7', c1: '#ab2f3f', c2: '#306d3c', c3: '#845a0f', c4: '#3c642d', c5: '#6a5a18', c6: '#216970' }
    },
    glaciar: {
      dark: { fondo: '#101b21', fondo2: '#1b2930', fondo3: '#2c3c45', texto: '#e1e7eb', texto2: '#a2afb6', tenue: '#647178', acento: '#87d6e6', acento2: '#8ea8d8', sobre_acento: '#050f14', c1: '#ef8891', c2: '#91d099', c3: '#ebc07b', c4: '#87d6e6', c5: '#8ea8d8', c6: '#76c7d0' },
      light: { fondo: '#f0f6fa', fondo2: '#e1eaef', fondo3: '#cad7de', texto: '#19262d', texto2: '#44525a', tenue: '#6f7d84', acento: '#016372', acento2: '#435b85', sobre_acento: '#f5f9fb', c1: '#ab2f3f', c2: '#306d3c', c3: '#845a0f', c4: '#016372', c5: '#435b85', c6: '#216970' }
    },
    tinta: {
      dark: { fondo: '#070d1f', fondo2: '#101a30', fondo3: '#202c47', texto: '#e1e6f3', texto2: '#a2acc4', tenue: '#646f87', acento: '#7db4fc', acento2: '#ba97d5', sobre_acento: '#060c1e', c1: '#ef8891', c2: '#91d099', c3: '#ebc07b', c4: '#7db4fc', c5: '#ba97d5', c6: '#76c7d0' },
      light: { fondo: '#f1f5fe', fondo2: '#e1e9f9', fondo3: '#cad5ec', texto: '#1a2339', texto2: '#444f68', tenue: '#6f7a93', acento: '#30598f', acento2: '#6b4b82', sobre_acento: '#f6f8fd', c1: '#ab2f3f', c2: '#306d3c', c3: '#845a0f', c4: '#30598f', c5: '#6b4b82', c6: '#216970' }
    },
    ciruela: {
      dark: { fondo: '#170d1a', fondo2: '#251929', fondo3: '#392a3d', texto: '#eae4ec', texto2: '#b4a7b8', tenue: '#76697a', acento: '#dca3e5', acento2: '#db9190', sobre_acento: '#130916', c1: '#ef8891', c2: '#91d099', c3: '#ebc07b', c4: '#dca3e5', c5: '#db9190', c6: '#76c7d0' },
      light: { fondo: '#f9f3fa', fondo2: '#eee5f1', fondo3: '#dcd0e0', texto: '#2b1f2e', texto2: '#584a5c', tenue: '#827586', acento: '#724379', acento2: '#864445', sobre_acento: '#fbf7fc', c1: '#ab2f3f', c2: '#306d3c', c3: '#845a0f', c4: '#724379', c5: '#864445', c6: '#216970' }
    },
    arena: {
      dark: { fondo: '#18130d', fondo2: '#251f18', fondo3: '#383229', texto: '#e9e6e2', texto2: '#b1aba4', tenue: '#746e66', acento: '#eac582', acento2: '#dc9372', sobre_acento: '#110c07', c1: '#ef8891', c2: '#91d099', c3: '#ebc07b', c4: '#eac582', c5: '#dc9372', c6: '#76c7d0' },
      light: { fondo: '#f7f5f1', fondo2: '#ece8e2', fondo3: '#dad4cc', texto: '#28231c', texto2: '#554f47', tenue: '#7f7971', acento: '#725200', acento2: '#884627', sobre_acento: '#faf8f6', c1: '#ab2f3f', c2: '#306d3c', c3: '#845a0f', c4: '#725200', c5: '#884627', c6: '#216970' }
    },
    coral: {
      dark: { fondo: '#180d0d', fondo2: '#271919', fondo3: '#3b2a2a', texto: '#ece4e4', texto2: '#b8a8a8', tenue: '#7a6a6a', acento: '#fc9d91', acento2: '#cf92b4', sobre_acento: '#150a0a', c1: '#ef8891', c2: '#91d099', c3: '#ebc07b', c4: '#fc9d91', c5: '#cf92b4', c6: '#76c7d0' },
      light: { fondo: '#faf3f3', fondo2: '#f0e5e5', fondo3: '#e0d1d1', texto: '#2e2020', texto2: '#5b4b4b', tenue: '#867676', acento: '#873f37', acento2: '#7c4666', sobre_acento: '#fcf7f7', c1: '#ab2f3f', c2: '#306d3c', c3: '#845a0f', c4: '#873f37', c5: '#7c4666', c6: '#216970' }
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
      es: { w: ['Fondos abiertos', 'Fondos cerrados'], x: ['Panel abierto', 'Panel cerrado'], a: ['Pozas abiertas: elige con 1, 2 o 3', 'Pozas cerradas'],
        ws: n => `Escritorio ${n}`, aqui: 'aquí estás', calma: 'en calma', v: n => n === 1 ? '1 ventana' : `${n} ventanas`, l: ['Bloqueado', 'Desbloqueado'],
        t: n => `Terminal ${n} de 3`, t0: 'Terminales cerradas', esc: 'Todo cerrado', modo: ['Modo claro', 'Modo oscuro'], musica: 'Marea lenta · Remanso',
        isla: ['Isla abierta', 'Isla cerrada'], tabs: ['Ahora', 'Bandeja', 'Control', 'Calendario'],
        shelf: ['https://github.com/Alejandro11R/remanso', 'remanso revisar', 'paleta.json'], cal: 'Hoy',
        estilos: [['notch', 'Notch'], ['vidrio', 'Vidrio'], ['pildora', 'Píldora']],
        lyric: '«Quietud en la marea, luz sobre el cristal…»', copiado: '✓ Copiado' },
      en: { w: ['Wallpapers open', 'Wallpapers closed'], x: ['Panel open', 'Panel closed'], a: ['Pools open: choose with 1, 2 or 3', 'Pools closed'],
        ws: n => `Desktop ${n}`, aqui: 'you are here', calma: 'calm', v: n => n === 1 ? '1 window' : `${n} windows`, l: ['Locked', 'Unlocked'],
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

    // Las pozas (A): tres escritorios de verdad, cada uno con sus ventanas. Tocar una te lleva a ella
    const pozas = demo.querySelector('.demo__pozas'), puntos = [...demo.querySelectorAll('.demo__isla--ws i')];
    const quieto = matchMedia('(prefers-reduced-motion: reduce)'), SUAVE = 'cubic-bezier(.2, .8, .2, 1)';
    const guardadas = [[], plantilla ? [plantilla.content.children[1].cloneNode(true)] : [], []];
    let ws = 0, zambulle = null;
    const llenaPozas = () => {
      const lado = [0, 1, 2].filter(i => i !== ws);
      pozas.replaceChildren(...[0, 1, 2].map(i => {
        const suyas = i === ws ? [...ventanas.children] : guardadas[i], p = document.createElement('div');
        p.className = 'demo__poza' + (i === ws ? ' demo__poza--aqui' : i === lado[0] ? ' demo__poza--izq' : ' demo__poza--der'); p.dataset.ws = i;
        p.innerHTML = `<div class="demo__agua"><img src="${img.currentSrc || img.src}" alt=""><div class="demo__mini"><div class="demo__ventanas" data-n="${suyas.length}"></div></div></div><p><b>${i + 1}</b> ${i === ws ? AVISO.aqui + ' · ' : ''}${suyas.length ? AVISO.v(suyas.length) : AVISO.calma}</p>`;
        p.querySelector('.demo__ventanas').append(...suyas.map(v => { const c = v.cloneNode(true); c.removeAttribute('style'); return c; }));
        return p;
      }));
    };
    const cierraPozas = () => { if (zambulle) { zambulle.cancel(); zambulle = null; } pozas.classList.remove('se-hunde'); pon('a', pozas, false); };
    const irA = i => {
      const p = pozas.querySelector(`[data-ws="${i}"]`); if (pozas.hidden || zambulle || !p) return;
      if (i !== ws) {
        guardadas[ws] = [...ventanas.children]; ventanas.replaceChildren(...guardadas[i]); guardadas[i] = [];
        ventanas.dataset.n = String(ventanas.children.length); ws = i; puntos.forEach((x, k) => x.classList.toggle('on', k === ws));
      }
      avisa(AVISO.ws(i + 1));
      if (quieto.matches || !pozas.animate) { cierraPozas(); return; }
      // Te hundes en la que tocaste: crece hasta llenar la pantalla y deja ver su escritorio
      const a = p.querySelector('.demo__agua').getBoundingClientRect(), b = pozas.getBoundingClientRect(), s = b.width / a.width;
      const x = b.left + b.width / 2 - a.left - a.width / 2, y = b.top + b.height / 2 - a.top - a.height / 2;
      pozas.style.transformOrigin = `${a.left + a.width / 2 - b.left}px ${a.top + a.height / 2 - b.top}px`;
      pozas.classList.add('se-hunde');
      zambulle = pozas.animate([{ transform: 'none', opacity: 1 }, { opacity: 1, offset: .55 }, { transform: `translate(${x}px, ${y}px) scale(${s})`, opacity: 0 }], { duration: 520, easing: SUAVE });
      zambulle.onfinish = cierraPozas;
    };
    if (pozas) pozas.addEventListener('click', e => { const p = e.target.closest('.demo__poza'); if (p) irA(Number(p.dataset.ws)); else { cierraPozas(); avisa(AVISO.a[1]); } });

    function pulsa(k) {
      const t = tecla(k);
      if (t) { t.classList.add('pulsa'); setTimeout(() => t.classList.remove('pulsa'), 140); }
      if (k === 'w') { clearTimeout(cierraElige); abreCierra('w', elige); }
      else if (k === 'x') abreCierra('x', panel, llenaPanel);
      else if (k === 'l') abreCierra('l', bloqueo, llenaBloqueo);
      else if (k === 't') { claro = !claro; pinta(); avisa(AVISO.modo[claro ? 0 : 1]); }
      else if (k === 'm' || k === 'i') alternaIsla();
      else if (k === 'enter') { terminal(); if (!pozas.hidden) llenaPozas(); }
      else if (k === 'a') { if (pozas.hidden) abreCierra('a', pozas, llenaPozas); else if (!zambulle) { cierraPozas(); avisa(AVISO.a[1]); } }
      else if (k === '1' || k === '2' || k === '3') irA(Number(k) - 1);
      else if (k === 'escape') {
        clearTimeout(cierraElige); cierraPozas(); pon('w', elige, false); pon('x', panel, false); pon('l', bloqueo, false);
        if (islaDin) islaDin.hidden = true;
        ventanas.replaceChildren(); ventanas.dataset.n = '0'; avisa(AVISO.esc);
      }
    }
    window.Portada.tecla = pulsa;
    const hayAbierto = () => !elige.hidden || !pozas.hidden || !panel.hidden || !bloqueo.hidden || (islaDin && !islaDin.hidden) || ventanas.children.length > 0;
    // El teclado de verdad también, pero solo con Pruébalo aquí a la vista y sin pisar nada:
    // ni atajos del navegador (Ctrl/Alt/Meta), ni campos de texto, ni Enter sobre un enlace o un botón
    const seccion = document.getElementById('prueba');
    document.addEventListener('keydown', e => {
      const k = (e.key || '').toLowerCase();
      if (!(['w', 'x', 'l', 't', 'm', 'i', 'a', 'enter', 'escape'].includes(k) || (!pozas.hidden && ['1', '2', '3'].includes(k))) || e.ctrlKey || e.altKey || e.metaKey || e.defaultPrevented) return;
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

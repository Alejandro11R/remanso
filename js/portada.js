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
  function ponMundo(id) {
    const P = window.REMANSO_PALETAS && window.REMANSO_PALETAS[id];
    if (!P) return false;
    const d = P.dark;
    for (const [v, k] of [['fondo', 'fondo'], ['fondo2', 'fondo2'], ['acento', 'acento'], ['texto', 'texto'], ['tenue', 'tenue']]) raiz.style.setProperty('--m-' + v, d[k]);
    raiz.dataset.mundo = id; window.Portada.mundo = id;
    raiz.dataset.silueta = SILUETAS[id] || 'lomas';
    raiz.style.setProperty('--m-imagen', `url(/remanso/img/fondos/${id}-1600.webp)`);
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

  const quieto = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const hayIO = 'IntersectionObserver' in window;

  // ------------------------------------------------------------ Cada pantalla aparece una vez
  const pantallas = document.querySelectorAll('.pantalla, .final');
  if (hayIO && !quieto) {
    const io = new IntersectionObserver(es => es.forEach(e => {
      if (e.isIntersecting) { e.target.classList.add('vista'); io.unobserve(e.target); }
    }), { threshold: 0.12 });
    pantallas.forEach(s => io.observe(s));
  } else pantallas.forEach(s => s.classList.add('vista'));

  // ------------------------------------------------------------ Cambia el fondo, cambia todo (solo esta pantalla)
  const demo = document.querySelector('[data-demo]');
  const PAL = window.REMANSO_PALETAS;
  if (demo && PAL) {
    const img = demo.querySelector('.demo__fondo');
    const botones = demo.querySelectorAll('button[data-fondo]');
    const modo = demo.querySelector('button[data-modo]');
    let fondo = '07-sea', claro = false;
    const pinta = () => {
      const p = (PAL[fondo] || PAL['07-sea'])[claro ? 'light' : 'dark'];
      for (const k in p) demo.style.setProperty('--d-' + k, p[k]);
      if (img && !img.src.includes(`/${fondo}.webp`)) {
        img.srcset = `img/fondos/${fondo}-480.webp 480w, img/fondos/${fondo}.webp 960w`; img.src = `img/fondos/${fondo}.webp`;
      }
      botones.forEach(b => b.setAttribute('aria-pressed', String(b.dataset.fondo === fondo)));
      if (modo) {
        // El texto queda fijo ("Modo claro"); aria-pressed dice si está puesto
        modo.dataset.modo = claro ? 'light' : 'dark'; modo.setAttribute('aria-pressed', String(claro));
      }
    };
    botones.forEach(b => b.addEventListener('click', () => { fondo = b.dataset.fondo; pinta(); }));
    if (modo) modo.addEventListener('click', () => { claro = !claro; pinta(); });
  }

  // ------------------------------------------------------------ Así se mueve: una pestaña por video
  const video = document.getElementById('video');
  const pestanas = [...document.querySelectorAll('[data-video]')];
  const elige = (b, enfocar) => {
    pestanas.forEach(x => { const si = x === b; x.setAttribute('aria-selected', si); x.tabIndex = si ? 0 : -1; });
    if (enfocar) b.focus();
    const n = `video/${b.dataset.video}-${lang}`;
    video.pause();
    video.poster = `${n}.jpg`;
    video.setAttribute('aria-label', b.textContent.trim());
    video.querySelectorAll('source').forEach(s => { s.src = `${n}.${s.type.split('/')[1]}`; });
    video.load();
    video.play().catch(() => {});
  };
  pestanas.forEach((b, i) => {
    b.addEventListener('click', () => elige(b));
    b.addEventListener('keydown', e => {   // flechas entre pestañas, como en cualquier lista de pestañas
      const d = { ArrowRight: 1, ArrowLeft: -1 }[e.key];
      if (d) { e.preventDefault(); elige(pestanas[(i + d + pestanas.length) % pestanas.length], true); }
    });
  });

  // ------------------------------------------------------------ Los enlaces de la página vieja (README, videos) llegan a su parte
  const VIEJOS = { escritorio: 'movimiento', isla: 'barra', notas: 'panel', rendimiento: 'liviano', atajos: 'atajos', preguntas: 'preguntas', top: 'llegada' };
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
      await wait(300);
      for (let i = 1; i <= full.length; i++) { vis.textContent = full.slice(0, i); hid.textContent = full.slice(i); await wait(16); }
      for (const line of lines) { await wait(line.dataset.wait ? Number(line.dataset.wait) : 140); line.classList.add('is-on'); }
    }, { threshold: 0.45 });
    io.observe(pre);
  }
})();

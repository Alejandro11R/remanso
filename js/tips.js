// Tips de terminal: la terminal repite la salida real que dio cada comando en el portátil (Celeron N4020) al grabar el Short.
// No es un Linux de verdad: lo que no está grabado lo dice. Cada tip aparece solo después de su fecha de publicación (12:00, hora de Colombia);
// con ?todos en la dirección se ven también los programados.
(() => {
  const $ = (s, r = document) => r.querySelector(s), raiz = document.documentElement;
  const quieto = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const SHORTS = 'https://www.youtube.com/@contentlinux/shorts';

  const TIPS = window.REMANSO_TIPS || [];

  // ---------- Idioma: el de la página (tips.html o tips-en.html) ----------
  const idi = raiz.lang === 'en' ? 'en' : 'es';
  const L = (es, en) => idi === 'es' ? es : en;
  const fechaTxt = f => new Date(f + 'T12:00:00Z').toLocaleDateString(L('es-CO', 'en-US'), { day: 'numeric', month: 'short', timeZone: 'UTC' });   // el día del calendario, tal cual

  // ---------- Cuáles ya salieron ----------
  const todos = new URLSearchParams(location.search).has('todos'), ahora = Date.now();
  const sale = t => Date.parse(t.fecha + 'T12:00:00-05:00');
  const lista = TIPS.filter(t => todos || sale(t) <= ahora).sort((a, b) => sale(b) - sale(a));
  const nuevo = t => ahora - sale(t) < 3 * 864e5 && sale(t) <= ahora;
  const norma = s => s.trim().replace(/\s+/g, ' ').toLowerCase();
  const nombreCmd = t => t.copia && !t.tecla ? t.alias[0] : t.tit;   // lo que se escribe para llamarlo

  // ---------- Terminal ----------
  const cuerpo = $('#cuerpo'), entrada = $('#entrada'), input = $('#cmd-in'), fantasma = $('#fantasma'), cwdEl = $('#cwd'), saltar = $('#saltar'), aviso = $('#aviso');
  let corrida = 0, rapido = false, actual = null, cwd = '~', hist = [], hi = 0;
  const espera = ms => new Promise(r => setTimeout(r, rapido || quieto ? 0 : ms));
  const parte = p => { if (typeof p === 'string') return document.createTextNode(p); const s = document.createElement('span'); s.className = 'o-' + p[0]; s.textContent = p[1]; return s; };
  function linea(l, cls) { const d = document.createElement('div'); if (cls) d.className = cls; (typeof l === 'string' ? [l] : l).forEach(p => d.append(parte(p))); cuerpo.append(d); while (cuerpo.childElementCount > 400) cuerpo.firstElementChild.remove(); return d; }
  function lineaPrompt(dir) { const d = linea([]); d.className = 'lin-pr'; const pf = document.createElement('span'), c = document.createElement('span'), b = document.createElement('b'), t = document.createElement('span'); pf.className = 'pfx'; c.className = 'cwd'; c.textContent = dir; b.textContent = '❯'; pf.append(c, ' ', b, ' '); d.append(pf, t); return t; }
  const abajo = () => { cuerpo.scrollTop = cuerpo.scrollHeight; };
  function ponCwd(d) { cwd = d; cwdEl.textContent = d; }
  let escribiendo = false;
  function modoDemo(on) { const enSaltar = document.activeElement === saltar; entrada.hidden = on; saltar.hidden = !on; if (!on) { ponCwd(cwd); if (escribiendo) input.focus({ preventScroll: true }); else if (enSaltar) $('#terminal').focus({ preventScroll: true }); escribiendo = false; } }

  async function reproduce(tip) {
    const id = ++corrida; rapido = false; actual = tip; ficha(tip); marca(tip); modoDemo(true);
    cuerpo.querySelectorAll('.cursor, .ttecla').forEach(e => e.remove());
    if (cuerpo.childElementCount) linea('');
    linea([['d', `# ${tip.tit} · ${L('grabado el', 'recorded on')} ${fechaTxt(tip.grabado)}`]]);
    let dir = tip.cwd, txt = lineaPrompt(dir), texto = '', busca = null;
    const cursor = document.createElement('span'); cursor.className = 'cursor';
    // En la búsqueda de Ctrl + R bash cambia la línea entera: muestra lo buscado y la coincidencia más reciente del historial de la demo
    const pinta = () => { const pf = txt.previousElementSibling; if (busca !== null) { const m = busca ? [...(tip.hist || [])].reverse().find(h => h.includes(busca)) || '' : ''; pf.hidden = true; txt.textContent = `(reverse-i-search)\`${busca}': ${m}`; txt.after(cursor); abajo(); return m; } pf.hidden = false; txt.textContent = texto; txt.after(cursor); abajo(); return texto; };
    pinta();
    for (const [que, a, b] of tip.pasos) {
      if (id !== corrida) return;
      if (que === 't') { const paso = Math.max(14, Math.min(55, 900 / a.length)); for (const ch of a) { if (id !== corrida) return; texto += ch; pinta(); await espera(paso + (ch === ' ' ? 30 : 0)); } await espera(250); }
      else if (que === 'k') { const k = document.createElement('span'); k.className = 'ttecla'; k.textContent = a; cursor.after(k); txt.after(cursor); abajo(); await espera(750); k.remove(); }
      else if (que === 'set') { texto = a; pinta(); await espera(250); }
      else if (que === 'pausa') await espera(a);
      else if (que === 'rs') { busca = ''; pinta(); await espera(300); for (const ch of a) { busca += ch; pinta(); await espera(140); } }
      else if (que === 'cancel') { busca = null; texto = ''; txt.parentElement.remove(); txt = lineaPrompt(dir); pinta(); await espera(300); }
      else if (que === 'lista') { cursor.remove(); for (const l of a) linea(l); txt = lineaPrompt(dir); pinta(); await espera(700); }
      else if (que === 'enter') {
        if (busca !== null) { const m = pinta(); busca = null; txt.parentElement.remove(); txt = lineaPrompt(dir); texto = m; }
        cursor.remove(); txt.textContent = texto; texto = '';
        await espera(220);
        for (const l of a) { if (id !== corrida) return; linea(l); abajo(); await espera(a.length > 12 ? 16 : 45); }
        if (b) dir = b;
        await espera(380); txt = lineaPrompt(dir); pinta();
      }
    }
    if (id !== corrida) return;
    cursor.remove(); txt.parentElement.remove(); ponCwd(dir); modoDemo(false); abajo();
    aviso.textContent = L(`Listo: ${tip.tit}. ${tip.es}`, `Done: ${tip.tit}. ${tip.en}`);
  }
  saltar.addEventListener('click', () => { rapido = true; });

  // Lo que escribe la persona
  const ALIAS = []; lista.forEach(t => t.alias.forEach(a => ALIAS.push([norma(a), t])));
  const NOMBRES = [...lista.map(nombreCmd), 'ayuda', 'clear'];
  function sugiere() { const v = input.value; const m = v && NOMBRES.find(n => n.toLowerCase().startsWith(v.toLowerCase()) && n.length > v.length); fantasma.innerHTML = ''; if (m) { const i = document.createElement('i'); i.textContent = v; fantasma.append(i, m.slice(v.length)); } return m; }
  function ejecuta(v) {
    const n = norma(v); if (!n) { lineaPrompt(cwd).textContent = ''; abajo(); return; }
    hist.push(v); hi = hist.length;
    if (n === 'clear' || n === 'limpiar') { cuerpo.textContent = ''; return; }
    if (cuerpo.childElementCount) linea('');
    const eco = lineaPrompt(cwd); eco.textContent = v;
    if (n === 'ayuda' || n === 'help' || n === 'ls') {
      linea([['d', L('# Comandos que tengo grabados (el más nuevo primero):', '# Commands I have recorded (newest first):')]]);
      lista.forEach(t => linea([['c', nombreCmd(t).padEnd(24)], ['d', t.tit === nombreCmd(t) ? '' : t.tit]]));
      abajo(); return;
    }
    const tip = (ALIAS.find(([a]) => a === n) || [])[1];
    if (tip) { escribiendo = true; reproduce(tip); return; }
    const pal = n.split(' ')[0], cerca = lista.find(t => t.alias.some(a => norma(a).split(' ')[0] === pal));
    if (cerca) linea([['y', `tips: "${v}" `], L('no lo grabé así. Prueba: ', "isn't recorded like that. Try: "), ['c', nombreCmd(cerca)]]);
    else { linea([['y', `tips: "${v}" `], L('todavía no está en los tips.', "isn't in the tips yet.")]); linea([['d', L('# Esto no es un Linux de verdad: solo repite lo que salió en mi equipo. Escribe ayuda para ver la lista.', "# This isn't a real Linux: it only replays what came out on my computer. Type help to see the list.")]]); }
    abajo();
  }
  input.addEventListener('input', sugiere);
  input.addEventListener('keydown', e => {
    if (e.key === 'Enter') { e.preventDefault(); const v = input.value; input.value = ''; sugiere(); ejecuta(v); }
    else if ((e.key === 'Tab' && !e.shiftKey) || (e.key === 'ArrowRight' && input.selectionStart === input.value.length)) { const m = sugiere(); if (m) { e.preventDefault(); input.value = m; sugiere(); } else if (e.key === 'Tab' && input.value) e.preventDefault(); }
    else if (e.key === 'ArrowUp' && hist.length) { e.preventDefault(); hi = Math.max(0, hi - 1); input.value = hist[hi]; sugiere(); }
    else if (e.key === 'ArrowDown' && hist.length) { e.preventDefault(); hi = Math.min(hist.length, hi + 1); input.value = hist[hi] || ''; sugiere(); }
    else if (e.key === 'l' && e.ctrlKey) { e.preventDefault(); cuerpo.textContent = ''; }
  });
  cuerpo.addEventListener('click', () => { if (!entrada.hidden && !getSelection().toString()) input.focus({ preventScroll: true }); });
  // Enter o Esc durante una demo la terminan al instante (el Enter que la lanzó viene del campo y no cuenta)
  document.addEventListener('keydown', e => { if (e.target === input || !entrada.hidden || e.ctrlKey || e.metaKey || e.altKey) return; if (e.key === 'Escape' || (e.key === 'Enter' && $('#terminal').contains(document.activeElement))) rapido = true; });

  // ---------- Ficha, botones y lista ----------
  const copiar = $('#copiar'), verShort = $('#ver-short'), verTiktok = $('#ver-tiktok'), COPIAR = copiar.textContent;
  function ficha(t) {
    $('#tip-fecha').textContent = `${L('Tip del', 'Tip from')} ${fechaTxt(t.fecha)}`;
    $('#tip-nuevo').hidden = !nuevo(t);
    $('#tip-tit').textContent = t.tit; $('#tip-que').textContent = L(t.es, t.en);
    $('#tip-cmd').hidden = !t.copia; $('#tip-copia').textContent = t.copia || '';
    verShort.href = t.short || SHORTS;
    // El mismo tip en TikTok, si salió allá (los del video largo no)
    if (verTiktok) { verTiktok.hidden = !t.tiktok; if (t.tiktok) verTiktok.href = t.tiktok; }
    verShort.textContent = t.largo ? L('Ver en el video', 'Watch it in the video') : t.short ? L('Ver el Short', 'Watch the Short') : L('Ver los Shorts', 'Watch the Shorts');
  }
  copiar.addEventListener('click', async () => {
    const t = actual; if (!t || !t.copia) return; let ok = false;
    try { await navigator.clipboard.writeText(t.copia); ok = true; } catch (e) {}
    copiar.textContent = ok ? copiar.dataset.listo : COPIAR; aviso.textContent = ok ? `${copiar.dataset.listo}: ${t.copia}` : t.copia;
    clearTimeout(copiar.t); copiar.t = setTimeout(() => { copiar.textContent = COPIAR; }, 2200);
  });
  function marca(t) { document.querySelectorAll('#tgrid button').forEach(c => c.setAttribute('aria-current', c.dataset.id === t.id)); }
  function construye() {
    const rej = $('#tgrid'); rej.textContent = '';
    lista.forEach(t => {
      const li = document.createElement('li'), b = document.createElement('button'); b.type = 'button'; b.dataset.id = t.id; b.setAttribute('aria-current', actual === t);
      const f = document.createElement('span'); f.className = 'tarjeta__fecha'; f.textContent = fechaTxt(t.fecha);
      if (nuevo(t)) { const n = document.createElement('b'); n.textContent = L('NUEVO', 'NEW'); f.append(n); }
      if (sale(t) > ahora) { const n = document.createElement('b'); n.textContent = L('PROGRAMADO', 'SCHEDULED'); f.append(n); }
      const c = document.createElement('span'); c.className = 'tarjeta__tit'; c.textContent = t.tit;
      const q = document.createElement('span'); q.className = 'tarjeta__que'; q.textContent = L(t.es, t.en);
      b.append(f, c, q); b.onclick = () => { history.replaceState(null, '', '#' + t.id); elige(t.id); subir(); };
      li.append(b); rej.append(li);
    });
  }
  construye();

  // ---------- El buscador y filtros por tema ----------
  const normaliza = x => x.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().trim().replace(/\s+/g, ' ');
  const catDe = t => {
    if (['pacnew', 'huerfanos'].includes(t.id)) return 'arch';
    if (['startenable', 'tiempo', 'secureboot', 'blame'].includes(t.id)) return 'sistema';
    return 'terminal';
  };
  const CATS = [['', L('Todos', 'All')], ['terminal', 'Terminal'], ['arch', 'Arch'], ['sistema', L('Sistema', 'System')]];
  let catActiva = '';
  const buscar = $('#buscar'), sinRes = $('#sin-resultados'), cuenta = $('#todos-cuenta'), filtros = $('#filtros');
  const filtrar = () => {
    const q = normaliza(buscar.value); let hay = 0;
    document.querySelectorAll('#tgrid li').forEach(li => {
      const t = lista.find(x => x.id === li.firstChild.dataset.id);
      const okCat = !catActiva || catDe(t) === catActiva;
      const okTxt = !q || normaliza([t.tit, ...t.alias, L(t.es, t.en)].join(' ')).includes(q);
      const si = okCat && okTxt;
      li.hidden = !si; if (si) hay++;
    });
    if (cuenta) cuenta.textContent = hay === 1 ? '1 tip' : `${hay} tips`;
    sinRes.hidden = hay > 0;
  };
  if (filtros) {
    CATS.forEach(([id, label]) => {
      const b = document.createElement('button');
      b.type = 'button'; b.textContent = label; b.dataset.cat = id;
      b.setAttribute('aria-pressed', String(id === catActiva));
      b.addEventListener('click', () => {
        catActiva = id;
        filtros.querySelectorAll('button').forEach(x => x.setAttribute('aria-pressed', String(x.dataset.cat === id)));
        filtrar();
      });
      filtros.append(b);
    });
  }
  buscar.addEventListener('input', filtrar);
  filtrar();
  linea([['d', L('# Terminal de tips · escribe un comando, pulsa Tab para completar o escribe ayuda.', '# Tips terminal · type a command, press Tab to complete or type help.')]]);
  // ---------- Cuál se ve: el del enlace (tips.html#id) o el más nuevo ----------
  // elige(id) pone ese tip arriba y lo reproduce; da false si no existe o todavía no sale
  function elige(id, { reproducir = true } = {}) {
    const t = lista.find(x => x.id === id); if (!t) return false;
    actual = t; ficha(t); marca(t); if (reproducir && arrancada) reproduce(t);
    return true;
  }
  // El id del enlace, perdonando lo que le pasa a un enlace copiado: mayúsculas, espacios, ?si=… o un % roto
  const delEnlace = () => { let h = location.hash.slice(1); try { h = decodeURIComponent(h); } catch (e) { return ''; } return h.trim().toLowerCase().split(/[?&/\s]/)[0]; };
  const subir = () => $('#tip').scrollIntoView({ behavior: quieto ? 'auto' : 'smooth', block: 'start' });
  let arrancada = false;
  if (lista.length) {
    if (!elige(delEnlace())) elige(lista[0].id);
    // La primera vez se reproduce sola, cuando la terminal está a la vista
    const ini = () => { arrancada = true; reproduce(actual); };
    if ('IntersectionObserver' in window) { const o = new IntersectionObserver(es => { if (es[0].isIntersecting) { o.disconnect(); setTimeout(ini, quieto ? 0 : 500); } }, { threshold: .4 }); o.observe($('#terminal')); } else ini();
    // Otro enlace con la página abierta (o atrás/adelante en el navegador)
    window.addEventListener('hashchange', () => { if (!elige(delEnlace())) elige(lista[0].id); subir(); });
    // Los enlaces de la misma página (Tips, Todos los tips ↓) solo bajan o suben: el enlace del tip (#id) se queda
    document.querySelectorAll('a[href^="#"]').forEach(a => a.addEventListener('click', e => {
      const destino = document.getElementById(a.getAttribute('href').slice(1)); if (!destino) return;
      e.preventDefault(); destino.scrollIntoView({ behavior: quieto ? 'auto' : 'smooth', block: 'start' });
    }));
  }
  window.Tips = { elige, publicados: () => lista.map(t => t.id), normaliza };
})();

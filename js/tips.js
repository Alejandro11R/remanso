// Tips de terminal: la terminal repite la salida real que dio cada comando en el portátil (Celeron N4020) al grabar el Short.
// No es un Linux de verdad: lo que no está grabado lo dice. Cada tip aparece solo después de su fecha de publicación (12:00, hora de Colombia);
// con ?todos en la dirección se ven también los programados.
(() => {
  const $ = (s, r = document) => r.querySelector(s), raiz = document.documentElement;
  const lee = k => { try { return localStorage.getItem(k); } catch (e) { return null; } }, guarda = (k, v) => { try { localStorage.setItem(k, v); } catch (e) {} };
  const quieto = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const SHORTS = 'https://www.youtube.com/@contentlinux/shorts';

  const TIPS = window.REMANSO_TIPS || [];

  // ---------- Textos ----------
  const EN = { skip: 'Skip to the terminal', pages: 'Pages', navDesk: 'Desktop', navTips: 'Tips', navAll: 'All tips', h1: 'Terminal tips with', h1b: 'the real output from my Linux',
    sub: 'Type a command or pick one. The terminal replays what came out on my Celeron N4020 laptop the day I recorded the video: nothing made up, nothing sped up.',
    dato: 'tested tips · a new one every Tuesday and Thursday', try: 'Try', tryLabel: 'Try a command', termTit: 'REAL TERMINAL · BASH ON CACHYOS', skipDemo: 'Skip', inLabel: 'Type a command',
    hint1: 'Enter runs it', helpWord: 'help', hint2: 'completes', hint3: 'history', hint4: 'type', copy: 'Copy the command', watch: 'Watch the Short', allT: 'Every tip, newest first',
    allP: 'Each one was a Short. Tap it and the terminal above replays it.', folT: 'A new tip every Tuesday and Thursday', folP: 'I post them as Shorts on @contentlinux. If a command helped you, tell me in the comments what you got.',
    yt: 'Follow on YouTube', desk: 'See my Hyprland desktop', links: 'Links', code: 'See the code', leg: 'The outputs come from my computer: on yours the numbers and names may differ.', fon: 'Fonts: Fraunces, Figtree and JetBrains Mono (OFL).',
    inst: 'Install', instFull: 'Install Remanso', navTerm: 'The terminal', navFollow: 'Follow the channel', menuOpen: 'Open menu', themeLabel: 'Switch between dark and light mode' };
  const ES = {}; document.querySelectorAll('[data-t]').forEach(e => ES[e.dataset.t] = e.textContent);
  let idi = lee('idioma') || (/^es/i.test(navigator.language || '') ? 'es' : 'en');
  const L = (es, en) => idi === 'es' ? es : en;
  const fechaTxt = f => new Date(f + 'T12:00:00-05:00').toLocaleDateString(L('es-CO', 'en-US'), { day: 'numeric', month: 'short', timeZone: 'America/Bogota' });

  // ---------- Tema de la portada ----------
  const fondoFoto = () => { const w = raiz.dataset.wallpaper || '07-sea'; const img = $('#t-fondo'); if (!img.src.endsWith(`/${w}.webp`)) img.src = `img/fondos/${w}.webp`; };
  fondoFoto();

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
  const copiar = $('#copiar'), verShort = $('#ver-short');
  function ficha(t) {
    $('#ficha-meta').textContent = `${L('Salió el', 'Posted')} ${fechaTxt(t.fecha)} · ${L('grabado en mi Celeron N4020', 'recorded on my Celeron N4020')}`;
    $('#ficha-tit').textContent = t.tit; $('#ficha-que').textContent = L(t.es, t.en);
    copiar.hidden = !t.copia; verShort.href = t.short || SHORTS; $('span', verShort).textContent = t.largo ? L('Ver en el video', 'Watch it in the video') : t.short ? L(ES.watch, EN.watch) : L('Ver los Shorts', 'Watch the Shorts');
  }
  copiar.addEventListener('click', async () => {
    const t = actual; if (!t || !t.copia) return; let ok = false;
    try { await navigator.clipboard.writeText(t.copia); ok = true; } catch (e) {}
    const s = $('span', copiar); s.textContent = ok ? L('Copiado: ', 'Copied: ') + t.copia : t.copia; aviso.textContent = s.textContent;
    clearTimeout(copiar.t); copiar.t = setTimeout(() => s.textContent = L(ES.copy, EN.copy), 2200);
  });
  function marca(t) { document.querySelectorAll('.tchip').forEach(c => c.setAttribute('aria-pressed', c.dataset.id === t.id)); document.querySelectorAll('.tip').forEach(c => c.setAttribute('aria-current', c.dataset.id === t.id)); }
  function construye() {
    const chips = $('#chips'); chips.textContent = '';
    lista.slice(0, 6).forEach(t => { const b = document.createElement('button'); b.type = 'button'; b.className = 'tchip'; b.dataset.id = t.id; b.textContent = t.tit; b.setAttribute('aria-pressed', actual === t); b.onclick = () => reproduce(t); chips.append(b); });
    const rej = $('#tgrid'); rej.textContent = '';
    lista.forEach(t => {
      const li = document.createElement('li'), b = document.createElement('button'); b.type = 'button'; b.className = 'tip'; b.dataset.id = t.id; b.setAttribute('aria-current', actual === t);
      const f = document.createElement('span'); f.className = 'tip-fecha'; f.textContent = fechaTxt(t.fecha);
      if (nuevo(t)) { const n = document.createElement('span'); n.className = 'nuevo'; n.textContent = L('NUEVO', 'NEW'); f.append(n); }
      if (sale(t) > ahora) { const n = document.createElement('span'); n.className = 'nuevo'; n.textContent = L('PROGRAMADO', 'SCHEDULED'); f.append(n); }
      const c = document.createElement('span'); c.className = 'tip-cmd'; c.textContent = t.tit;
      const q = document.createElement('span'); q.className = 'tip-que'; q.textContent = L(t.es, t.en);
      b.append(f, c, q); b.onclick = () => { $('#terminal').scrollIntoView({ behavior: quieto ? 'auto' : 'smooth', block: 'center' }); reproduce(t); };
      li.append(b); rej.append(li);
    });
    $('#n-tips').textContent = lista.length;
  }
  function ponIdioma() {
    raiz.lang = idi;
    document.querySelectorAll('[data-t]').forEach(e => e.textContent = (idi === 'es' ? ES : EN)[e.dataset.t] ?? e.textContent);
    document.querySelectorAll('[data-t-label]').forEach(e => e.setAttribute('aria-label', idi === 'es' ? e.dataset.es : EN[e.dataset.tLabel]));
    $('#bidi span').textContent = L('English', 'Español'); $('#bidi').setAttribute('aria-label', L('Switch to English', 'Cambiar a español'));
    document.title = L('Tips de terminal con la salida real de mi Linux · Remanso', 'Terminal tips with the real output from my Linux · Remanso');
    document.querySelectorAll('[data-home]').forEach(a => a.setAttribute('href', (idi === 'es' ? './' : 'en.html') + a.dataset.home));
    const tl = $('[data-theme-label]'); if (tl) tl.textContent = raiz.dataset.mode === 'light' ? L('Claro', 'Light') : L('Oscuro', 'Dark');
    construye(); if (actual) ficha(actual);
  }
  $('#bidi').onclick = () => { idi = L('en', 'es'); guarda('idioma', idi); ponIdioma(); };

  document.querySelectorAll('[data-t-label]').forEach(e => e.dataset.es = e.getAttribute('aria-label'));
  ponIdioma();
  linea([['d', L('# Terminal de tips · escribe un comando, pulsa Tab para completar o escribe ayuda.', '# Tips terminal · type a command, press Tab to complete or type help.')]]);
  if (lista.length) {
    ficha(lista[0]); actual = lista[0]; marca(lista[0]);
    // La primera vez se reproduce sola el tip más nuevo, cuando la terminal está a la vista
    const ini = () => reproduce(lista[0]);
    if ('IntersectionObserver' in window) { const o = new IntersectionObserver(es => { if (es[0].isIntersecting) { o.disconnect(); setTimeout(ini, quieto ? 0 : 500); } }, { threshold: .4 }); o.observe($('#terminal')); } else ini();
  }
})();

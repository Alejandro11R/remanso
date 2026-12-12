// Tips de terminal: la terminal repite la salida real que dio cada comando en el portátil (Celeron N4020) al grabar el Short.
// No es un Linux de verdad: lo que no está grabado lo dice. Cada tip aparece solo después de su fecha de publicación (12:00, hora de Colombia);
// con ?todos en la dirección se ven también los programados.
(() => {
  const $ = (s, r = document) => r.querySelector(s), raiz = document.documentElement;
  const lee = k => { try { return localStorage.getItem(k); } catch (e) { return null; } }, guarda = (k, v) => { try { localStorage.setItem(k, v); } catch (e) {} };
  const quieto = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const SHORTS = 'https://www.youtube.com/@contentlinux/shorts';

  // ---------- Salidas reales ----------
  // Una línea es texto o una lista de partes; una parte es texto o [clase, texto] (r rojo, v verde, y amarillo, c cian, m rosa, d tenue, b negrita, u subrayado, h coincidencia).
  const tldrEj = (desc, cmd, args) => [['  ', ['v', desc]], '', ['      ', ['c', cmd + ' '], ...args.flatMap((a, i) => [i ? ' ' : '', a === '...' ? a : a.startsWith('"') || a.startsWith('-') ? ['c', a] : ['u', a]])], ''];
  const HIST_CTRLR = ['fastfetch', 'sudo pacman -Syu', 'rsync -avh --progress ~/Vídeos/ /run/media/usuario/Backup/Videos/', 'systemctl --user status pipewire --no-pager', 'systemd-analyze blame | head -n 6', 'btop', 'ls -la ~/Descargas', 'cd ~'];
  const TIPS = [
    { id: 'startenable', short: 'https://www.youtube.com/shorts/JkzNz7hCPVY', fecha: '2026-11-30', grabado: '2026-11-29', tit: 'start vs enable', cwd: '~',
      es: 'start lo prende ahora; enable lo deja prendido al reiniciar. Con enable --now haces las dos cosas.', en: 'start runs it now; enable keeps it on after a reboot. enable --now does both.',
      copia: 'sudo systemctl enable --now bluetooth', alias: ['systemctl', 'systemctl start', 'systemctl enable', 'systemctl enable --now', 'start vs enable'],
      pasos: [['t', 'systemctl --user start demo-servicio'], ['enter', []],
        ['t', 'systemctl --user is-active demo-servicio; systemctl --user is-enabled demo-servicio || true'], ['enter', ['active', 'disabled']],
        ['t', 'systemctl --user stop demo-servicio'], ['enter', []],
        ['t', 'systemctl --user enable --now demo-servicio'], ['enter', ["Created symlink '/home/usuario/.config/systemd/user/default.target.wants/demo-servicio.service' → '/home/usuario/.config/systemd/user/demo-servicio.service'."]],
        ['t', 'systemctl --user is-active demo-servicio && systemctl --user is-enabled demo-servicio'], ['enter', ['active', 'enabled']]] },
    { id: 'tiempo', short: 'https://www.youtube.com/shorts/x77nJqFMSfY', fecha: '2026-12-01', grabado: '2026-11-29', tit: 'systemd-analyze time', cwd: '~',
      es: 'Cuánto tarda tu arranque, por partes: firmware, cargador, kernel, initrd y el sistema.', en: 'How long your boot takes, by stage: firmware, loader, kernel, initrd and the system.',
      copia: 'systemd-analyze time', alias: ['systemd-analyze time'],
      pasos: [['t', 'systemd-analyze time'], ['enter', ['Startup finished in 5.176s (firmware) + 6.592s (loader) + 2.103s (kernel) + 2.678s (initrd) + 7.488s (userspace) = 24.038s', 'graphical.target reached after 7.488s in userspace.']]] },
    { id: 'sudo', short: 'https://www.youtube.com/shorts/e3GR-lQvIxo', fecha: '2026-12-02', grabado: '2026-12-01', tit: 'sudo !!', cwd: '~',
      es: 'Repite tu último comando, ahora con sudo. !! es el comando anterior.', en: 'Runs your last command again, now with sudo. !! means the previous command.',
      copia: 'sudo !!', alias: ['sudo !!', 'sudo', '!!'],
      pasos: [['t', 'ls -la /root'], ['enter', [[['r', "ls: cannot open directory '/root': Permission denied"]]]],
        ['t', 'sudo !!'], ['enter', ['sudo ls -la /root', 'total 24', 'drwxr-x---  5 root root 4096 Aug 24 11:34 .', 'dr-xr-xr-x 17 root root 4096 Nov 25 15:28 ..', 'drwx------  4 root root 4096 Aug  2 20:54 .cache', 'drwx------  2 root root 4096 Apr 18  2026 .ssh']]] },
    { id: 'ctrlr', short: 'https://www.youtube.com/shorts/I09t8dFeFKU', fecha: '2026-12-03', grabado: '2026-12-01', tit: 'Ctrl + R', tecla: true, cwd: '~',
      es: 'Busca hacia atrás en tu historial mientras escribes. Ctrl + G cancela y Enter lo ejecuta.', en: 'Searches back through your history as you type. Ctrl + G cancels and Enter runs it.',
      alias: ['ctrl+r', 'ctrl r', 'ctrl-r', 'ctrl + r', '^r'], hist: HIST_CTRLR,
      pasos: [['k', 'Ctrl + R'], ['rs', 'rsy'], ['pausa', 1300], ['k', 'Ctrl + G'], ['cancel'], ['k', 'Ctrl + R'], ['rs', 'blame'], ['pausa', 500],
        ['enter', ['1min 16.695s fstrim.service', '     48.431s plocate-updatedb.service', '      5.117s dev-tpm0.device', '      5.116s sys-devices-platform-MSFT0101:00-tpm-tpm0.device',
          String.raw`      4.344s dev-disk-by\x2dpath-pci\x2d0000:00:12.0\x2data\x2d1.0\x2dpart-by\x2dpartuuid-88f16285\x2d557f\x2d446b\x2d8e70\x2dff15c5171548.device`,
          String.raw`      4.344s dev-disk-by\x2dpath-pci\x2d0000:00:12.0\x2data\x2d1.0\x2dpart-by\x2dpartnum-1.device`]]] },
    { id: 'cdguion', short: 'https://www.youtube.com/shorts/jd1JAsfEThQ', fecha: '2026-12-04', grabado: '2026-12-02', tit: 'cd -', cwd: 'system',
      es: 'Vuelve a la carpeta donde estabas antes. Repítelo y vas y vienes entre las dos.', en: 'Goes back to the folder you were in before. Repeat it to jump back and forth.',
      copia: 'cd -', alias: ['cd -'],
      pasos: [['t', 'cd /usr/share/applications'], ['enter', [], 'applications'], ['t', 'cd -'], ['enter', ['/etc/systemd/system'], 'system'],
        ['t', 'cd -'], ['enter', ['/usr/share/applications'], 'applications'], ['t', 'cd -'], ['enter', ['/etc/systemd/system'], 'system']] },
    { id: 'cdcasa', short: 'https://www.youtube.com/watch?v=UN6MDMvxK1M', largo: true, fecha: '2026-12-07', grabado: '2026-12-02', tit: 'cd ~', cwd: 'applications',
      es: 'cd solo, o cd ~, te lleva a tu carpeta personal estés donde estés.', en: 'cd alone, or cd ~, takes you to your home folder from anywhere.',
      copia: 'cd ~', alias: ['cd ~', 'cd', 'pwd'],
      pasos: [['t', 'cd'], ['enter', [], '~'], ['t', 'pwd'], ['enter', ['/home/usuario']], ['t', 'cd ~'], ['enter', [], '~']] },
    { id: 'altpunto', short: 'https://www.youtube.com/shorts/RnBDI-7zIt0', fecha: '2026-12-08', grabado: '2026-12-07', tit: 'Alt + .', tecla: true, cwd: 'tmp',
      es: 'Pega el último argumento del comando anterior. Púlsalo otra vez y trae los de antes.', en: 'Pastes the last argument of the previous command. Press it again for older ones.',
      alias: ['alt+.', 'alt + .', 'alt .', 'esc .', 'alt punto'],
      pasos: [['t', 'mkdir -p proyectos/2026/mi-app'], ['enter', []], ['t', 'cd '], ['pausa', 300], ['k', 'Alt + .'], ['set', 'cd proyectos/2026/mi-app'], ['pausa', 500], ['enter', [], 'mi-app']] },
    { id: 'tab', short: 'https://www.youtube.com/watch?v=UN6MDMvxK1M', largo: true, fecha: '2026-12-09', grabado: '2026-12-02', tit: 'Tab', tecla: true, cwd: '~',
      es: 'Completa rutas y comandos por ti. Si hay varias opciones, Tab dos veces te las muestra.', en: 'Completes paths and commands for you. With several options, Tab twice lists them.',
      alias: ['tab', 'tab tab'],
      pasos: [['t', 'cd /usr/sh'], ['k', 'Tab'], ['set', 'cd /usr/share/'], ['t', 'app'], ['k', 'Tab Tab'], ['lista', ['appdata/          applications/', 'appimagelauncher/ appstream/']],
        ['t', 'l'], ['k', 'Tab'], ['set', 'cd /usr/share/applications/'], ['pausa', 400], ['enter', [], 'applications']] },
    { id: 'blame', short: 'https://www.youtube.com/shorts/eR5sw3A7pWA', fecha: '2026-12-10', grabado: '2026-12-07', tit: 'systemd-analyze blame', cwd: '~',
      es: 'blame dice qué servicio tardó más, pero no lo que te retrasa: eso lo dice critical-chain.', en: 'blame says which service took longest, not what delays you: critical-chain does.',
      copia: 'systemd-analyze critical-chain', alias: ['systemd-analyze blame', 'systemd-analyze', 'systemd-analyze critical-chain', 'blame', 'critical-chain'],
      pasos: [['t', 'systemd-analyze blame 2>/dev/null |head -1'], ['enter', ['1min 17.730s fstrim.service']],
        ['t', 'systemd-analyze'], ['enter', ['Startup finished in 4.448s (firmware) + 9.351s (loader) + 2.080s (kernel) + 2.553s (initrd) + 9.018s (userspace) = 27.452s', 'graphical.target reached after 9.018s in userspace.']],
        ['t', 'systemd-analyze critical-chain | head -6'], ['enter', ['The time when unit became active or started is printed after the "@" character.', 'The time the unit took to start is printed after the "+" character.', '',
          'graphical.target @9.018s', '└─sddm.service @9.017s', ['  └─', ['r', 'plymouth-quit.service @4.959s +4.051s']]]]] },
    { id: 'zoxide', short: 'https://www.youtube.com/watch?v=UN6MDMvxK1M', largo: true, fecha: '2026-12-11', grabado: '2026-12-02', tit: 'z (zoxide)', cwd: '~',
      es: 'Salta a una carpeta que ya visitaste escribiendo solo un trozo del nombre.', en: 'Jumps to a folder you already visited by typing just part of its name.',
      copia: 'eval "$(zoxide init bash)"', alias: ['z', 'z app', 'z system', 'zoxide', 'eval "$(zoxide init bash)"'],
      pasos: [['t', 'eval "$(zoxide init bash)"'], ['enter', []], ['t', 'z app'], ['enter', [], 'applications'], ['t', 'z system'], ['enter', [], 'system']] },
    { id: 'pacnew', fecha: '2026-12-12', grabado: '2026-12-07', tit: 'pacdiff -o', cwd: '~',
      es: 'Lista los .pacnew: configuraciones nuevas que pacman dejó al lado de las tuyas para no pisarlas.', en: 'Lists .pacnew files: new configs pacman left next to yours instead of overwriting them.',
      copia: 'pacdiff -o', alias: ['pacdiff', 'pacdiff -o', 'pacdiff -o | wc -l', 'pacnew', 'grep -c cachyos /etc/pacman.conf*'],
      pasos: [['t', 'pacdiff -o | wc -l'], ['enter', ['11']], ['t', 'grep -c cachyos /etc/pacman.conf*'], ['enter', ['/etc/pacman.conf:2', '/etc/pacman.conf.pacnew:0']]] },
    { id: 'find', fecha: '2026-12-14', grabado: '2026-12-09', tit: 'find -size', cwd: '~',
      es: 'Encuentra los archivos más pesados. 2>/dev/null esconde los avisos de permisos.', en: 'Finds the heaviest files. 2>/dev/null hides the permission warnings.',
      copia: 'find /usr -size +200M 2>/dev/null', alias: ['find', 'find /usr -size +200M 2>/dev/null', 'find /usr -size +200M', 'find -size'],
      pasos: [['t', 'find /usr -size +200M 2>/dev/null'], ['enter', ['/usr/share/code/code', '/usr/lib/openai-codex/bin/codex', '/usr/lib/electron44/electron', '/usr/lib/cef/libcef.so', '/usr/lib/electron43/electron']]] },
    { id: 'tldr', fecha: '2026-12-15', grabado: '2026-12-10', tit: 'tldr', cwd: '~',
      es: 'Solo los ejemplos que vas a usar, en vez del manual entero. Con -L es salen en español.', en: 'Just the examples you will use instead of the whole manual. -L es shows them in Spanish.',
      copia: 'tldr -L es tar', alias: ['tldr', 'tldr tar', 'tldr -L es tar', 'man tar', 'man tar 2>/dev/null | wc -l', 'tealdeer'],
      pasos: [['t', 'man tar 2>/dev/null | wc -l'], ['enter', ['1253']], ['pausa', 600], ['t', 'tldr -L es tar'], ['enter', ['',
        ['  ', ['d', 'Utilidad de archivado.']], ['  ', ['d', 'A menudo se combina con un método de compresión, como gzip o bzip2.']], ['  ', ['d', 'Más información: <https://www.gnu.org/software/tar/manual/tar.html>.']], '',
        ...tldrEj('[c]rea un archivo y lo escribe en un [f]ichero:', 'tar cf', ['ruta/al/objetivo.tar', 'ruta/al/archivo1', 'ruta/al/archivo2', '...']),
        ...tldrEj('[c]rea un archivo con formato g[z]ip y lo escribe en un [f]ichero:', 'tar czf', ['ruta/al/objetivo.tar.gz', 'ruta/al/archivo1', 'ruta/al/archivo2', '...']),
        ...tldrEj('[c]rea un archivo con formato g[z]ip desde un directorio utilizando rutas relativas:', 'tar czf', ['ruta/al/objetivo.tar.gz', '--directory', 'ruta/al/directorio', '.']),
        ...tldrEj('E[x]trae un [f]ichero (comprimido) al directorio actual [v]erbosamente:', 'tar xvf', ['ruta/a/fuente.tar.ext']),
        ...tldrEj('E[x]trae un [f]ichero (comprimido) al directorio de destino:', 'tar xf', ['ruta/al/archivo_de_entrada.tar.ext', '--directory', 'ruta/al/directorio']),
        ...tldrEj('Crea un archivo comprimido y lo escribe en una carpeta, utilizando la extensión del archivo para determinar automáticamente el programa de compresión:', 'tar caf', ['ruta/al/objetivo.tar.xz', 'ruta/al/archivo1', 'ruta/al/archivo2', '...']),
        ...tldrEj('Lis[t]a el contenido de un [f]ichero tar [v]erbosamente:', 'tar tvf', ['ruta/al/archivo_de_entrada.tar']),
        ...tldrEj('E[x]trae ficheros que coincidan con un patrón de un [f]ichero:', 'tar xf', ['ruta/al/archivo_de_entrada.tar', '--wildcards', '"*.html"'])]]] },
    { id: 'grep', fecha: '2026-12-16', grabado: '2026-12-09', tit: 'grep -rn', cwd: '~',
      es: 'Busca un texto dentro de todos los archivos de una carpeta y te dice en qué línea está.', en: 'Searches for text inside every file in a folder and tells you the line number.',
      copia: 'grep -rn ParallelDownloads /etc 2>/dev/null', alias: ['grep', 'grep -rn', 'grep -rn ParallelDownloads /etc 2>/dev/null', 'grep -rn ParallelDownloads /etc'],
      pasos: [['t', 'grep -rn ParallelDownloads /etc 2>/dev/null'], ['enter', [
        [['m', '/etc/pacman.conf'], ['c', ':'], ['v', '40'], ['c', ':'], ['h', 'ParallelDownloads'], ' = 10'],
        [['m', '/etc/pacman.conf.pacnew'], ['c', ':'], ['v', '39'], ['c', ':'], ['h', 'ParallelDownloads'], ' = 5']]]] },
    { id: 'huerfanos', fecha: '2026-12-17', grabado: '2026-12-10', tit: 'pacman -Qdt', cwd: '~',
      es: 'Lista los paquetes huérfanos: dependencias que ya nada usa. Antes de borrar con sudo pacman -Rns $(pacman -Qdtq), revisa la lista.', en: 'Lists orphan packages: dependencies nothing uses anymore. Before removing them with sudo pacman -Rns $(pacman -Qdtq), check the list.',
      copia: 'pacman -Qdt', alias: ['pacman -Qdt', 'pacman', 'pacman -Qi $(pacman -Qdtq) | grep Size', 'huerfanos', 'huérfanos'],
      pasos: [['t', 'pacman -Qdt'], ['enter', [['b', 'electron43'], ['b', 'gnome-desktop'], ['b', 'granite7'], ['b', 'lua54'], ['b', 'perl-json']].map((p, i) => [p, ' ', ['v', ['43.8.9-1', '1:51.0-1', '7.8.1-5', '5.4.9-1', '4.11-1'][i]]])],
        ['t', 'pacman -Qi $(pacman -Qdtq) | grep Size'], ['enter', ['Installed Size  : 337.98 MiB', 'Installed Size  : 378.43 KiB', 'Installed Size  : 881.07 KiB', 'Installed Size  : 1554.27 KiB', 'Installed Size  : 208.08 KiB']]] },
    { id: 'locate', fecha: '2026-12-18', grabado: '2026-12-09', tit: 'locate', cwd: '~',
      es: 'Busca por nombre en un índice, así que responde al instante. sudo updatedb lo pone al día.', en: 'Searches names in an index, so it answers instantly. sudo updatedb refreshes it.',
      copia: 'locate firefox.desktop', alias: ['locate', 'locate firefox.desktop', 'time locate firefox.desktop'],
      pasos: [['t', 'time locate firefox.desktop'], ['enter', ['/usr/share/applications/firefox.desktop', '', 'real\t0m0.019s', 'user\t0m0.002s', 'sys\t0m0.004s']]] },
  ];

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

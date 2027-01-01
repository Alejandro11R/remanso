/* Remanso — la gelatina: las capturas se curvan al arrastrarlas, como las ventanas del escritorio, y vuelven a su sitio.
   Una malla de 4 × 4 nodos unidos por resortes; WebGL la dibuja. Quieta no gasta nada: el lienzo solo existe mientras algo se mueve. */
(() => {
  'use strict';
  if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  const N = 4, MX = 18, MY = 12, MARGEN = .07;   // nodos por lado; cuadros del dibujo; aire alrededor para la sombra
  const RESORTE = 1300, CASA = 130, FRENO = 9, PASO = 1 / 240;

  // ------------------------------------------------------------ La malla
  const creaMalla = (w, h) => {
    const n = [];
    for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) n.push({ rx: w * i / (N - 1), ry: h * j / (N - 1), x: w * i / (N - 1), y: h * j / (N - 1), vx: 0, vy: 0 });
    return { w, h, n, asa: -1, px: 0, py: 0, k: RESORTE * Math.min(3, Math.max(1, 700 / w)) };   // las chicas, más firmes: la curva guarda la proporción
  };
  const avanza = (m, dt) => {
    for (let k = Math.max(1, Math.round(Math.min(dt, .05) / PASO)); k > 0; k--) {
      const f = m.n.map((a, q) => {
        let fx = 0, fy = 0, c = 0; const i = q % N, j = (q / N) | 0;
        for (const [di, dj] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
          const ii = i + di, jj = j + dj; if (ii < 0 || jj < 0 || ii >= N || jj >= N) continue;
          const b = m.n[jj * N + ii]; fx += b.x - b.rx + a.rx - a.x; fy += b.y - b.ry + a.ry - a.y; c++;
        }
        const casa = m.asa < 0 ? CASA : 0;
        return [fx / c * m.k + (a.rx - a.x) * casa - a.vx * FRENO, fy / c * m.k + (a.ry - a.y) * casa - a.vy * FRENO];
      });
      m.n.forEach((a, q) => {
        if (q === m.asa) { a.vx = a.vy = 0; a.x += (m.px - a.x) * .12; a.y += (m.py - a.y) * .12; return; }
        a.vx += f[q][0] * PASO; a.vy += f[q][1] * PASO; a.x += a.vx * PASO; a.y += a.vy * PASO;
      });
    }
  };
  const quieta = m => m.asa < 0 && m.n.every(a => Math.abs(a.x - a.rx) < .25 && Math.abs(a.y - a.ry) < .25 && Math.abs(a.vx) + Math.abs(a.vy) < 4);
  // Una superficie de Bézier sobre los 16 nodos desplazados: curvas lisas, sin picos
  const bern = t => { const s = 1 - t; return [s * s * s, 3 * s * s * t, 3 * s * t * t, t * t * t]; };
  const punto = (m, u, v) => {
    const a = bern(Math.max(0, Math.min(1, u))), b = bern(Math.max(0, Math.min(1, v))); let x = u * m.w, y = v * m.h;
    for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) { const q = m.n[j * N + i], p = a[i] * b[j]; x += (q.x - q.rx) * p; y += (q.y - q.ry) * p; }
    return [x, y];
  };

  // ------------------------------------------------------------ El dibujo: un solo lienzo para todas
  let gl = null, lienzo = null, U = {}, bufer, indices, viva = null, antes = 0;
  const arma = () => {
    lienzo = document.createElement('canvas'); lienzo.className = 'gelatina'; lienzo.setAttribute('aria-hidden', 'true');
    gl = lienzo.getContext('webgl', { alpha: true, premultipliedAlpha: true, antialias: true });
    if (!gl) return false;
    const P = gl.createProgram();
    for (const [t, s] of [[gl.VERTEX_SHADER, 'attribute vec4 p;uniform vec2 z;varying vec2 c;void main(){c=p.zw;gl_Position=vec4(p.x/z.x*2.-1.,1.-p.y/z.y*2.,0.,1.);}'],
      [gl.FRAGMENT_SHADER, `precision mediump float;varying vec2 c;uniform sampler2D f;uniform vec2 t;uniform vec3 b;
        float caja(vec2 p,vec2 m,float r){vec2 d=abs(p)-m+r;return length(max(d,0.))+min(max(d.x,d.y),0.)-r;}
        void main(){vec2 p=(c-.5)*t;float d=caja(p,t*.5,12.);
          float s=.55*pow(1.-smoothstep(-14.,min(t.x,t.y)*.1,caja(p-vec2(0.,10.),t*.5,18.)),2.);
          vec4 k=mix(texture2D(f,clamp(c,0.,1.)),vec4(b,1.),.22*smoothstep(-1.6,-.6,d));
          float a=1.-smoothstep(-.6,.6,d);gl_FragColor=vec4(k.rgb*a,a+s*(1.-a));}`]]) {
      const x = gl.createShader(t); gl.shaderSource(x, s); gl.compileShader(x); gl.attachShader(P, x);
    }
    gl.linkProgram(P); if (!gl.getProgramParameter(P, gl.LINK_STATUS)) return false;
    gl.useProgram(P); for (const u of ['z', 't', 'b']) U[u] = gl.getUniformLocation(P, u);
    bufer = new Float32Array((MX + 1) * (MY + 1) * 4); const ix = [];
    for (let j = 0; j < MY; j++) for (let i = 0; i < MX; i++) { const a = j * (MX + 1) + i; ix.push(a, a + 1, a + MX + 1, a + 1, a + MX + 2, a + MX + 1); }
    indices = ix.length;
    gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(ix), gl.STATIC_DRAW);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); const p = gl.getAttribLocation(P, 'p'); gl.enableVertexAttribArray(p); gl.vertexAttribPointer(p, 4, gl.FLOAT, false, 0, 0);
    gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
    for (const [k, v] of [[gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE], [gl.TEXTURE_MIN_FILTER, gl.LINEAR]]) gl.texParameteri(gl.TEXTURE_2D, k, v);
    gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
    lienzo.addEventListener('webglcontextlost', () => { suelta(); gl = null; lienzo = null; });
    return true;
  };
  const dibuja = () => {
    const { m, img } = viva, r = img.getBoundingClientRect(), e = Math.min(window.devicePixelRatio || 1, 1.5), W = innerWidth, H = innerHeight;
    if (lienzo.width !== Math.round(W * e) || lienzo.height !== Math.round(H * e)) { lienzo.width = Math.round(W * e); lienzo.height = Math.round(H * e); }
    gl.viewport(0, 0, lienzo.width, lienzo.height); gl.clear(gl.COLOR_BUFFER_BIT);
    let k = 0;
    for (let j = 0; j <= MY; j++) for (let i = 0; i <= MX; i++) {
      const u = -MARGEN + (1 + 2 * MARGEN) * i / MX, v = -MARGEN + (1 + 2 * MARGEN) * j / MY, [x, y] = punto(m, u, v);
      bufer[k++] = r.left + x; bufer[k++] = r.top + y; bufer[k++] = u; bufer[k++] = v;
    }
    gl.uniform2f(U.z, W, H); gl.uniform2f(U.t, m.w, m.h); gl.uniform3f(U.b, 1, 1, 1);
    gl.bufferData(gl.ARRAY_BUFFER, bufer, gl.DYNAMIC_DRAW); gl.drawElements(gl.TRIANGLES, indices, gl.UNSIGNED_SHORT, 0);
  };
  const suelta = () => { if (!viva) return; viva.f.classList.remove('gelatinosa'); viva = null; if (lienzo) lienzo.remove(); };
  const cuadro = t => {
    if (!viva) return;
    avanza(viva.m, (t - antes) / 1000); antes = t;
    if (quieta(viva.m)) { suelta(); return; }
    dibuja(); requestAnimationFrame(cuadro);
  };
  // Despierta una captura: desde aquí la dibuja el lienzo y la foto de verdad se esconde debajo
  const despierta = f => {
    if (viva && viva.f === f) return viva.m;
    const img = f.querySelector('img');
    if (!img || !img.complete || !img.naturalWidth || (!gl && !arma())) return null;
    suelta();
    f.style.setProperty('--rx', '0deg'); f.style.setProperty('--ry', '0deg');
    try { gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB, gl.RGB, gl.UNSIGNED_BYTE, img); } catch (_) { return null; }
    f.classList.add('gelatinosa');   // quita la inclinación antes de medir
    const r = img.getBoundingClientRect(); viva = { f, img, m: creaMalla(r.width, r.height) };
    document.body.append(lienzo); antes = performance.now(); dibuja(); requestAnimationFrame(cuadro);
    return viva.m;
  };
  const empuja = (f, x, y, fuerza) => {   // un toque: se hunde donde tocas y la onda recorre la captura
    const m = despierta(f); if (!m) return;
    for (const a of m.n) { const dx = a.rx - x, dy = a.ry - y, d = Math.hypot(dx, dy) || 1, k = fuerza * Math.exp(-d / (m.w * .45)); a.vx += dx / d * k; a.vy += dy / d * k + k * .35; }
  };

  // ------------------------------------------------------------ Las capturas
  const capturas = [...document.querySelectorAll('.captura')].filter(f => f.querySelector('img'));
  capturas.forEach(f => {
    const img = f.querySelector('img'); let ini = null;
    f.classList.add('se-arrastra'); img.draggable = false;
    f.addEventListener('pointerdown', e => { if (e.button === 0) ini = { x: e.clientX, y: e.clientY, id: e.pointerId, raton: e.pointerType === 'mouse', va: false }; });
    f.addEventListener('pointermove', e => {
      if (!ini || e.pointerId !== ini.id || !ini.raton) return;   // con el dedo, arrastrar es desplazar la página: ahí vale el toque
      if (!ini.va) {
        if (Math.hypot(e.clientX - ini.x, e.clientY - ini.y) < 4) return;
        const m = despierta(f); if (!m) { ini = null; return; }
        const r = img.getBoundingClientRect(); ini.va = true; f.setPointerCapture(e.pointerId); document.documentElement.classList.add('arrastrando');
        let d = Infinity; m.n.forEach((a, q) => { const k = Math.hypot(a.x - (ini.x - r.left), a.y - (ini.y - r.top)); if (k < d) { d = k; m.asa = q; } });
        ini.dx = m.n[m.asa].x - ini.x; ini.dy = m.n[m.asa].y - ini.y;
      }
      if (viva && viva.f === f) { viva.m.px = e.clientX + ini.dx; viva.m.py = e.clientY + ini.dy; }
    });
    const fin = e => {
      if (!ini || e.pointerId !== ini.id) return;
      if (ini.va) { if (viva && viva.f === f) viva.m.asa = -1; document.documentElement.classList.remove('arrastrando'); }
      else if (e.type === 'pointerup') { const r = img.getBoundingClientRect(); empuja(f, e.clientX - r.left, e.clientY - r.top, r.width * 1.1); }
      ini = null;
    };
    f.addEventListener('pointerup', fin); f.addEventListener('pointercancel', fin);
  });
  // Al bajar, cada captura llega temblando una vez: así se nota que son de gelatina sin tener que tocarlas. De a una
  if ('IntersectionObserver' in window) {
    const fila = []; let ocupada = false, sube = false, y0 = scrollY;
    window.addEventListener('scroll', () => { if (scrollY !== y0) { sube = scrollY < y0; y0 = scrollY; } }, { passive: true });
    const sigue = () => {
      if (ocupada || !fila.length) return;
      if (viva) { setTimeout(sigue, 300); return; }
      const f = fila.shift(), r = f.querySelector('img').getBoundingClientRect();
      if (r.bottom < 60 || r.top > innerHeight - 60) { sigue(); return; }   // ya pasó de largo
      // Se empuja desde la orilla que va adelante: abajo si subes, arriba si bajas
      empuja(f, r.width * (f.closest('.pantalla--derecha') ? .15 : .85), sube ? r.height * 1.1 : -r.height * .1, r.width * 1.5);
      f.dataset.temblo = '1'; ocupada = true; setTimeout(() => { ocupada = false; sigue(); }, 420);
    };
    const mira = new IntersectionObserver(es => es.forEach(e => {
      if (!e.isIntersecting) return;
      mira.unobserve(e.target); const img = e.target.querySelector('img');
      const ya = () => setTimeout(() => { fila.push(e.target); sigue(); }, 260);   // cuando la niebla de la entrada ya se fue
      img.complete ? ya() : img.addEventListener('load', ya, { once: true });
    }), { threshold: .45 });
    capturas.forEach(f => mira.observe(f));
  }

  // ------------------------------------------------------------ Las ventanas de «Pruébalo aquí»: se llevan con el mouse y, al soltarlas sobre otra, cambian de lugar
  const zona = document.querySelector('.demo__ventanas');
  if (zona) {
    let v = null;
    const mueve = t => {
      if (!v) return;
      const dt = Math.min(.04, (t - v.t) / 1000); v.t = t;
      for (let k = 0; k < 6; k++) { const h = dt / 6; for (const e of ['x', 'y']) { v['v' + e] += ((v['m' + e] - v[e]) * 260 - v['v' + e] * 17) * h; v[e] += v['v' + e] * h; } }
      const s = Math.max(-9, Math.min(9, v.vx * -.008)), g = Math.max(-.05, Math.min(.05, v.vy * .00006));
      v.el.style.transform = `translate(${v.x.toFixed(1)}px, ${v.y.toFixed(1)}px) skewX(${s.toFixed(2)}deg) scale(${(1 - g).toFixed(3)}, ${(1 + g).toFixed(3)})`;
      if (v.suelta && Math.hypot(v.x - v.mx, v.y - v.my) < .4 && Math.hypot(v.vx, v.vy) < 6) { v.el.style.transform = v.el.style.zIndex = ''; v = null; return; }
      requestAnimationFrame(mueve);
    };
    zona.addEventListener('pointerdown', e => {
      const el = e.target.closest('.demo__ventana'); if (!el || e.button !== 0 || e.pointerType !== 'mouse') return;
      e.preventDefault(); if (v) v.el.style.transform = v.el.style.zIndex = '';
      el.style.animation = 'none'; el.style.zIndex = 5; zona.setPointerCapture(e.pointerId);
      v = { el, x: 0, y: 0, vx: 0, vy: 0, mx: 0, my: 0, ix: e.clientX, iy: e.clientY, t: performance.now() }; requestAnimationFrame(mueve);
    });
    zona.addEventListener('pointermove', e => { if (v && !v.suelta) { v.mx = e.clientX - v.ix; v.my = e.clientY - v.iy; } });
    const fin = e => {
      if (!v || v.suelta) return;
      const otra = [...zona.children].find(o => { const r = o.getBoundingClientRect(); return o !== v.el && e.clientX > r.left && e.clientX < r.right && e.clientY > r.top && e.clientY < r.bottom; });
      if (otra && e.type === 'pointerup') {   // cada una desde donde está hacia su lugar nuevo
        const a = v.el.offsetLeft, b = v.el.offsetTop, c = otra.offsetLeft, d = otra.offsetTop, marca = document.createComment('');
        v.el.replaceWith(marca); otra.replaceWith(v.el); marca.replaceWith(otra);
        v.x += a - v.el.offsetLeft; v.y += b - v.el.offsetTop;
        otra.style.animation = 'none'; otra.animate([{ transform: `translate(${c - otra.offsetLeft}px, ${d - otra.offsetTop}px)` }, { transform: 'none' }], { duration: 480, easing: 'cubic-bezier(.2, 1.25, .35, 1)' });
      }
      v.mx = v.my = 0; v.suelta = true;
    };
    zona.addEventListener('pointerup', fin); zona.addEventListener('pointercancel', fin);
  }
  window.Gelatina = { creaMalla, avanza, quieta, punto, empuja, activa: () => !!viva };
})();

// Paisaje 3D: las mismas colinas de los fondos, en capas reales. WebGL1 sin librerías.
// Para equipos modestos: baja resolución, 30 cuadros por segundo, se pausa si no se ve
// y, si aun así va lento, baja la calidad y al final queda quieto.
(() => {
  const ROWS = 18, SEG = 110, DEPTH = 46, FPS = 30;
  const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255);
  const compile = (gl, type, src) => { const s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s); if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s)); return s; };
  const program = (gl, v, f) => { const p = gl.createProgram(); gl.attachShader(p, compile(gl, gl.VERTEX_SHADER, v)); gl.attachShader(p, compile(gl, gl.FRAGMENT_SHADER, f)); gl.linkProgram(p); if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw new Error('link'); return p; };

  const SKY_V = 'attribute vec2 p; varying vec2 v; void main(){ v=p; gl_Position=vec4(p,.9999,1.); }';
  const SKY_F = `precision mediump float; varying vec2 v; uniform vec3 top,hor,sun; uniform vec2 sp; uniform float asp;
    void main(){ float h=clamp((v.y+.12)/1.12,0.,1.); vec3 c=mix(hor,top,pow(h,.75));
      float d=length((v-sp)*vec2(asp,1.))/min(1.,asp*1.25); c+=sun*.34*exp(-d*d*5.); c=mix(c,sun,smoothstep(.178,.17,d)); gl_FragColor=vec4(c,1.); }`;
  const HILL_V = `attribute vec3 a; uniform float t,asp; uniform vec2 cam; varying float f; varying float e;
    void main(){ float s=a.y*${(DEPTH / ROWS).toFixed(4)}; float z=mod(s-t,${DEPTH.toFixed(1)})+.9; float k=a.y*2.399;
      float x=a.x*z*asp*.78+cam.x;
      float h=sin(x*.31+k)*1.05+sin(x*.17+k*1.7)*1.35+sin(x*.67+k*2.3)*.34;
      float y=(a.z>.5? h*.62 : -30.)-2.65-cam.y;
      f=clamp((z-1.)/${(DEPTH - 4).toFixed(1)},0.,1.); e=a.z;
      gl_Position=vec4((x-cam.x)*1.3/asp, y*1.3-.06*z, z*.04, z); }`;
  const HILL_F = `precision mediump float; varying float f; uniform vec3 far,near,hor;
    void main(){ float q=pow(f,.8); vec3 c=mix(near,far,smoothstep(0.,.72,q)); c=mix(c,hor,smoothstep(.8,1.,q)); gl_FragColor=vec4(c,1.); }`;
  const STAR_V = 'attribute vec3 p; uniform float t; varying float o; void main(){ o=p.z*(.6+.4*sin(t*1.3+p.x*40.)); gl_Position=vec4(p.xy,.999,1.); gl_PointSize=1.6; }';
  const STAR_F = 'precision mediump float; varying float o; uniform float k; void main(){ gl_FragColor=vec4(1.,1.,1.,o*k); }';

  window.Escena = class {
    constructor(canvas, theme) {
      this.c = canvas; this.gl = canvas.getContext('webgl', { antialias: true, alpha: false, powerPreference: 'low-power', failIfMajorPerformanceCaveat: false });
      if (!this.gl) throw new Error('sin WebGL');
      const gl = this.gl;
      this.sky = program(gl, SKY_V, SKY_F); this.hill = program(gl, HILL_V, HILL_F); this.star = program(gl, STAR_V, STAR_F);
      this.u = {}; for (const [n, p] of [['sky', this.sky], ['hill', this.hill], ['star', this.star]]) { this.u[n] = {}; for (let i = 0, m = gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS); i < m; i++) { const q = gl.getActiveUniform(p, i).name; this.u[n][q] = gl.getUniformLocation(p, q); } }
      const buf = d => { const b = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(d), gl.STATIC_DRAW); return b; };
      this.bSky = buf([-1, -1, 3, -1, -1, 3]);
      const v = []; for (let r = 0; r < ROWS; r++) for (let i = 0; i <= SEG; i++) { const x = i / SEG * 2 - 1; v.push(x, r, 1, x, r, 0); } this.bHill = buf(v);
      let seed = 7; const rnd = () => (seed = seed * 16807 % 2147483647) / 2147483647;
      const s = []; for (let i = 0; i < 110; i++) s.push(rnd() * 2 - 1, rnd() * .95 + .05, rnd() * .7 + .2); this.bStar = buf(s);
      this.scale = .75; this.t = 4; this.mx = this.my = this.cx = this.cy = 0; this.on = false; this.visible = true; this.slow = 0; this.drawn = 0;
      this.cur = this.parse(theme); this.goal = this.cur; this.resize(); this.draw();
      canvas.addEventListener('webglcontextlost', e => { e.preventDefault(); this.stop(); canvas.hidden = true; });
    }
    parse(t) { return { top: hex(t.top), hor: hex(t.hor), sun: hex(t.sun), far: hex(t.far), near: hex(t.near), k: [t.stars] }; }
    theme(t) { this.goal = this.parse(t); if (!this.on) { this.cur = this.goal; this.draw(); } }
    resize() {
      const r = this.c.getBoundingClientRect(), s = this.scale * Math.min(devicePixelRatio || 1, 1.25);
      const w = Math.max(2, Math.min(1280, Math.round(r.width * s))), h = Math.max(2, Math.round(w * r.height / Math.max(1, r.width)));
      if (this.c.width !== w || this.c.height !== h) { this.c.width = w; this.c.height = h; }
      this.asp = w / h; if (!this.on) this.draw();
    }
    draw() {
      const gl = this.gl, c = this.cur, use = (p, b, n) => { gl.useProgram(p); gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.enableVertexAttribArray(0); gl.bindAttribLocation(p, 0, n === 2 ? 'p' : 'a'); };
      gl.viewport(0, 0, this.c.width, this.c.height); gl.enable(gl.DEPTH_TEST); gl.clear(gl.DEPTH_BUFFER_BIT); gl.disable(gl.BLEND);
      const at = (p, b, name, n) => { gl.useProgram(p); gl.bindBuffer(gl.ARRAY_BUFFER, b); const l = gl.getAttribLocation(p, name); gl.enableVertexAttribArray(l); gl.vertexAttribPointer(l, n, gl.FLOAT, false, 0, 0); };
      at(this.hill, this.bHill, 'a', 3); let u = this.u.hill;
      gl.uniform1f(u.t, this.t); gl.uniform1f(u.asp, this.asp); gl.uniform2f(u.cam, this.cx, this.cy);
      gl.uniform3fv(u.far, c.far); gl.uniform3fv(u.near, c.near); gl.uniform3fv(u.hor, c.hor);
      const z = r => ((r * DEPTH / ROWS - this.t) % DEPTH + DEPTH) % DEPTH;       // de cerca a lejos: se pinta menos
      [...Array(ROWS).keys()].sort((a, b) => z(a) - z(b)).forEach(r => gl.drawArrays(gl.TRIANGLE_STRIP, r * (SEG + 1) * 2, (SEG + 1) * 2));
      at(this.sky, this.bSky, 'p', 2); u = this.u.sky;
      gl.uniform3fv(u.top, c.top); gl.uniform3fv(u.hor, c.hor); gl.uniform3fv(u.sun, c.sun); gl.uniform1f(u.asp, this.asp);
      gl.uniform2f(u.sp, (this.asp > 1 ? -.04 : .62) - this.cx * .02, (this.asp > 1 ? .6 : 0) + this.cy * .03); gl.drawArrays(gl.TRIANGLES, 0, 3);
      if (c.k[0] > .02) { gl.enable(gl.BLEND); gl.blendFunc(gl.SRC_ALPHA, gl.ONE); at(this.star, this.bStar, 'p', 3); gl.uniform1f(this.u.star.t, this.t); gl.uniform1f(this.u.star.k, c.k[0]); gl.drawArrays(gl.POINTS, 0, 110); }
    }
    pointer(x, y) { this.mx = x * 1.5; this.my = y * .35; }
    start() { if (this.on) return; this.on = true; this.last = 0; this.slow = 0; this.n = 0; this.raf = requestAnimationFrame(t => this.tick(t)); }
    stop() { this.on = false; cancelAnimationFrame(this.raf); }
    tick(now) {
      if (!this.on) return; this.raf = requestAnimationFrame(t => this.tick(t));
      if (!this.last) { this.last = now; return; }
      const dt = now - this.last; if (dt < 1000 / FPS - 5) return; this.last = now;
      if (dt < 500 && ++this.n > 20) this.adapt(dt);
      const k = Math.min(1, dt / 350); this.t += Math.min(dt, 80) * .0011; this.cx += (this.mx - this.cx) * k * .5; this.cy += (this.my - this.cy) * k * .5;
      if (this.cur !== this.goal) { const m = {}; let far = 0; for (const q in this.goal) m[q] = this.goal[q].map((g, i) => { const d = g - this.cur[q][i]; far = Math.max(far, Math.abs(d)); return this.cur[q][i] + d * k; }); this.cur = far < .004 ? this.goal : m; }
      this.draw(); this.drawn++;
    }
    adapt(dt) {               // promedio de lentitud: primero baja la calidad, luego se queda quieto
      this.slow = this.slow * .95 + (dt > 60 ? 1 : 0) * .05;
      if (this.slow < .6) return;
      this.slow = 0; this.n = 0;
      if (this.scale > .5) { this.scale = .5; this.resize(); } else if (this.scale > .34) { this.scale = .34; this.resize(); }
      else { this.stop(); this.onGiveUp && this.onGiveUp(); }
    }
  };
})();

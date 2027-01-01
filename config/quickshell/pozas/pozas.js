.pragma library
// La lógica de las pozas, sin QML: qué escritorios salen, dónde va cada uno, su forma y su etiqueta.
// Recibe lo que dicen `hyprctl workspaces -j`, `monitors -j` y `clients -j`.
// Las pruebas (tests/test_install.sh, "Pools overview") la corren con node.

// El número más bajo sin ventanas que ninguna pantalla esté mostrando
function libre(espacios, monitores) {
    const tomados = new Set((espacios || []).filter(e => e.windows > 0).map(e => e.id));
    for (const m of monitores || []) tomados.add(m.activeWorkspace?.id);
    let n = 1;
    while (tomados.has(n)) n++;
    return n;
}

// Una poza por escritorio con ventanas o a la vista (los especiales, de id negativo, no), y al final la nueva.
// `fijas` son las que había al abrir: se quedan aunque se vacíen, para que las demás no cambien de lugar.
function pozas(espacios, monitores, fijas) {
    const todas = {};
    for (const p of fijas || []) if (!p.nueva) todas[p.id] = p;
    for (const e of espacios || [])
        if (e.id > 0 && e.windows > 0) todas[e.id] = { id: e.id, monitor: e.monitor, nueva: false };
    for (const m of monitores || []) {
        const id = m.activeWorkspace?.id ?? 0;
        if (id > 0 && !todas[id]) todas[id] = { id: id, monitor: m.name, nueva: false };
    }
    const foco = (monitores || []).find(m => m.focused) ?? (monitores || [])[0];
    return Object.values(todas).sort((a, b) => a.id - b.id)
        .concat([{ id: libre(espacios, monitores), monitor: foco?.name ?? "", nueva: true }]);
}

// El tamaño de una pantalla como se ve: con su escala y, si está girada, de pie
function lienzo(m) {
    const w = m.width / (m.scale || 1), h = m.height / (m.scale || 1);
    return m.transform % 2 === 1 ? { x: m.x, y: m.y, w: h, h: w } : { x: m.x, y: m.y, w: w, h: h };
}

// Lo que hay que mostrar de un escritorio: su pantalla y las ventanas que se salgan de ella
function encuadre(ventanas, m) {
    const l = lienzo(m);
    let x0 = l.x, y0 = l.y, x1 = l.x + l.w, y1 = l.y + l.h;
    for (const v of ventanas || []) {
        x0 = Math.min(x0, v.at[0]); y0 = Math.min(y0, v.at[1]);
        x1 = Math.max(x1, v.at[0] + v.size[0]); y1 = Math.max(y1, v.at[1] + v.size[1]);
    }
    return { x: x0, y: y0, w: x1 - x0, h: y1 - y0 };
}

// Las ventanas van en un rectángulo dentro de la poza: esta es la parte que ocupa sin tocar la orilla
const DENTRO = { w: 0.82, h: 0.75 };

// Dónde va cada poza: la tuya grande al centro y las demás alrededor, alternando lados. En una pantalla
// de pie van arriba y abajo. Devuelve el centro (x, y) y el tamaño de cada una, en el orden recibido.
function colocar(aspectos, centro, ancho, alto) {
    const pie = alto > ancho, n = aspectos.length - 1;
    const cabe = (asp, w, h) => {
        const a = asp * DENTRO.h / DENTRO.w, hh = Math.min(h, w / a);
        return { w: Math.round(hh * a), h: Math.round(hh) };
    };
    const filas = Math.max(1, Math.ceil(n / 2)), celda = (pie ? 0.94 * ancho : 0.84 * alto) / filas;
    let k = 0;
    return aspectos.map((asp, i) => {
        if (i === centro) return Object.assign({ x: ancho / 2, y: 0.49 * alto },
                                               pie ? cabe(asp, 0.84 * ancho, 0.44 * alto) : cabe(asp, 0.50 * ancho, 0.60 * alto));
        const lado = n === 1 ? 1 : k % 2, fila = k >> 1;
        k++;
        return pie
            ? Object.assign({ x: 0.03 * ancho + celda * (fila + 0.5), y: (lado ? 0.84 : 0.13) * alto }, cabe(asp, 0.86 * celda, 0.17 * alto))
            : Object.assign({ x: (lado ? 0.88 : 0.12) * ancho, y: 0.06 * alto + celda * (fila + 0.5) }, cabe(asp, 0.21 * ancho, Math.min(0.36 * alto, 0.68 * celda)));
    });
}

// La vecina más cercana hacia un lado; si no hay, la misma
function vecina(lugares, i, dx, dy) {
    let mejor = i, costo = Infinity;
    lugares.forEach((p, j) => {
        const vx = p.x - lugares[i].x, vy = p.y - lugares[i].y;
        const avance = vx * dx + vy * dy, desvio = Math.abs(vx * dy) + Math.abs(vy * dx);
        if (j !== i && avance > 1 && avance + 2 * desvio < costo) { mejor = j; costo = avance + 2 * desvio; }
    });
    return mejor;
}

// La rueda del ratón: hacia abajo la siguiente, hacia arriba la anterior, y da la vuelta
function rueda(i, n, giro) { return n ? (i - Math.sign(giro) + n) % n : 0; }

// La orilla del agua: un óvalo casi rectangular con una ondulación leve, distinta en cada poza.
// `aire` la agranda por igual a todos los lados (para las ondas de alrededor).
function orilla(w, h, semilla, aire) {
    const a = w / 2 + aire, b = h / 2 + aire, pasos = 120;
    let d = "";
    for (let i = 0; i < pasos; i++) {
        const t = 2 * Math.PI * i / pasos, c = Math.cos(t), s = Math.sin(t);
        const r = 1 + 0.012 * Math.sin(2 * t + semilla) + 0.008 * Math.sin(3 * t + 2 * semilla);
        const x = w / 2 + a * r * Math.sign(c) * Math.pow(Math.abs(c), 0.6);
        const y = h / 2 + b * r * Math.sign(s) * Math.pow(Math.abs(s), 0.6);
        d += (i ? "L" : "M") + x.toFixed(1) + " " + y.toFixed(1);
    }
    return d + "Z";
}

// Cómo se llama un programa. Las apps web instaladas desde un navegador traen una clase interna
// (brave-127.0.0.1__-Default): si nadie les conoce nombre, vale el título de su ventana, o el sitio.
function nombre(clase, titulo, conocido) {
    if (conocido) return conocido;
    const web = /^(?:brave|chrome|chromium|msedge|vivaldi)[a-z-]*?-(.+)-(?:Default|Profile[_ ]\d+)$/.exec(clase);
    if (web) return titulo || web[1].split("__")[0];
    return /^[a-z]+(\.[\w-]+){2,}$/.test(clase) ? clase.split(".").pop() : clase;   // org.gnome.Nautilus
}

// Lo que dice debajo del número. `programa` es el nombre del único programa abierto, si solo hay uno.
function etiqueta(p, es) {
    if (p.nueva) return p.cae ? (es ? "aquí cae" : "drops here") : (es ? "poza nueva" : "new pool");
    if (p.cae) return es ? "aquí cae" : "drops here";
    const n = p.ventanas;
    const que = n === 0 ? (es ? "en calma" : "calm")
              : n === 1 && p.programa ? p.programa
              : n + (es ? (n === 1 ? " ventana" : " ventanas") : (n === 1 ? " window" : " windows"));
    if (p.aqui) return (es ? "aquí estás · " : "you are here · ") + que;
    if (!p.otraPantalla) return que;
    return que + (/^(eDP|LVDS|DSI)/.test(p.monitor || "") ? " · laptop" : " · monitor");
}

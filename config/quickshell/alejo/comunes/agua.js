.pragma library
// Los contornos del agua y la búsqueda de los menús.

// La orilla de una poza: la misma curva de quickshell/pozas/pozas.js (Quickshell no deja importarla desde aquí;
// una prueba compara las dos). Con `forma` más bajo de 0.6 es más cuadrada: una lista necesita las esquinas.
function orilla(w, h, semilla, aire, forma) {
    const a = w / 2 + aire, b = h / 2 + aire, pasos = 120, n = forma || 0.6;
    let d = "";
    for (let i = 0; i < pasos; i++) {
        const t = 2 * Math.PI * i / pasos, c = Math.cos(t), s = Math.sin(t);
        const r = 1 + 0.012 * Math.sin(2 * t + semilla) + 0.008 * Math.sin(3 * t + 2 * semilla);
        const x = w / 2 + a * r * Math.sign(c) * Math.pow(Math.abs(c), n);
        const y = h / 2 + b * r * Math.sign(s) * Math.pow(Math.abs(s), n);
        d += (i ? "L" : "M") + x.toFixed(1) + " " + y.toFixed(1);
    }
    return d + "Z";
}

// El agua que sube desde el borde de abajo; `aire` la levanta para dibujar las ondas
function ladera(w, h, aire) {
    const p = (x, y) => (w * x).toFixed(1) + " " + (y - aire).toFixed(1);
    return "M" + p(-0.07, h) + "C" + p(0.02, h) + " " + p(0.02, 20) + " " + p(0.2, 14)
        + "C" + p(0.4, 0) + " " + p(0.6, 26) + " " + p(0.8, 12)
        + "C" + p(0.98, 16) + " " + p(0.98, h) + " " + p(1.07, h);
}

// Sin tildes ni mayúsculas, para buscar
function llano(t) { return String(t).normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase(); }

// Las posiciones de las claves (ya llanas) que tienen todas las palabras buscadas, en cualquier orden
function filtra(claves, busca) {
    const palabras = llano(busca).split(/\s+/).filter(p => p !== "");
    const sale = [];
    for (let i = 0; i < claves.length; i++) if (palabras.every(p => claves[i].includes(p))) sale.push(i);
    return sale;
}

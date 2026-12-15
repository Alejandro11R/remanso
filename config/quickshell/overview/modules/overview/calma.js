.pragma library
// La lógica del overview de calma, sin QML: qué escritorios salen, cuál es el "+",
// los tamaños y las etiquetas. Recibe el JSON de `hyprctl workspaces -j` y `hyprctl monitors -j`.
// Las pruebas (tests/test_install.sh, "Calm overview") la corren con node.

// Los escritorios activos de todas las pantallas: se están viendo, así que cuentan aunque estén vacíos
function activos(monitores) {
    return (monitores || []).map(m => m.activeWorkspace ? m.activeWorkspace.id : null).filter(id => id !== null);
}

// El número más bajo sin ventanas que no esté activo en ninguna pantalla
function libre(espacios, monitores) {
    const ocupados = new Set((espacios || []).filter(e => e.windows > 0).map(e => e.id));
    const vistos = new Set(activos(monitores));
    let n = 1;
    while (ocupados.has(n) || vistos.has(n)) n++;
    return n;
}

// Los cuadros: escritorios con ventanas y los activos (sin los especiales, de id negativo), y el "+" al final
function cuadros(espacios, monitores) {
    const lista = new Map();
    for (const e of espacios || [])
        if (e.id > 0 && e.windows > 0) lista.set(e.id, { id: e.id, monitor: e.monitor, ventanas: e.windows, nuevo: false });
    for (const m of monitores || []) {
        const id = m.activeWorkspace ? m.activeWorkspace.id : null;
        if (id !== null && id > 0 && !lista.has(id)) lista.set(id, { id: id, monitor: m.name, ventanas: 0, nuevo: false });
    }
    const orden = Array.from(lista.values()).sort((a, b) => a.id - b.id);
    const foco = (monitores || []).find(m => m.focused) || (monitores || [])[0];
    orden.push({ id: libre(espacios, monitores), monitor: foco ? foco.name : "", ventanas: 0, nuevo: true });
    return orden;
}

// Ancho/alto lógico de una pantalla; girada (transform impar) se invierte
function aspecto(monitor) {
    const w = monitor.width / (monitor.scale || 1), h = monitor.height / (monitor.scale || 1);
    return (monitor.transform % 2 === 1) ? h / w : w / h;
}

// Alto de los cuadros y cómo se reparten en filas, dentro de una pantalla de ancho × alto
function medidas(aspectos, ancho, alto) {
    const sep = 22, util = 0.88 * ancho, base = 0.30 * alto, minimo = 0.22 * alto;
    const suma = l => l.reduce((a, b) => a + b, 0);
    const n = aspectos.length;
    const todos = aspectos.map((_, i) => i);
    let h = base;
    if (suma(aspectos) * h + sep * (n - 1) > util) h = (util - sep * (n - 1)) / suma(aspectos);
    if (h >= minimo) return { alto: Math.round(h), filas: [todos] };
    const filas = [];
    for (let i = 0; i < n; i += 3) filas.push(todos.slice(i, i + 3));
    h = minimo;
    for (const f of filas) {
        const a = f.map(i => aspectos[i]);
        h = Math.min(h, (util - sep * (f.length - 1)) / suma(a));
    }
    return { alto: Math.round(h), filas: filas };
}

// "Laptop · 1 ventana", "Monitor · 3 windows"; el "+" dice "Nuevo"
function etiqueta(nombreMonitor, ventanas, es, nuevo) {
    if (nuevo) return es ? "Nuevo" : "New";
    const donde = /^(eDP|LVDS|DSI)/.test(nombreMonitor || "") ? "Laptop" : "Monitor";
    let cuantas;
    if (ventanas === 0) cuantas = es ? "sin ventanas" : "no windows";
    else if (ventanas === 1) cuantas = es ? "1 ventana" : "1 window";
    else cuantas = ventanas + (es ? " ventanas" : " windows");
    return donde + " · " + cuantas;
}

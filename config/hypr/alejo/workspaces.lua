-- ==================================================
--  Pantalla completa sin huecos ni bordes
-- ==================================================

-- Una sola ventana ya no pierde el aire, el borde de luz ni las esquinas: con ellos el
-- escritorio sigue viéndose como Remanso mientras trabajas (cuesta unos 9 px por lado, gaps_out).
-- Solo la pantalla completa de verdad (F11, juegos, videos: f[1]) los quita.
hl.workspace_rule({
    workspace = "f[1]",
    gaps_out = 0,
    gaps_in = 0,
    no_border = true,
    no_rounding = true,
})

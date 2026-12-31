-- Solo el monitor externo: apaga la pantalla de la laptop
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "1" })
hl.monitor({ output = "eDP-1", disabled = true })

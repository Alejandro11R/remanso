-- El menú de apagado del nivel Ahorro (wlogout). Lo demás está en alejo/layer_rules.lua
alejo.layer_rule({ name = "remanso-apagado", match = { namespace = "logout_dialog" }, blur = true, ignore_alpha = 0 })

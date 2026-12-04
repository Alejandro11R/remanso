# custom: your own changes

Updating alejo dots never touches this folder. It is loaded last, so it wins.

| File | For |
|---|---|
| `keybinds.lua` | shortcuts |
| `keyboard.lua` | keyboard layout |
| `defaults.lua` | terminal, editor and file manager |
| `env.lua` | language and graphics |
| `startup.lua` | programs that open at login |
| `settings.lua`, `decorations.lua`, `animations.lua` | how it behaves and looks |
| `window_rules.lua`, `layer_rules.lua` | rules for windows, bar and menus |
| `monitors.lua`, `workspaces.lua` | screens and workspaces |
| `laptops.lua` | laptop settings |

To reuse a key that already has an action, call `alejo.unbind` first:

```lua
alejo.unbind("SUPER", "E")
alejo.bind("SUPER", "E", alejo.exec_cmd("nautilus"), { description = "Files" })
```

To change a whole file of `base` or `alejo`, copy it to `custom/replace/base` or `custom/replace/alejo` and edit the copy.

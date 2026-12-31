-- Cómo se abre cada programa. Los grupos llevan etiqueta (tag): en custom/window_rules.lua puedes usarlas:
--   alejo.window_rule({ name = "mis navegadores", match = { tag = "browser" }, workspace = "2" })
-- Para saber la clase de una ventana abierta: hyprctl clients
local function regla(nombre, donde, que)
  que.name, que.match = "remanso-" .. nombre, donde
  alejo.window_rule(que)
end
local function clases(...) return { class = "^(" .. table.concat({ ... }, "|") .. ")$" } end
local function parte(ancho, alto) return ("(monitor_w*%s) (monitor_h*%s)"):format(ancho, alto) end

-- --- Transparencia: "con el foco sin el foco" ---
regla("navegadores", clases("[Ff]irefox(-esr|-bin)?", "org.mozilla.firefox", "[Gg]oogle-chrome(-beta|-dev|-unstable)?", "chrome-.+-Default", "[Cc]hromium",
  "[Mm]icrosoft-edge(-stable|-beta|-dev)?", "[Bb]rave-browser(-beta|-dev|-unstable)?", "[Tt]horium-browser", "[Cc]achy-browser", "zen(-alpha)?"),
  { tag = "+browser", opacity = "0.99 0.8" })
regla("codigo", clases("codium|codium-url-handler|VSCodium", "VSCode|code|code-url-handler", "jetbrains-.+", "dev.zed.Zed", "antigravity"), { tag = "+projects", opacity = "0.9 0.8" })
regla("mensajes", clases("[Dd]iscord", "[Ww]ebCord", "[Vv]esktop", "[Ff]erdium", "[Ww]hatsapp-for-linux", "ZapZap|com.rtosta.zapzap",
  "org.telegram.desktop|io.github.tdesktop_x64.TDesktop", "teams-for-linux", "im.riot.Riot|Element"), { tag = "+im", opacity = "0.94 0.86" })
regla("archivos", clases("[Tt]hunar", "org.gnome.Nautilus", "[Pp]cmanfm-qt", "app.drey.Warp"), { tag = "+file-manager", opacity = "0.9 0.8" })
regla("terminales", clases("com.mitchellh.ghostty|ghostty", "org.wezfurlong.wezterm|wezterm", "Alacritty", "kitty|kitty-dropterm"), { tag = "+terminal", opacity = "0.9 0.7" })
regla("textos", clases("gedit", "org.gnome.TextEditor", "mousepad"), { opacity = "0.8 0.7" })
regla("varios", clases("deluge", "seahorse"), { opacity = "0.9 0.8" })
regla("musica", clases("[Aa]udacious"), { tag = "+multimedia", no_blur = true, opacity = "0.94 0.86" })

-- --- Video, fotos y juegos: sus colores tal cual, y sin trabajo de más ---
regla("video", clases("[Mm]pv", "vlc", "com.github.rafostar.Clapper"), { tag = "+multimedia_video", no_blur = true, opacity = "1.0 1.0" })
regla("video-flotante", clases("[Mm]pv", "com.github.rafostar.Clapper"), { float = true })
regla("fotos", clases("eog", "org.gnome.Loupe", "evince"), { tag = "+viewer", float = true, center = true, opacity = "1.0 1.0" })
regla("juegos", clases("gamescope", "steam_app_\\d+"), { tag = "+games", no_blur = true })
regla("juegos-proton", { xdg_tag = "^(proton-game)$" }, { tag = "+games", no_blur = true })
regla("sin-suspender", { class = ".*" }, { idle_inhibit = "fullscreen" })   -- a pantalla completa, el equipo no se duerme

-- --- Ajustes: flotan en el centro ---
local ajustes = { tag = "+settings", float = true, center = true, size = parte(0.7, 0.7), opacity = "0.8 0.7" }
local function copia(t) local c = {}; for k, v in pairs(t) do c[k] = v end return c end
regla("ajustes", clases("pavucontrol|org.pulseaudio.pavucontrol|com.saivert.pwvucontrol", "nm-applet|nm-connection-editor", "blueman-manager", "wihotspot(-gui)?",
  "qt5ct|qt6ct", "gnome-disks", "[Bb]aobab|org.gnome.[Bb]aobab", "file-roller|org.gnome.FileRoller", "btrfs-assistant", "timeshift-gtk",
  "xdg-desktop-portal-gtk", "org.kde.polkit-kde-authentication-agent-1"), copia(ajustes))
regla("ajustes-por-titulo", { title = "^(ROG Control|Kvantum Manager)$" }, copia(ajustes))
regla("pantallas-y-tema", clases("nwg-displays", "nwg-look"), { float = true, center = true })
regla("monitor-del-sistema", clases("gnome-system-monitor|org.gnome.SystemMonitor", "io.missioncenter.MissionCenter"), { tag = "+viewer", float = true, center = true, opacity = "0.82 0.75" })

-- --- Herramientas que se abren un momento ---
regla("herramientas", clases("[Bb]itwarden", "org.kde.kwalletmanager", "nvidia-settings", "hyprpwcenter", "com.github.wwmm.easyeffects", "com.github.hyprmod", "io.github.amit9838.mousam",
  "org.cachyos.KernelManager", "org.cachyos.cachyos-pi", "CachyOSHello", "octopi(-cachecleaner|-repoeditor)?", "com.shellyorg.shelly", "garuda-assistant", "mainline-gtk"),
  { float = true, center = true, size = parte(0.6, 0.65) })
regla("calculadoras", clases("org.gnome.Calculator", "[Qq]alculate-gtk"), { float = true, center = true, size = parte(0.25, 0.5) })
regla("a-su-tamano", clases("yad", "hyprland-share-picker", "hyprland-donate-screen", "nz.co.mega.megasync", "[Zz]oom", "onedriver(-launcher)?", "[Ff]erdium"), { float = true, center = true })

-- --- Preguntas y ventanas secundarias ---
regla("contrasena", clases("hyprpolkitagent", "xfce-polkit", "mate-polkit", "polkit-(mate|gnome)-authentication-agent-1"), { float = true, center = true })
regla("contrasena-por-titulo", { title = "^Authentication [Rr]equired$" }, { float = true, center = true })
regla("abrir-y-guardar", { title = "^(Save As|Open Files?|Add Folder to Workspace)$" }, { float = true, center = true, size = parte(0.7, 0.6) })
for clase, principal in pairs({ ["[Tt]hunar"] = ".*[Tt]hunar.*", ["codium|codium-url-handler|VSCodium"] = ".*([Cc]odium).*", ["[Ss]team"] = "[Ss]team", ["com.heroicgameslauncher.hgl"] = "Heroic Games Launcher" }) do
  local q = { class = "^(" .. clase .. ")$", title = "negative:^(" .. principal .. ")$" }
  regla("secundaria-" .. clase:match("%w[%w.]+"), q, { float = true, center = true })
end
-- Las sugerencias de los editores de JetBrains son ventanas: que no quiten el teclado
regla("jetbrains", { class = "^(jetbrains-.+)$", title = "^win\\d+$" }, { no_initial_focus = true })

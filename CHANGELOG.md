# Changelog

[Español](CHANGELOG.es.md)

## Unreleased

### Added

- Visual polish and new controls: `wlogout` moves to Remanso glass with `Inter` and a Spanish layout (`layout.es`); the Pomodoro/timer tab (`Pestana.qml`) uses dense glass, a calm Fog fade-in and Instrument Serif readout; the wallpaper picker (`Fondos.qml`) displays and searches by world name and phrase; the panel (`SUPER + X`) adds a light/dark mode toggle button; and `alejo theme [light|dark|toggle]` switches mode from the terminal.
- Personalization: support for `~/.config/alejodots/mundos.custom.json` (merged over `mundos.json` to name your own wallpapers), dynamic `btop` theme generated on wallpaper change (`~/.config/btop/themes/remanso.theme`), native 3-finger horizontal touchpad gesture to switch workspaces, and calm emoji-free prompts/notifications in `QuickLook.sh`, `QuickNotes.sh` and `ScreenRecord.sh`.
- The terminal follows the world. kitty lets a little of the wallpaper through on Balanced and more on Full, with a soft cursor trail; on Saver it stays opaque. Only the background turns see-through: Hyprland no longer fades the whole window, so the text stays sharp. Tabs are slanted and numbered, the active one in your world's accent, in dark and light mode. `alejo effects` changes the colors at once; the new transparency shows in the terminals you open after the change (the drop-down one at your next login). Quick Look and the opencode windows stay opaque. An update gives older installs the new terminal too.
- The Animations menu (SUPER + Shift + A) first offers to go back to Fog and marks the one you have on. If custom/animations.lua had something of yours, it saves it as custom/animations.lua.antes before replacing it. Its presets no longer turn animations back on in Saver. Fixed: 00-default, 01-default - v2 and Mahaveer - me-2 broke the configuration with Hyprland 0.57.
- Stage 3, wrap-up: the rofi menus speak Remanso's language. Emoji, clipboard, calculator, web search, shortcuts, music, wallpaper effects, Waybar styles and layouts, animations, zsh themes, rofi themes, SSH and monitor profiles ask in Spanish or English, as Remanso is set, in a calm voice and with no emojis, and so do the notifications they send. A copied picture now reads "[Image]" (or "[Imagen]"). The window switcher (`SUPER + Ctrl + S`) asks in your language too. If a menu is opened without its script, its theme falls back to calm English.
- Stage 3f of the new look: Fog transitions. On Balanced, windows appear and leave with a fade, barely growing; one desktop fades into the other without sliding; the launcher, notifications, panels, the overview and the dropdown terminal fade in; and on a new wallpaper the old one slowly dissolves into it (1.5 s). When they rearrange, windows still slide into place, with the same soft curve. Full does the same, slower and wider (the wallpaper in 2 s), and no longer bounces, in its panel preview either. Saver stays the same. Your animations in `custom/animations.lua` still win.
- Stage 3e of the new look: the overview (`SUPER + A`), calm. Only the desktops in use (and the ones on screen), big, each with the shape and wallpaper of its screen, and a narrow "+" for the first free one; the wallpaper's world and phrase on top and a help line in your language. It opens already visible on the screen you are on and the process ends when it closes (nothing stays in memory). ← → choose, `Enter` goes, `Esc` closes; drag a window to another desktop or to "+", middle click closes it. In Saver the windows are a still picture. The hot corner and the blur behind it are gone. Fixed: going, moving and closing from the overview work again with Hyprland 0.57's Lua configuration.
- Stage 3d of the new look: the clock panel, calm. Almost solid glass, the date in Instrument Serif and the rest in Inter. Up front, the calendar with its note, the music (or the world's name and phrase when nothing plays) and the four mode chips. The big clock (already in the island) and the rings are gone: CPU, memory, heat and battery sit in one faint line that turns yellow or red only when something runs high. Warm light, do not disturb and heat care are small buttons that show their name on hover; effects live behind ⚙. The music-only view shows the song times. In English, the calendar weekday letters are now in English.
- Stage 3c of the new look: the lock screen. The wallpaper stays sharp with a fog of the theme colour rising from the bottom (drawn once when the wallpaper changes). The laptop screen shows the hour (12 h, no AM/PM), the date, the world's name and phrase and a glass password field; the other screens show only their world. `bloquear.sh` decides this right before locking (hypridle's `lock_cmd`), so it is right with a new monitor or with the lid closed and a monitor plugged in; if anything fails, hyprlock opens anyway with the password on every screen. The weather and the user name left; the battery shows only when low. Fixed: with no music, a blue square no longer shows where the cover goes.
- Stage 3b of the new look: notifications come out centred under the island, in glass and in Inter; the panel opens on the right with only what arrived and a thin row (volume, brightness, lock, airplane, mute, Bluetooth). The texts are in your language, also when the bar wakes the notifications up. Music and the power buttons stay in the clock panel and the bar.
- Stage 3a of the new look: the launcher (`SUPER + D`), the finder (`SUPER + Space`) and every rofi menu in the same glass as the bar, a single list in the middle, the search in Instrument Serif and in your language, Tab to change mode.
- Stage 1 of the new look (calm dreamcore): the bar as two glass islands, the hour in Instrument Serif and the short date in Remanso's language, Inter and Instrument Serif fonts included, windows with air and a thin border also when alone, a soft appearing animation, and the empty desktop showing the world's name and phrase instead of repeating the hour.
- `update.sh`: shows what is new, makes a backup and keeps the files you edited.
- `uninstall.sh`: brings back what you had before and deletes nothing.
- Automatic tests, contributing guide and issue forms.
- `install.sh --reset`, to replace the files you edited too.
- Getting started guide in both READMEs.
- The terminal, the power menu, the folders and GTK windows such as Thunar take their colors from the wallpaper.
- Four new wallpapers: city, sea, pines and mountains. If you already had Remanso, copy them from `assets/wallpapers`.

### Changed

- Modes: Study, Night and Light, from the panel (`SUPER + X`) or with `alejo mode`. The panel also has warm light, do not disturb and heat care.
- When the PC stays hot, the desktop turns off blur, shadows and then animations, and brings them back when it cools down. `alejo heat off` turns this off.
- New `alejo` command: check the desktop, see your real shortcuts, change the wallpaper and update.
- SUPER + SHIFT + K shows the shortcuts that are really loaded. Before, the list was wrong.
- The settings are now in three folders: `hypr/base`, `hypr/alejo` and `hypr/custom`. Yours go in `custom`, and updating never touches it. Changes you made before are moved there.
- Installing keeps your keyboard layout. Before, it set the Latin American one for everyone.
- Removed 246 files that were not used, including the terminal theme menu: the terminal follows the wallpaper. Updating does not delete them from your computer.
- The shortcut help (`SUPER + H`) now shows the right keys for the recorder, Pomodoro, workspaces, window swap and tracks.
- The install steps stop if the download fails.
- Updating no longer replaces the icons or the window theme you chose.
- New wallpaper picker (`SUPER + W`): wallpapers in an arc, search by name, filter by color with `Tab` and a preview of the colors the desktop will take. It uses memory only while open. If Quickshell is missing, the old menu opens.
- `SUPER + SHIFT + P` opens a side tab with Pomodoro, timer and stopwatch, and they can be paused. Time keeps running when the tab is closed. While a countdown runs, a thin line at the top of the screen fills up (it closes by itself when it ends); on the Saver level the time shows in the bar. Without Quickshell, the rofi menu opens, now with pause and stopwatch too.
- The wallpaper change animation follows the effects level: a short fade on Saver (and when the PC is hot or in heavy work mode), a soft grow on Balanced and a wave on Full.
- The project is now called **Remanso** (before, alejo dots). The repository is `Alejandro11R/remanso`, the web page is at https://alejandro11r.github.io/remanso/ and the command is still `alejo`. Old links and `git clone` addresses keep working.
- New logo: a calm wave that lets a drop fall. The files are in `assets/logo` (for dark and light backgrounds, and an icon that reads at 16 px).
- New cover at the top of both READMEs: the logo and the desktop with its panel open. It is rebuilt from `assets/portada/portada.html` when the screenshots change.
- Update with a way back: if Hyprland finds errors in the new configuration, `alejo update` brings back the one you had, keeps the new one aside in `_alejodots_roto_DATE` and puts the folder back on your version to try again.
- The Island: the volume, the brightness, the new song and the Pomodoro show in a pill at the top center, under the bar, that changes shape with each notice and tucks itself away. It only opens while it is shown; `isla-musica.sh` spots the new song (under 2 MB). On the Saver level the notifications stay.
- The lock screen shows the song that plays (title, artist, whether it is paused) and its cover. Without music nothing shows.
- Desktop widgets: time, date, weather and song over the wallpaper, only while the workspace is empty. `escritorio-vigia.sh` listens to Hyprland (about 2 MB) and opens or closes the piece; with windows it does not exist. They do not show on the Saver level or when `~/.config/alejodots/widgets` says `no`.
- Panel: the effect levels are picked from small pictures made with your wallpaper. Saver: flat windows; Balanced: rounded with a soft shadow; Full: glass, a large shadow and a bounce on hover. They use no GPU effects.
- New bar: three islands together at the center, hanging from the top edge like a notch, with the logo and the power button in the corners. Temperature and battery get their own, larger capsule and turn amber (80 °C or 30%) or red (88 °C or 15%). Volume and Wi-Fi show only their icon. On hover colors change softly, the active workspace stretches and the logo lights up with a glow; nothing moves on its own, so it costs the same as before. The logo opens one launcher: another click closes it.
- Light mode: `SUPER + SHIFT + T` (`wallpaper-theme.py --toggle`) switches the whole desktop between the dark palette and a light one with the same wallpaper hue. Windows and folders use the Flat-Remix Light themes, apps get `prefer-light`, the lock screen brightens its picture instead of darkening it. The mode is saved in `~/.config/alejodots/mode` and kept on a new wallpaper and on `install.sh`. Dark mode is unchanged.
- Calendar notes: tap a day in the panel calendar to write a short note (up to 80 characters); days with a note get a dot and today's note shows when the panel opens. `alejo note [date] [text]` reads and writes them in `~/.config/alejodots/notes.json`; a damaged file is kept aside as `notes.json.roto`. Nothing runs in the background.
- The workspace overview takes the wallpaper colors and follows light and dark mode, instead of fixed purple colors.
- Fedora: the downloads (fonts, cursor and theme) say which one is coming, how many are left, and show a progress bar, so the installer never looks stuck.
- Fedora: respects `tuned-ppd` (Fedora's power profiles) and RPM Fusion's `ffmpeg` instead of asking for packages that clash with them. The power profile scripts work with `tuned-ppd` through `perfil-energia.sh`. The password window on Fedora is `mate-polkit`: the COPR `hyprpolkitagent` needs an older Qt than Fedora's `quickshell`, and `dnf` would quietly leave `quickshell` out.
- Fedora 45 or later: the same installer translates every program to its Fedora name, asks before enabling three COPR repositories, and downloads the Nerd fonts, the Bibata cursor and the Flat-Remix theme from their official releases with a checksum. `--no-packages` now works on any distribution. The one-line installer, the system clean-up and the OCR hint work on Fedora too.
- Light mode bar: the heat and battery capsule is softer with dark text, empty workspace dots can be seen, and an almost grey wallpaper still gives the light accent a little of its color instead of a dull grey. Dark mode colors do not change.
- Install with one line: `curl -fsSL https://alejandro11r.github.io/remanso/instalar | bash`. It downloads Remanso to `~/remanso`, shows what would change and asks before installing.
- Fixed: on a laptop the installer stopped with "adapt.py: no encontré lo que debía cambiar en AutoPowerProfile.sh". The power script already finds the charger by itself.
- `install.sh --dry-run` lists each configuration file it would copy, replace or keep.
- `install.sh` keeps the files you edited. If Remanso also changed one, the new version is left beside it, ending in `.new`.
- The update button opens `update.sh`. The old one looked for a file that did not exist.
- The password window no longer crashes at login. Two copies were started and one of them closed with an error.
- Removed `SUPER + T`, which needed `wallust` and did not work: the colors already follow the wallpaper (`SUPER + W`). Also removed three scripts nothing used.
- The settings menu (`SUPER + SHIFT + E`) has 18 options that work, in Spanish and English. Removed 14 that were broken, did nothing or edited the files that updating replaces (your changes go in `hypr/custom`), and joined two that opened the same program.
- Battery care: unplugged at 20 % or less, the desktop switches to Light, and plugging in brings everything back (`alejo battery off` turns this off). Before, every change in the battery percent reset the power profile and undid the Light mode and the heat care.
- Logging in no longer runs the old dark/light script: it restarted the bar, notifications and menus, tried random window and icon themes, and started a second wallpaper program. The colors already come from the wallpaper.
- Removed what nothing used: 8 scripts (Starship, Ghostty, SDDM and lock wallpaper, weather units, 12/24 h clock, dark/light), the `SUPER + CTRL + G` shortcut for Ghostty themes, the `hypr/lua` templates and the bar module files no layout loads.
- The bar layout menu (`SUPER + ALT + B`) no longer offers the modules file, which left the bar empty.
- Effects levels: Saver, Balanced and Full. The installer picks one from the computer's cores and memory, and you can change it in the panel or with `alejo effects`. Heat and battery care still turn effects down from any level. When updating, it picks one once; after that, the one you choose stays.
- The Pomodoro menu no longer says "Search Clipboard" at the top: it now says what it is for.
- Panel (`SUPER + X`): the clock is no longer squeezed under the stats; the panel height now comes from its content. And if the mode, heat care or a shortcut changes something while the panel is open, it shows within seconds.

## First public version (2026-12-02)

- Colors from the wallpaper, panel, lock screen, heat alert and heavy work mode.
- Installer that adapts to each PC.
- Main messages in English and Spanish.
- Based on [Hyprland-Dots](https://github.com/LinuxBeginnings/Hyprland-Dots). See [CREDITS.md](CREDITS.md).

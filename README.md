<p align="center"><img src="assets/portada/portada.webp" alt="Remanso: the wallpaper picker and the worlds by the hour, on a Hyprland desktop that takes its colors from the wallpaper" width="100%"></p>

[Español](README.es.md) · [See the web page](https://alejandro11r.github.io/remanso/) · [Getting started](#getting-started)

A **Hyprland 0.57+ desktop (Lua configuration)** that takes its colors from your wallpaper and adapts to your computer: it picks an effects level for it, turns effects down when the PC gets hot and saves battery when needed. Used every day on a laptop with an Intel Celeron N4020.

Made for Remanso: the Dynamic Island and the bar, the panel, the wallpaper picker, the Customize window, the worlds by the hour, the lock screen, the effects levels with heat and battery care, the `remanso` command, the installer and the wallpapers.

## Screenshots

| Windows | Dynamic Island (`SUPER + I`) |
| :---: | :---: |
| ![Three tidy windows](assets/capturas/ventanas-en.webp) | ![The open Dynamic Island](assets/capturas/panel-en.webp) |

| Wallpapers (`SUPER + W`) | Worlds by the hour |
| :---: | :---: |
| ![The wallpaper picker with its colors](assets/capturas/fondos-en.webp) | ![A wallpaper for the morning, the day, the evening and the night](assets/capturas/horas-en.webp) |

| Customize (`SUPER + ,`) | Lock screen (`CTRL + ALT + L`) |
| :---: | :---: |
| ![The Customize window](assets/capturas/personalizar-en.webp) | ![The lock screen](assets/capturas/bloqueo-en.webp) |

## What you get

- **Colors from your wallpaper:** bar, borders, menus, terminal, folders, windows, notifications, panel, power menu and lock screen.
- **Wallpaper picker** (`SUPER + W`): your wallpapers in an arc, search by name, filter by color with `Tab`, and the colors your desktop will take before you apply it. It closes completely when you pick one. The change animation follows the effects level.
- **Panel** (SUPER + X or a click on the clock) in glass: the date and weather on top, the calendar with notes, the music (or the wallpaper's world when nothing plays) and the mode; the PC status in one line that only lights up when something runs high; effects behind ⚙. It closes completely when hidden. Tap a day to write a short note for it (`Enter` saves, empty deletes); days with a note get a dot. Also from the terminal: `remanso note 2026-12-24 Dinner`.
- **Modes** in the panel: Study, Night (warm light, lower brightness) and Light (no effects, Eco). Normal brings everything back.
- **Heat alert:** logs the temperature and tells you which program uses the most CPU. Report: `heat-report`.
- **Effects levels:** Saver (no blur, shadows or animations), Balanced (made for a Celeron) and Full (strong blur, big shadows, long, soft animations). The installer picks one for your computer; change it in the panel or with `remanso effects`. In the panel, each level is picked from a small picture that shows it.
- **Two glass islands for a bar:** at the center the workspaces, the hour in a serif letter, the short date and the song; on the right the status and the power button. The glass takes the wallpaper's color. The temperature only shows when it is hot (amber or red), next to the battery.
- **Remanso's letters:** Instrument Serif for the hour and the phrases, Inter for the rest. Both are free (OFL) and the installer copies them to `~/.local/share/fonts/remanso`.
- **Windows with air:** even a single window has space around it, soft corners and a thin border in the wallpaper's color; only full screen removes them. Windows appear growing a little.
- **Launcher and menus in glass:** `SUPER + D` and `SUPER + Space` open a single list in the middle, with the search in a serif letter and in your language ("What shall we open?"). Tab moves between apps, files, terminal and windows. Every rofi menu (clipboard, emojis, shortcuts, wallpapers…) uses the same style; the old ones stay in the style picker (`SUPER + CTRL + R`).
- **Notifications in glass:** they come out centred under the island, in Inter and in your language. The panel (`SUPER + SHIFT + N` or the bell) opens on the right with what arrived, "Do not disturb", volume, brightness and four small buttons (lock, airplane, mute and Bluetooth). Empty, it says "All is calm.".
- **Light mode:** `SUPER + SHIFT + T` turns the whole desktop light with the same wallpaper colors, and back: bar, panel, terminals, menus, notifications, windows, folders and the lock screen. Brave and web pages follow it too. It stays after a restart, a new wallpaper or an update.
- **A terminal that follows the world:** kitty lets a little of the wallpaper through on Balanced and more on Full (opaque on Saver); only the background does, the text stays sharp. A new level shows in the terminals you open after the change. Its slanted, numbered tabs take your world's color.
- **Effects that follow the heat:** at 88 °C for 2 minutes, blur and shadows turn off; at 92 °C, animations too. They come back when the PC cools down.
- **Battery care:** unplugged, it uses Eco mode; at 20 % it switches to Light. Plugging in the charger brings everything back.
- **Heavy work mode:** turns effects off. If you use herdr, it also limits its agents to one core.
- **Lock screen** in the same calm place: your wallpaper sharp, with a fog of its colour rising from the bottom. On the laptop, the hour, the date, the world's name and phrase and the password; on the other screens, only their world. The song that plays and a low battery appear at the top only when there is something to show. The music keys work without unlocking. With `remanso depth on`, on a wallpaper with a character the big hour goes behind it.
- **Unified bar & Dynamic Island v2 (Quickshell, NotchNook-style):** three live styles (**OLED Notch**, **Glass Notch**, and **Floating Pill**) selectable in `Customize`. Center pill with Instrument Serif clock, short date, optional weather, **Split Bubble** (two live activities at once), touchpad gestures, keyboard-layout / audio-output / `submap` OSDs, and a horizontal 4-tab Hub (**Now** with 5-day strip, Pomodoro, **on-demand camera Mirror**, recording, screenshot + `swappy` annotate, OCR, player with synced `lrclib.net` lyrics and `#1/#2` switcher · **Tray** with visual File Shelf, `Ctrl+V` `text/uri-list` copy and recent `cliphist` entries · **Control** with per-app audio mixer, inline Audio/Wi-Fi/Bluetooth pickers, energy profiles, toggles, modes and updates · **Calendar** with weather and notes). Waybar remains available as the **Saver** fallback or via `remanso bar waybar`.
- **Native Quickshell suite (0 MB at idle):** unified Spotlight launcher (`SUPER + Space` with Apps + open windows + `Scratch`, Clipboard with filters & live image preview, Calculator `=`, and Actions `>`), native Power Menu (`L/S/E/H/R/U`), 8× loupe Color Picker (`SUPER + ALT + K`), Quick Notes (`SUPER + ALT + N`), **6 curated palettes** (Catppuccin, Nord, Tokyo Night, Gruvbox, Everforest, Rosé Pine) alongside *Wallpaper* (`remanso palette`), optional subtle UI micro-sounds, unified `fontconfig`, and the Qt6 **SDDM "Remanso"** login theme (`sudo bash installer/sddm-remanso.sh`; `--quitar` brings back the login screen you had, and the same goes for `installer/plymouth-remanso.sh` and the boot screen).
- **Refined window behavior:** floating snap, initial workspace tracking, bottom-right pinned `PiP` without dimming, floating localized dialogs, lightweight minimize/restore stack (`SUPER + CTRL + M` / `SUPER + CTRL + SHIFT + M`), quick opacity cycle (`SUPER + O`), and top-right `swaync` notifications clear of the Island.
- **Worlds:** while the desktop is empty, the name of the world (the Remanso wallpaper you have on) and its phrase show at the bottom left, in your language. A wallpaper of your own shows nothing. When a window opens it goes away and uses no memory. To turn it off: `echo no > ~/.config/alejodots/widgets`.
- **Pomodoro, timer and stopwatch** (`SUPER + SHIFT + P`) in a side tab, with pause. Time keeps running when you close it. While a countdown runs, a thin line at the top of the screen fills up; on the Saver level the time shows in the bar instead.
- **Overview** (`SUPER + A`): only the desktops in use, big, each with its screen's shape and wallpaper, plus "+" for a new one, under the wallpaper's world. It opens on the screen you are on and closes completely. ← → and `Enter` to go, `Esc` to close; drag a window to another desktop or to "+", middle click closes it.
- Clipboard with images, dropdown terminal, notes and screen recorder.
- Main messages in English and Spanish.

## Install

The automatic installer works on Arch Linux, CachyOS, and other Arch-based distributions (with `pacman`), and on Fedora 45 or later (with `dnf`). The desktop configuration requires Hyprland 0.57 or later with Lua support.

With one line: it downloads Remanso to `~/remanso`, shows what would change and asks before installing.

```bash
curl -fsSL https://alejandro11r.github.io/remanso/instalar | bash
```

Options go after `bash -s --`, for example `| bash -s -- --lang en --no-packages`. You can [read the script first](instalar.sh).

Or step by step:

```bash
git clone https://github.com/Alejandro11R/remanso.git ~/remanso &&
cd ~/remanso &&
./install.sh --dry-run    # lists planned configuration changes
```

If it looks right, install everything:

```bash
./install.sh
```

- It saves what it replaces in `~/.config/_alejodots_backup_DATE`. To go back: `./uninstall.sh`. It deletes nothing.
- It adapts to your graphics, battery, backlight and charger. Arrange your screens with `nwg-displays`; a rotated screen uses the vertical version of the wallpaper when it is in `verticales/`.
- You can run it again. It keeps your current screens and colors.
- Language: `./install.sh --lang en` or `--lang es`.
- Weather is optional: write your city in `~/.config/alejodots/weather.json`.

Tested by simulating Intel and AMD machines. Not tested on NVIDIA.

### Fedora

Fedora does not ship Hyprland 0.57, so the installer asks before enabling three community repositories (COPR): `sdegler/hyprland` (Hyprland and its tools), `alebastr/sway-extras` (`awww`), and `yselkowitz/nwg-shell` (`nwg-displays`). The Nerd fonts, the Bibata cursor, and the Flat-Remix theme are downloaded from their official releases and checked before they are used. The Intel video driver is in RPM Fusion and is only installed if you say yes. Fedora Atomic (Silverblue, Sway Atomic) is not supported.

If you use Sway: Sway and Remanso keep the bar in the same folder (`~/.config/waybar`), so after installing, Sway's bar uses Remanso's configuration. Yours stays in the backup the installer makes.

### Debian, Ubuntu, and other distributions

With Hyprland 0.57 or later, you can use these dotfiles as a starting point for a manual setup. `./install.sh --no-packages` copies the configuration on any distribution; you install the programs in `installer/packages.txt` yourself. Remanso has not been tested on these distributions.

## Getting started

After installing, log out and choose **Hyprland** on the login screen.

1. Press `SUPER + Space` to search for an app or `SUPER + Enter` to open the terminal.
2. Press `SUPER + W` and choose a wallpaper. The bar, menus, and panel take their colors from the image. You can [watch the wallpaper change on the website](https://alejandro11r.github.io/remanso/en.html#escritorio).
3. Open the panel with `SUPER + X` and see all shortcuts with `SUPER + H`.

### If your laptop gets hot

Press `SUPER + F3` to turn on heavy work mode and disable effects. Run `heat-report` in the terminal to see temperatures and the programs that used the most CPU. The report needs readings from the monitor.

### Update or restore your configuration

Start with the dry run in [Update](#update). If you see a `.new` file, compare it with your current file before merging changes. To recover your previous desktop, use the dry run in [Uninstall](#uninstall) to see what will be restored, then run the uninstaller from the repository folder.

### Report a problem

Explain what you did, what you expected, and what happened. Include your distribution and graphics card, plus the output of `hyprctl version` and `hyprctl configerrors` if Hyprland is running. See the [issue reporting guide](CONTRIBUTING.md#report-a-problem).

## The `remanso` command

| Command | What it does |
| :--- | :--- |
| `remanso check` | Says if something is wrong and how to fix it |
| `remanso keys` | Shows your real shortcuts |
| `remanso wallpaper` | Opens the wallpaper picker |
| `remanso worlds [on\|off]` | A wallpaper for each moment of the day; `remanso worlds evening 17:30 05-sand.jpg` changes one |
| `remanso theme [light\|dark\|toggle]` | Shows or switches between light and dark mode |
| `remanso bar [island|waybar]` | Switches between the Dynamic Island bar (Quickshell) and Waybar |
| `remanso palette [name]` | Wallpaper or Catppuccin, Nord, Tokyo, Gruvbox, Everforest, Rosé Pine |
| `remanso customize` | Opens the visual window to customize Remanso |
| `remanso mode [name]` | Changes the mode: normal, study, night or light |
| `remanso heat [off\|on]` | Shows the temperature; turns heat care off or on |
| `remanso effects [saver\|balanced\|full]` | Shows or changes the effects level |
| `remanso battery [off\|on]` | Shows the battery; turns the switch to Light at 20 % off or on |
| `remanso depth [on\|off]` | The hour behind the character on the lock screen (downloads about 640 MB; off deletes it) |
| `remanso update` | Looks for a new version and asks before installing it |

Your own changes go in `~/.config/hypr/custom`. Updating never touches that folder.

## Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `SUPER + Enter` | Terminal |
| `SUPER + Space` | Launcher |
| `SUPER + W` / `CTRL + ALT + W` | Pick wallpaper / random wallpaper |
| `SUPER + X` | Panel |
| `SUPER + ,` | Customize Remanso |
| `SUPER + SHIFT + T` | Light or dark mode |
| `SUPER + A` | Workspace overview |
| `SUPER + Y` | File preview |
| `SUPER + ALT + V` | Clipboard |
| `SUPER + SHIFT + Enter` | Dropdown terminal |
| `SUPER + F2` | Power profile |
| `SUPER + F3` | Heavy work mode |
| `CTRL + ALT + L` | Lock |
| `SUPER + H` | All shortcuts |

## Update

```bash
cd ~/remanso &&
./update.sh --dry-run    # shows what is new
```

If it looks right, update:

```bash
./update.sh
```

It makes a backup first and keeps the files you edited. If Remanso also changed one of them, the new version is left beside it, ending in `.new`. If Hyprland finds errors in the new configuration, the one you had comes back by itself: the new one is kept aside in `~/.config/_alejodots_roto_DATE` and the next update tries again.

## Uninstall

```bash
./uninstall.sh --dry-run    # shows what it would do
./uninstall.sh
```

It brings back what you had before and keeps Remanso in `~/.config/_alejodots_removed_DATE`. It does not remove programs, wallpapers or system services.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[GPL v3](LICENSE). The base configuration and many of the scripts come from [Hyprland-Dots (KoolDots)](https://github.com/LinuxBeginnings/Hyprland-Dots), modified. Some included files have other licenses: see [CREDITS.md](CREDITS.md).

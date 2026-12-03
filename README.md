# alejo dots

[Español](README.es.md) · [See the web page](https://alejandro11r.github.io/alejodots/)

A **Hyprland 0.57+ desktop (Lua configuration)** made for modest computers. It is used every day on a laptop with an Intel Celeron N4020.

It is a modified version of [Hyprland-Dots (KoolDots)](https://github.com/LinuxBeginnings/Hyprland-Dots). See [CREDITS.md](CREDITS.md).

## Screenshots

| Desktop | Panel (`SUPER + X`) |
| :---: | :---: |
| ![Desktop](assets/laptop_preview.png) | ![Panel](assets/panel_preview.png) |

| Wallpapers (`SUPER + W`) | Vertical screen |
| :---: | :---: |
| ![Wallpapers](assets/wallpapers_preview.png) | <img src="assets/monitor_preview.png" alt="Vertical screen" width="180"> |

## What you get

- **Colors from your wallpaper:** bar, borders, menus, notifications, panel and lock screen.
- **Panel** with clock, weather, music, calendar and system status. It closes completely when hidden.
- **Heat alert:** logs the temperature and tells you which program uses the most CPU. Report: `heat-report`.
- **Heavy work mode:** turns effects off. If you use herdr, it also limits its agents to one core.
- **Lock screen** that matches the desktop.
- Workspace overview, clipboard with images, dropdown terminal, notes, Pomodoro and screen recorder.
- Main messages in English and Spanish.

## Install

The automatic installer uses `pacman` and is designed for Arch Linux, CachyOS, and other Arch-based distributions. The desktop configuration requires Hyprland 0.57 or later with Lua support.

```bash
git clone https://github.com/Alejandro11R/alejodots.git ~/alejoDots
cd ~/alejoDots
./install.sh --dry-run    # shows what it would do, changes nothing
./install.sh              # installs everything
```

- It saves what it replaces in `~/.config/_alejodots_backup_DATE`. To go back: `./uninstall.sh`. It deletes nothing.
- It adapts to your graphics, battery, backlight and charger. Arrange your screens with `nwg-displays`.
- You can run it again. It keeps your current screens and colors.
- Language: `./install.sh --lang en` or `--lang es`.
- Weather is optional: write your city in `~/.config/alejodots/weather.json`.

Tested by simulating Intel and AMD machines. Not tested on NVIDIA.

### Debian, Ubuntu, and other distributions

With Hyprland 0.57 or later, you can use these dotfiles as a starting point for a manual setup. Dependencies and system integrations need adapting. The installer still requires `pacman` with `--no-packages`, and alejo dots compatibility on these distributions still needs testing.

## Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `SUPER + Enter` | Terminal |
| `SUPER + Space` | Launcher |
| `SUPER + W` / `CTRL + ALT + W` | Pick wallpaper / random wallpaper |
| `SUPER + X` | Panel |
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
cd ~/alejoDots
./update.sh --dry-run    # shows what is new
./update.sh
```

It makes a backup first and keeps the files you edited. If alejo dots also changed one of them, the new version is left beside it, ending in `.new`.

## Uninstall

```bash
./uninstall.sh --dry-run    # shows what it would do
./uninstall.sh
```

It brings back what you had before and keeps alejo dots in `~/.config/_alejodots_removed_DATE`. It does not remove programs, wallpapers or system services.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[GPL v3](LICENSE). Some included files have other licenses: see [CREDITS.md](CREDITS.md).

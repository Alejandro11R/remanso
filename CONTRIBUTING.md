# Contributing

[Español](CONTRIBUTING.es.md)

Thanks for helping. Messages in English or Spanish are both fine.

## Report a problem

Open an [issue](https://github.com/Alejandro11R/remanso/issues) and tell us:

- What you did, what you expected and what happened.
- Your distribution, graphics card and the output of `hyprctl version`.
- The errors: `hyprctl configerrors`.

Check that your text and screenshots don't show passwords or personal data.

## Send a change

1. Fork the repo and create a branch.
2. Change one thing at a time.
3. Run the tests. They use throwaway folders and don't touch your configuration:

   ```bash
   tests/lint.sh           # syntax
   tests/qml.sh            # opens every Quickshell window and the login screen in a headless sway, and checks what the bar reads (needs sway and jq)
   tests/test_install.sh   # install, update and uninstall (about 6 minutes)
   ```

4. Open a pull request and say what you changed and how you tested it. Add a screenshot if it looks different.

## Rules

- **Keep it light.** The reference machine is an Intel Celeron N4020. Avoid programs that always run and heavy effects.
- **Never lose people's files.** The installer makes a backup first; the uninstaller deletes nothing. Changes to either need a test.
- **Both languages.** In scripts, write messages as `t "español" "english"` (see `config/hypr/UserScripts/lang.sh`).
- **No personal data:** use `$HOME` instead of your own path.
- **Keep the credits** at the top of the files. If you add someone else's work, check its license and add it to [CREDITS.md](CREDITS.md).

Your changes are published under [GPL v3](LICENSE).

## Where things are

| Folder | What it has |
| :--- | :--- |
| `config/hypr/base` | From Hyprland-Dots |
| `config/hypr/alejo` | Shortcuts and settings made for Remanso |
| `config/hypr/custom` | Each person's changes: updating never touches it |
| `config/hypr/UserScripts` | Scripts made for Remanso |
| `config/hypr/scripts` | Scripts, mostly from Hyprland-Dots |
| `config/quickshell/panel` | Panel |
| `config/waybar` | Bar |
| `installer` | Program list and adaptation to each PC |
| `tests` | Automatic tests |

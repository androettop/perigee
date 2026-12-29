# AGENTS.md

Hyprland config plus a Quickshell interface, installed on Arch Linux by `install.sh`.

## Layout

- `config/` is copied as is to `~/.config/`.
  - `hypr/`: Hyprland, in Lua. `hyprland.lua` loads the rest; `greeter.lua` runs the login screen.
  - `quickshell/shell.qml`: the session. `greeter.qml`: the login screen.
  - `quickshell/services/`: singletons with state and data. No visuals.
  - `quickshell/ui/`: windows and panels. `ui/settings/` has one file per settings page.
  - `quickshell/components/`: small reusable pieces (Label, Button, Icon, Slider...).
  - `quickshell/scripts/`: shell helpers the interface calls.
- `omf/perigee/`: the fish prompt, an oh-my-fish theme. The installer copies it to `~/.config/omf/themes/`. It uses terminal color names, and `scripts/apply-theme.sh` derives the terminal palette from the accent.
- `config/quickshell/scripts/apply-theme.sh` also writes the GTK theme, for every GTK 3 app plus rules for Nemo, and `icons.sh` draws its icons. `apps.sh` themes the apps with a style file of their own: libadwaita, Firefox, Qt (through qt6ct), KDE (a `kdeglobals` only our session reads, through `XDG_CONFIG_DIRS`), hyprtoolkit, btop and mpv. It never touches a file the user made. Add a file type there.
- `hypr/user.lua` and `kitty/user*.conf` belong to the user: loaded if they exist, kept by the installer, never part of this repo.
- `tools/`: the login screen installer, `keyring.sh`, which opens the password keyring at login, the wallpaper generator, the shader compiler, `thumbnails-3mf.py`, which gives `.3mf` files a thumbnail in the file manager, and `emojis.py`, which writes `config/quickshell/data/emojis.txt`.
- `vm/`: scripts for the test VM. Not installed.

## Extras

Optional features live outside this repo, each in a folder `~/.config/quickshell/extras/<name>/` with an `Extra.qml` whose root is `Extra` (`components/Extra.qml`): it can set `bar` (an item for the bar) and `settings` (a settings page), and translate its own text with `translations` and `t()`. `services/Extras.qml` loads them at startup; the installer keeps them on update. An extra is a single file: other files in its folder are not visible as QML types, but can be reached with `Qt.resolvedUrl()`.
- `packages.txt`: every package the setup needs, one per line.

## Rules

- Test in the VM, never on the host: `vm/vm sync` copies `config/` and reloads, `vm/vm log` shows the Quickshell log, `vm/vm shot file.png` takes a screenshot. `vm/vm install` runs the installer from this checkout. `vm/vm` alone lists the rest.
- A change is done when the log has no new warnings and the screenshot looks right.
- Everything is in English: code, comments, commits. The UI text is translated in `services/I18n.qml`, where the key is the English text; add the Spanish for every new string.
- Keep it simple. Comment only what the code cannot say. No blur, no layout shifts: anything that appears takes its space beforehand.
- Colors, fonts and sizes come from `services/Theme.qml`. User choices persist through `services/Settings.qml` and `services/Theme.qml` as JSON in `~/.local/state/perigee/`; Hyprland reads them in `hypr/saved.lua`.
- Quickshell 0.3: QML property names must not clash with those of the base type (`width`, `text`, `data`...) or with globals (`console`). Files loaded at runtime need their types referenced statically, as in `ui/SettingsWindow.qml`.
- After editing `shaders/*.frag`, run `tools/shaders.sh`. After editing `tools/wallpapers.py`, run it.

## Commits and releases

[Conventional Commits](https://www.conventionalcommits.org): `feat:` for a new feature, `fix:` for a bug fix, `feat!:` or a `BREAKING CHANGE:` footer for incompatible changes; `refactor:`, `docs:`, `chore:` and `ci:` make no release. Each push to `main` runs semantic-release, which tags the version and publishes `install.sh` and `perigee.tar.gz` in a GitHub release.

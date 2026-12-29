# Perigee

A dark, minimal [Hyprland](https://hyprland.org) setup with its own interface written in [Quickshell](https://quickshell.org): bar, launcher, clipboard, side panel, notifications, screenshots, lock and login screens, and a settings window. No blur, one accent color, English and Spanish.

![screenshot](docs/screenshots/terminals.png)

More in [SCREENSHOTS.md](SCREENSHOTS.md).

## Install

On Arch Linux, as your user:

```sh
curl -fsSL https://github.com/androettop/perigee/releases/latest/download/install.sh | bash
```

It updates the system and installs the latest release: the packages in `packages.txt` and the configs for Hyprland, Quickshell and kitty, which opens fish with oh-my-fish and a theme of its own. The file manager is Nemo, drawn in the same style. It shows a color preview of `.3mf` models. Existing configs are moved to `~/.config/perigee-backup/`. It also offers a login screen (greetd). Run it again to update.

Options: `--yes` asks nothing, `--login-screen` installs the login screen without asking, `--browser=firefox` (or `chromium`, or `none`) picks the browser. Without a browser, it offers one.

### With an AI agent

> Install Perigee on this Arch Linux machine by running `curl -fsSL https://github.com/androettop/perigee/releases/latest/download/install.sh | bash -s -- --yes`. Then tell me where my old configs were backed up, and help me set my keyboard layout, monitors and time zones from the settings window (Super+I).

## Use

| Keys | |
| --- | --- |
| Super | launcher; type `:` for commands |
| Super+/ | every shortcut |
| Alt+Tab | switch windows |
| Super+Ctrl+arrows | resize the window |
| Super+E | files (Nemo) |
| Ctrl+Shift+Esc | task manager (btop) |
| Super+V | clipboard |
| Super+. | emojis |
| Super+N | side panel |
| Super+T | theme |
| Super+I | settings |
| Super+Shift+S, Super+Shift+R | screenshot, recording |
| Super+Shift+T, Super+Shift+C | copy text, or a color, from the screen |
| Super+L, Super+Shift+E | lock, power menu |

Choices are saved in `~/.local/state/perigee/`.

The weather comes from [Open-Meteo](https://open-meteo.com), and only once you set a city. The bar can also show your Claude Code usage; it is off by default.

The bar shows when something is using the microphone, the camera or the screen. Hover it to see which program it is, mute the microphone, see what is being shared or go to its window. Hover the resources for the details: temperatures, network speed and the programs that use the most. The settings let you choose what the right side shows, how, and in which order.

Scrolling on the bar changes the brightness on the left half and the volume on the right; over the workspaces, it switches between them.

The launcher also does sums: type `12*4` and Enter copies the result.

In a screenshot, `d` turns on drawing for that one: arrows, boxes, freehand, text and covers for what should not be seen, before it is copied. A cover can be a solid color, a strong blur, the color around it, or pixels; avoid the pixels for passwords and the like, since they keep more of what was there.

The night light can turn on by itself, at set times or from sunset to sunrise in your city (Super+I).

Apps keep their passwords in an encrypted keyring that opens when you log in. With automatic login it asks for the password the first time.

On a touchpad, three fingers sideways change the workspace.

Your own Hyprland binds and rules go in `~/.config/hypr/user.lua`, and kitty options in `~/.config/kitty/user.conf`. Both load last, and updates keep them.

Firefox, btop, mpv and the GTK, Qt 6 and KDE apps follow the accent, the font and the rounding. Most pick up changes the next time they open, and a Firefox you install later needs to have been opened once before you log in. If you already have your own `userChrome.css`, `mpv.conf`, `qt6ct.conf` or `gtk-4.0/gtk.css`, it stays as it is.

Extras add optional features: clone one into `~/.config/quickshell/extras/<name>/` and log in again.

To go back to the console login: `sudo systemctl disable greetd && sudo systemctl enable getty@tty1`.

## License

[MIT](LICENSE)

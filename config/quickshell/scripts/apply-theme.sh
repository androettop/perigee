#!/usr/bin/env bash
# apply-theme.sh <accent #rrggbb> <opacity> <gaps> <border> <rounding> <font> <points> <GNOME accent name>
set -eu
hex=${1#\#}
run="$XDG_RUNTIME_DIR/perigee"
mkdir -p "$run"
echo $$ > "$run/theme-latest"
hyprctl eval "hl.config({
  general = { gaps_in = $(($3 / 2)), gaps_out = $3, border_size = $4,
              col = { active_border = \"rgba(${hex}73)\" } },
  decoration = { rounding = $5 } })" >/dev/null

# Dragging a slider starts many of these. The rest goes one at a time, and only for the latest.
exec 9> "$run/theme-lock"
flock 9
[ "$(cat "$run/theme-latest")" = $$ ] || exit 0

# The terminal colors, all from the accent: the background, the text and the grays take its hue, the other
# hues lean towards it, blue is the accent itself and cyan (the Arch logo) nearly so.
palette() {
  awk -v hex="$1" '
    function rgb(h, s, v, i, f, p, q, t, r, g, b) {
      h = (h % 360 + 360) % 360 / 60; i = int(h); f = h - i
      p = v * (1 - s); q = v * (1 - s * f); t = v * (1 - s * (1 - f))
      if (i == 0) { r = v; g = t; b = p } else if (i == 1) { r = q; g = v; b = p }
      else if (i == 2) { r = p; g = v; b = t } else if (i == 3) { r = p; g = q; b = v }
      else if (i == 4) { r = t; g = p; b = v } else { r = v; g = p; b = q }
      return sprintf("#%02x%02x%02x", r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5)
    }
    function lean(h0, k, d) { d = (H - h0 + 540) % 360 - 180; return h0 + k * d }
    BEGIN {
      r = strtonum("0x" substr(hex, 1, 2)) / 255; g = strtonum("0x" substr(hex, 3, 2)) / 255; b = strtonum("0x" substr(hex, 5, 2)) / 255
      M = r > g ? (r > b ? r : b) : (g > b ? g : b); m = r < g ? (r < b ? r : b) : (g < b ? g : b); c = M - m
      H = c == 0 ? 0 : M == r ? 60 * ((g - b) / c) : M == g ? 60 * ((b - r) / c + 2) : 60 * ((r - g) / c + 4)
      S = M == 0 ? 0 : c / M
      tint = S < 0.15 ? 0 : 1
      printf "background %s\nforeground %s\n", rgb(H, 0.30 * tint, 0.075), rgb(H, 0.10 * tint, 0.87)
      printf "color0 %s\ncolor8 %s\ncolor7 %s\ncolor15 %s\n", rgb(H, 0.25 * tint, 0.16), rgb(H, 0.14 * tint, 0.58), rgb(H, 0.10 * tint, 0.74), rgb(H, 0.06 * tint, 0.95)
      split("1 0 0.2|2 120 0.2|3 45 0.2|5 290 0.2|6 175 0.85", hues, "|")
      for (k in hues) {
        split(hues[k], e, " ")
        s = e[3] > 0.5 ? S : 0.45
        printf "color%d %s\ncolor%d %s\n", e[1], rgb(lean(e[2], e[3]), s, 0.9), e[1] + 8, rgb(lean(e[2], e[3]), s * 0.55, 1)
      }
      printf "color4 #%s\ncolor12 %s\n", hex, rgb(H, S * 0.55, 1)
      printf "cursor #%s\nselection_background %s\nselection_foreground %s\n", hex, rgb(H, S * 0.7, 0.35), rgb(H, 0.06, 0.95)
    }'
}

dir="$HOME/.local/state/perigee"
mkdir -p "$dir"
{
  printf 'background_opacity %s\ncursor_text_color #0a0b0a\nurl_color #%s\nfont_family %s\nfont_size %s\n' "$2" "$hex" "$6" "$7"
  palette "$hex"
} > "$dir/kitty.conf"
pkill -USR1 -x kitty || true

# Firefox and GTK 3 apps take the accent from a GTK theme: dark Adwaita with our color.
# The color and the rounding are part of its name because open apps only reload the theme when the name changes.
themes="$HOME/.local/share/themes" icons="$HOME/.local/share/icons"
name="perigee-$hex-$5"
mkdir -p "$themes/$name/gtk-3.0"
# The text is white because Firefox swaps these pairs when it is darker than the background.
# Adwaita has more specific rules for windows without focus, so each of ours is repeated for them.
unfocused() {
  awk 'BEGIN { RS = "}"; ORS = "" }
    { gsub(/\/\*[^*]*\*\//, "") }
    !/\{/ { print; next }
    { i = index($0, "{"); n = split(substr($0, 1, i - 1), s, ","); out = ""
      for (k = 1; k <= n; k++) {
        gsub(/^[ \n]+|[ \n]+$/, "", s[k])
        out = out (k > 1 ? ", " : "") s[k]
        if (s[k] !~ /:backdrop/) out = out ", " s[k] ":backdrop"
      }
      print out " " substr($0, i) "}\n" }'
}
cat > "$themes/$name/gtk-3.0/gtk.css" <<CSS
@import url("resource:///org/gtk/libgtk/theme/Adwaita/gtk-contained-dark.css");
@define-color accent_color #$hex;
@define-color accent_bg_color #$hex;
@define-color accent_fg_color #ffffff;
@define-color theme_selected_bg_color #$hex;
@define-color theme_selected_fg_color #ffffff;
CSS
unfocused >> "$themes/$name/gtk-3.0/gtk.css" <<CSS
selection, *:selected, menuitem:hover, .suggested-action, switch:checked, scale highlight, progressbar progress,
check:checked, radio:checked, check:indeterminate { background-color: #$hex; background-image: none; border-color: #$hex; color: #0a0b0a; }
*:link, *:link:hover { color: #$hex; }

/* Menus are windows of their own, so this reaches every app. */
menu, .csd menu, .csd .menu, .csd .context-menu { font-family: "$6"; background-color: #0a0b0a; background-image: none; border: 1px solid #33342f; border-radius: ${5}px; padding: 4px 0; color: #dcd9cf; box-shadow: none; }
.csd.popup decoration { border-radius: ${5}px; box-shadow: none; }
menu menuitem, .menu menuitem { padding: 6px 14px; border-radius: 0; border: none; text-shadow: none; }
menu menuitem:hover, .menu menuitem:hover { background-color: #22231f; color: #dcd9cf; }
menu menuitem:disabled, .menu menuitem:disabled { color: #8d8b82; }
menu menuitem accelerator { color: #8d8b82; }
menu separator { background-color: #33342f; margin: 4px 0; }
menu menuitem arrow { color: #aba99f; }

/* Every window, dialogs included */
window, dialog, .background, headerbar, .titlebar, notebook > stack, notebook > header, .view, .sidebar, toolbar, statusbar, actionbar > revealer > box,
list, treeview.view header button, frame > border, .dialog-action-area { background-color: #0a0b0a; background-image: none; border-color: #33342f; color: #dcd9cf; box-shadow: none; }
window, dialog { font-family: "$6"; }
button, entry, spinbutton, combobox button { background-color: transparent; background-image: none; border-color: #33342f; border-radius: ${5}px; color: #dcd9cf; box-shadow: none; text-shadow: none; -gtk-icon-shadow: none; }
button:hover, treeview.view header button:hover { background-color: #22231f; background-image: none; }
button:checked, entry:focus { background-color: transparent; border-color: #$hex; box-shadow: none; }
button.suggested-action, button.suggested-action:hover { background-color: #$hex; border-color: #$hex; color: #0a0b0a; }
button:disabled, entry:disabled, label:disabled { background-color: transparent; background-image: none; color: #8d8b82; }
paned > separator, separator { background-color: #33342f; background-image: none; }
.view:selected, .sidebar row:selected, treeview.view:selected { background-color: #$hex; color: #0a0b0a; }

/* The file manager looks like the interface: its background, lines, font and rounding, and nothing raised. */
.nemo-window, .nemo-window * { font-family: "$6"; border-radius: 0; box-shadow: none; text-shadow: none; -gtk-icon-shadow: none; }
.nemo-window, .nemo-window .view, .nemo-window .sidebar, .nemo-window .sidebar .view, .nemo-window toolbar,
.nemo-window menubar, .nemo-window statusbar, .nemo-window .primary-toolbar, .nemo-window notebook > stack,
.nemo-window notebook > header { background-color: #0a0b0a; background-image: none; border-color: #33342f; color: #dcd9cf; }
.nemo-window .sidebar .view { color: #aba99f; }
.nemo-window button, .nemo-window entry { background-color: transparent; background-image: none; border-color: transparent; color: #aba99f; }
.nemo-window entry { border-color: #33342f; color: #dcd9cf; }
.nemo-window button:hover { background-color: #22231f; color: #dcd9cf; }
.nemo-window button:checked, .nemo-window entry:focus { background-color: transparent; border-color: #$hex; color: #dcd9cf; }
/* Joined buttons lose the side where they meet: each keeps its whole border. */
.nemo-window .linked:not(.vertical):not(.x) > button:not(.x):not(.y) { border-width: 1px; border-style: solid; border-radius: ${5}px; }
.nemo-window button, .nemo-window entry { border-radius: ${5}px; }
.nemo-window .view:selected, .nemo-window .sidebar .view:selected { background-color: #$hex; color: #0a0b0a; }
.nemo-window .rubberband { background-color: alpha(#$hex, 0.2); border-color: #$hex; }
.nemo-window paned > separator { background-color: #33342f; background-image: none; }
CSS
cp "$themes/$name/gtk-3.0/gtk.css" "$themes/$name/gtk-3.0/gtk-dark.css"

"$(dirname "$0")/apps.sh" "$hex" "$5" "$6" "$7" "$name"
"$(dirname "$0")/icons.sh" "$icons/$name" "$hex"

if [ "$(gsettings get org.gnome.desktop.interface gtk-theme)" != "'$name'" ]; then
  gsettings set org.gnome.desktop.interface gtk-theme "$name"
  gsettings set org.gnome.desktop.interface accent-color "$8"
fi
gsettings set org.gnome.desktop.interface icon-theme "$name"
# Open apps may still be loading the one before
find "$themes" "$icons" -maxdepth 1 -mmin +1 -name 'perigee-??????*' ! -name "$name" -exec rm -r {} +

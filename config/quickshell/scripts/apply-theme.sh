#!/usr/bin/env bash
# apply-theme.sh <accent #rrggbb> <opacity> <gaps> <border> <rounding> <font> <points> <GNOME accent name>
set -eu
hex=${1#\#}
hyprctl eval "hl.config({
  general = { gaps_in = $(($3 / 2)), gaps_out = $3, border_size = $4,
              col = { active_border = \"rgba(${hex}73)\" } },
  decoration = { rounding = $5 } })" >/dev/null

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
# The color is part of its name because open apps only reload the theme when the name changes.
themes="$HOME/.local/share/themes"
name="perigee-$hex"
if [ ! -e "$themes/$name" ] || [ "$(gsettings get org.gnome.desktop.interface gtk-theme)" != "'$name'" ]; then
  mkdir -p "$themes/$name/gtk-3.0"
  # The text is white because Firefox swaps these pairs when it is darker than the background.
  cat > "$themes/$name/gtk-3.0/gtk.css" <<CSS
@import url("resource:///org/gtk/libgtk/theme/Adwaita/gtk-contained-dark.css");
@define-color accent_color #$hex;
@define-color accent_bg_color #$hex;
@define-color accent_fg_color #ffffff;
@define-color theme_selected_bg_color #$hex;
@define-color theme_selected_fg_color #ffffff;
selection, *:selected, menuitem:hover, .suggested-action, switch:checked, scale highlight, progressbar progress,
check:checked, radio:checked, check:indeterminate { background-color: #$hex; background-image: none; border-color: #$hex; color: #0a0b0a; }
*:link, *:link:hover { color: #$hex; }
CSS
  cp "$themes/$name/gtk-3.0/gtk.css" "$themes/$name/gtk-3.0/gtk-dark.css"
  gsettings set org.gnome.desktop.interface gtk-theme "$name"
  gsettings set org.gnome.desktop.interface accent-color "$8"
  find "$themes" -maxdepth 1 -name 'perigee-??????' ! -name "$name" -exec rm -r {} +
fi

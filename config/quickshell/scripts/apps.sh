#!/usr/bin/env bash
# apps.sh <accent rrggbb> <rounding> <font>: the look of the apps that have a style file of their own.
# They read it when they open. A file made by the user is never touched.
set -eu
hex=$1 radius=${2}px font=$3
note="Made by Perigee: delete this line to keep your own changes"
base=#0a0b0a ink=#dcd9cf muted=#aba99f faint=#8d8b82 line=#33342f selection=#22231f

# ours <file>: whether it can be written. Leaves its folder ready.
ours() {
  [ ! -s "$1" ] || head -1 "$1" | grep -qF "$note" || return 1
  mkdir -p "${1%/*}"
}
# mix <rrggbb> <percent>: the color over the background
mix() {
  printf '#%02x%02x%02x' $(((16#${1:0:2} * $2 + 10 * (100 - $2)) / 100)) $(((16#${1:2:2} * $2 + 11 * (100 - $2)) / 100)) $(((16#${1:4:2} * $2 + 10 * (100 - $2)) / 100))
}

# The archive manager and other libadwaita apps
libadwaita() {
  local file="$HOME/.config/gtk-4.0/gtk.css"
  ours "$file" || return 0
  cat > "$file" <<CSS
/* $note */
:root {
  --accent-bg-color: #$hex; --accent-fg-color: $base; --accent-color: #$hex;
  --window-bg-color: $base; --window-fg-color: $ink; --view-bg-color: $base; --view-fg-color: $ink;
  --headerbar-bg-color: $base; --headerbar-backdrop-color: $base; --headerbar-fg-color: $ink; --headerbar-shade-color: transparent;
  --sidebar-bg-color: $base; --sidebar-backdrop-color: $base; --sidebar-fg-color: $ink;
  --secondary-sidebar-bg-color: $base; --secondary-sidebar-backdrop-color: $base;
  --card-bg-color: $base; --card-fg-color: $ink; --card-shade-color: $line;
  --dialog-bg-color: $base; --dialog-fg-color: $ink; --popover-bg-color: $base; --popover-fg-color: $ink;
  --window-radius: $radius;
}
window, popover, dialog { font-family: "$font"; }
button:not(.circular), entry, .card, list.boxed-list, popover > contents, modelbutton { border-radius: $radius; box-shadow: none; }
list.boxed-list > row:first-child { border-top-left-radius: $radius; border-top-right-radius: $radius; }
list.boxed-list > row:last-child { border-bottom-left-radius: $radius; border-bottom-right-radius: $radius; }
.card, list.boxed-list, popover > contents { border: 1px solid $line; }
headerbar button.text-button:not(.suggested-action):not(.destructive-action) { background-color: transparent; border: 1px solid $line; }
CSS
}

# The browser and its own pages, not the web. The names are Firefox's design tokens.
firefox_tokens() {
  cat <<CSS
    color-scheme: dark !important;
    --color-accent-primary: #$hex !important; --color-accent-primary-hover: #$hex !important; --color-accent-primary-active: #$hex !important;
    --color-accent-primary-selected: #$hex !important; --color-accent-attention: #$hex !important; --focus-outline-color: #$hex !important;
    --link-color: #$hex !important; --link-color-hover: #$hex !important; --link-color-active: #$hex !important;
    --text-color: $ink !important; --text-color-deemphasized: $muted !important; --text-color-accent-primary-selected: $base !important;
    --background-color-canvas: $base !important; --background-color-box: $base !important; --background-color-box-info: $base !important;
    --background-color-list-item-hover: $selection !important;
    --border-color: $line !important; --border-color-deemphasized: $line !important; --border-color-interactive: $line !important; --card-border-color: $line !important;
    --border-radius-xsmall: $radius !important; --border-radius-small: $radius !important; --border-radius-medium: $radius !important;
    --border-radius-large: $radius !important; --border-radius-circle: $radius !important; --border-radius-xlarge: $radius !important; --button-border-radius: $radius !important;
    --box-shadow-level-1: none !important; --box-shadow-level-2: none !important; --box-shadow-level-3: none !important; --card-box-shadow: none !important;
    --button-background-color: $selection !important; --button-background-color-hover: $line !important; --button-background-color-active: $line !important;
    --button-background-color-ghost: transparent !important; --button-background-color-ghost-hover: $selection !important; --button-background-color-ghost-active: $selection !important;
    --button-background-color-primary: #$hex !important; --button-background-color-primary-hover: #$hex !important; --button-background-color-primary-active: #$hex !important;
    --button-text-color: $ink !important; --button-text-color-primary: $base !important; --button-text-color-primary-hover: $base !important; --button-text-color-primary-active: $base !important;
    --input-text-color: $ink !important; --input-text-background-color: $base !important;
    --panel-background-color: $base !important; --panel-text-color: $ink !important; --panel-border-color: $line !important; --panel-border-radius: $radius !important;
    --popup-background-color: $base !important; --popup-border-radius: $radius !important; --popup-border-color: $line !important;
    --page-nav-button-border-radius: $radius !important; --page-nav-button-border-radius-focused: $radius !important;
    --page-nav-button-background-color-selected: $selection !important; --page-nav-button-text-color-selected: #$hex !important;
CSS
}
firefox() {
  local root ini profile
  for root in "$HOME/.config/mozilla/firefox" "$HOME/.mozilla/firefox"; do
    ini="$root/profiles.ini"
    [ -e "$ini" ] || continue
    sed -n 's/^Path=//p' "$ini" | while IFS= read -r profile; do
      [ "${profile:0:1}" = / ] || profile="$root/$profile"
      [ -e "$profile/prefs.js" ] || continue
      if ours "$profile/chrome/userChrome.css"; then
        cat > "$profile/chrome/userChrome.css" <<CSS
/* $note */
:root {
$(firefox_tokens)
    --toolbox-background-color: $base !important; --toolbox-background-color-inactive: $base !important;
    --toolbox-text-color: $ink !important; --toolbox-text-color-inactive: $muted !important;
    --toolbar-background-color: $base !important; --toolbar-text-color: $ink !important;
    --toolbar-field-background-color: $base !important; --toolbar-field-background-color-focus: $base !important;
    --toolbar-field-text-color: $ink !important; --toolbar-field-text-color-focus: $ink !important;
    --toolbar-field-border-color: $line !important; --toolbar-field-border-color-focus: #$hex !important;
    --toolbarbutton-border-radius: $radius !important; --urlbar-border-radius: $radius !important;
    --urlbar-box-background-color: $selection !important; --urlbar-box-background-color-hover: $line !important; --urlbar-box-background-color-focus: $selection !important;
    --urlbarview-background-color-selected: $selection !important; --urlbarview-background-color-hover: $selection !important;
    --tab-background-color: transparent !important; --tab-background-color-hover: $selection !important; --tab-background-color-selected: $selection !important;
    --tab-text-color: $muted !important; --tab-text-color-selected: $ink !important; --tab-icon-fill-loading: #$hex !important;
    --tab-border-radius: $radius !important; --tab-border-color-selected: $line !important;
    --tab-border-color-selected-leading: #$hex !important; --tab-border-color-selected-trailing: #$hex !important;
    --tabs-navbar-separator-color: $line !important; --chrome-content-separator-color: $line !important; --tabpanel-background-color: $base !important;
    --sidebar-background-color: $base !important; --sidebar-text-color: $ink !important;
    font-family: "$font" !important;
}
#appMenu-menu-message, #PanelUI-fxa-menu-message { display: none !important; } /* an ad to sign in */
CSS
      else
        continue
      fi
      if ours "$profile/chrome/userContent.css"; then
        cat > "$profile/chrome/userContent.css" <<CSS
/* $note */
@-moz-document url-prefix("about:"), url-prefix("chrome:") {
  :root {
$(firefox_tokens)
    --newtab-background-color: $base !important; --newtab-background-color-secondary: $selection !important;
    --newtab-text-primary-color: $ink !important; --newtab-primary-action-background: #$hex !important;
    font-family: "$font" !important;
  }
}
CSS
      fi
      # Without this Firefox ignores both files
      grep -qs legacyUserProfileCustomizations "$profile/user.js" ||
        printf '// %s\nuser_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);\n' "$note" >> "$profile/user.js"
    done
  done
}

btop() {
  local dir="$HOME/.config/btop" new=
  [ -e "$dir/themes/perigee.theme" ] || new=yes
  mkdir -p "$dir/themes"
  local low mid high; low=$(mix "$hex" 65) mid=$(mix "$hex" 85) high="#$hex"
  {
    printf '# %s\n' "$note"
    printf 'theme[%s]="%s"\n' main_bg "" main_fg "$ink" title "$ink" hi_fg "#$hex" selected_bg "$selection" selected_fg "$ink" \
      inactive_fg "$faint" graph_text "$muted" meter_bg "$line" proc_misc "#$hex" div_line "$line" \
      cpu_box "$line" mem_box "$line" net_box "$line" proc_box "$line"
    for graph in temp cpu free cached available used download upload process; do
      printf 'theme[%s_start]="%s"\ntheme[%s_mid]="%s"\ntheme[%s_end]="%s"\n' $graph "$low" $graph "$mid" $graph "$high"
    done
  } > "$dir/themes/perigee.theme"
  # Only chosen the first time
  if [ ! -s "$dir/btop.conf" ]; then
    printf 'color_theme = "perigee"\ntheme_background = false\nrounded_corners = false\n' > "$dir/btop.conf"
  elif [ -n "$new" ]; then
    sed -i -e 's/^color_theme = "Default"$/color_theme = "perigee"/' "$dir/btop.conf"
  fi
  pkill -USR2 -x btop || true # reloads it
}

mpv() {
  local file="$HOME/.config/mpv/mpv.conf"
  ours "$file" || return 0
  cat > "$file" <<CONF
# $note
background-color="$base"
osd-font="$font"
osd-font-size=26
osd-color="$ink"
osd-outline-color="$base"
osd-selected-color="#$hex"
script-opts-append="osc-background_color=$base"
script-opts-append="osc-title_color=$ink"
script-opts-append="osc-timecode_color=$ink"
script-opts-append="osc-buttons_color=$ink"
script-opts-append="osc-small_buttonsL_color=$muted"
script-opts-append="osc-small_buttonsR_color=$muted"
script-opts-append="osc-top_buttons_color=$ink"
script-opts-append="osc-time_pos_color=#$hex"
script-opts-append="osc-held_element_color=#$hex"
CONF
}

libadwaita
firefox
btop
mpv

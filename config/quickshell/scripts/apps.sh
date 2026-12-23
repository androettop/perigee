#!/usr/bin/env bash
# apps.sh <accent rrggbb> <rounding> <font> <points> <icon theme>: the look of the apps that have a style file of their own.
# They read it when they open. A file made by the user is never touched.
set -eu
hex=$1 radius=${2}px font=$3 points=$4 icons=$5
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
  local root ini profile points size name
  points=$(gsettings get org.gnome.desktop.interface font-name | sed -nE "s/^'(.* )?([0-9.]+)( @.*)?'$/\2/p")
  size=$(awk -v p="${points:-11}" 'BEGIN { printf "%.2fpx", p * 4 / 3 }')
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
    --toolbox-background-image: none !important;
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
/* The first tab is as far from the side as from the top, and the buttons below line up with it */
#tabbrowser-tabs[orient="horizontal"] { padding-inline-start: calc(var(--tab-margin-block) - var(--tab-margin-overflow-clip, 2px)) !important; }
* { font-family: "$font" !important; }
menupopup, panel, tooltip { font-size: $size !important; } /* user.js changes their font, and with it their size */
#nav-bar { --toolbar-edge-padding: var(--tab-margin-block) !important; }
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
  input, button, select, textarea { font-family: "$font" !important; }
}
CSS
      fi
      # Without this Firefox ignores both files
      grep -qs legacyUserProfileCustomizations "$profile/user.js" ||
        printf '// %s\nuser_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);\n' "$note" >> "$profile/user.js"
      # Web pages that ask for the system font, or for its buttons and fields, would get the one of our GTK theme
      if ! grep -qs 'ui\.font\.menu' "$profile/user.js"; then
        for name in menu -moz-button -moz-field -moz-list; do
          printf 'user_pref("ui.font.%s", "%s");\n' $name "$(fc-match -f '%{family[0]}' sans-serif)"
        done >> "$profile/user.js"
      fi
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

# Qt apps, through qt6ct. The style sheet draws what the palette cannot: lines and rounding.
qt() {
  local dir="$HOME/.config/qt6ct" on off dim
  ours "$dir/qt6ct.conf" || return 0
  # In the order of QPalette: text, button, light, midlight, dark, mid, text, bright text, button text, base, window,
  # shadow, highlight, its text, link, visited, alternate base, none, tooltip, its text, placeholder, accent
  dim=$faint
  on="$ink, $base, $line, $selection, $base, $line, $ink, $ink, $ink, $base, $base, $base, #$hex, $base, #$hex, #$hex, $base, $base, $base, $ink, $dim, #$hex"
  off="$dim, $base, $line, $selection, $base, $line, $dim, $dim, $dim, $base, $base, $base, $selection, $dim, $dim, $dim, $base, $base, $base, $dim, $dim, $line"
  printf '[ColorScheme]\nactive_colors=%s\ninactive_colors=%s\ndisabled_colors=%s\n' "$on" "$on" "$off" > "$dir/perigee-colors.conf"
  local arrow='<svg xmlns="http://www.w3.org/2000/svg" width="8" height="8"><path d="%s" fill="none" stroke="%s"/></svg>'
  printf "$arrow" "M1 2.5l3 3 3-3" "$muted" > "$dir/perigee-down.svg"
  printf "$arrow" "M1 5.500l3-3 3 3" "$muted" > "$dir/perigee-up.svg"
  cat > "$dir/perigee.qss" <<QSS
QPushButton, QToolButton, QComboBox, QLineEdit, QSpinBox, QDoubleSpinBox { background: $base; border: 1px solid $line; border-radius: $radius; padding: 4px 10px; color: $ink; }
QToolButton { border-color: transparent; padding: 4px; }
QPushButton:hover, QToolButton:hover, QComboBox:hover { background: $selection; }
QPushButton:default, QPushButton:checked, QToolButton:checked, QLineEdit:focus, QSpinBox:focus, QDoubleSpinBox:focus { border-color: #$hex; }
QPushButton:disabled, QToolButton:disabled, QComboBox:disabled, QLineEdit:disabled { color: $faint; }
QMenuBar, QToolBar, QStatusBar { background: $base; border: none; }
QMenuBar::item { padding: 4px 10px; background: transparent; }
QMenuBar::item:selected { background: $selection; }
QMenu { background: $base; border: 1px solid $line; border-radius: $radius; padding: 4px 0; }
QMenu::item { padding: 6px 24px; }
QMenu::item:selected { background: $selection; color: $ink; }
QMenu::item:disabled { color: $faint; }
QMenu::separator { height: 1px; background: $line; margin: 4px 0; }
QTabWidget::pane { border: none; }
QGroupBox { border: 1px solid $line; border-radius: $radius; }
QGroupBox { margin-top: 10px; padding-top: 8px; }
QGroupBox::title { subcontrol-origin: margin; left: 10px; padding: 0 4px; }
QTabBar::tab { background: $base; color: $muted; border: 1px solid transparent; border-radius: $radius; padding: 6px 12px; }
QTabBar::tab:hover { background: $selection; }
QTabBar::tab:selected { color: $ink; border-color: #$hex; }
QHeaderView::section { background: $base; color: $muted; border: none; border-bottom: 1px solid $line; padding: 4px 8px; }
QToolTip { background: $base; color: $ink; border: 1px solid $line; }
QCheckBox::indicator, QRadioButton::indicator, QGroupBox::indicator, QAbstractItemView::indicator { width: 12px; height: 12px; background: $base; border: 1px solid $faint; }
QRadioButton::indicator { border-radius: 7px; }
QCheckBox::indicator:checked, QRadioButton::indicator:checked, QGroupBox::indicator:checked, QAbstractItemView::indicator:checked { background: #$hex; border-color: #$hex; }
QCheckBox::indicator:disabled, QRadioButton::indicator:disabled { border-color: $line; }
QComboBox::drop-down { border: none; width: 20px; }
QSpinBox::up-button, QSpinBox::down-button, QDoubleSpinBox::up-button, QDoubleSpinBox::down-button { background: transparent; border: none; width: 16px; }
QComboBox::down-arrow, QSpinBox::down-arrow, QDoubleSpinBox::down-arrow { image: url($dir/perigee-down.svg); width: 8px; height: 8px; }
QSpinBox::up-arrow, QDoubleSpinBox::up-arrow { image: url($dir/perigee-up.svg); width: 8px; height: 8px; }
QSplitter::handle { background: $line; }
QScrollBar { background: $base; border: none; width: 10px; height: 10px; }
QScrollBar::handle { background: $line; border-radius: $radius; min-height: 30px; min-width: 30px; }
QScrollBar::handle:hover { background: $faint; }
QScrollBar::add-line, QScrollBar::sub-line { width: 0; height: 0; }
QScrollBar::add-page, QScrollBar::sub-page { background: none; }
QSS
  cat > "$dir/qt6ct.conf" <<CONF
# $note
[Appearance]
color_scheme_path=$dir/perigee-colors.conf
custom_palette=true
icon_theme=$icons
standard_dialogs=xdgdesktopportal
style=Fusion

[Fonts]
fixed="$font,$points,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
general="$font,$points,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"

[Interface]
stylesheets=$dir/perigee.qss
CONF
}

# KDE apps ignore the Qt palette and pick a light scheme by themselves, unless the settings they share name another.
# This copy of those settings is only read in our session (hypr/appearance.lua), and the user's own go first.
kde() {
  local dir="$HOME/.local/state/perigee/xdg" schemes="$HOME/.local/share/color-schemes" group back alternate text soft accent
  mkdir -p "$dir" "$schemes"
  {
    printf '[General]\nColorScheme=Perigee\nName=Perigee\n'
    for group in Button Complementary Header Tooltip View Window Selection; do
      back=$base alternate=$base text=$ink soft=$faint accent="#$hex"
      if [ $group = Selection ]; then back="#$hex" alternate="#$hex" text=$base soft=$base accent=$base; fi
      printf '\n[Colors:%s]\n' $group
      printf '%s=%s\n' BackgroundNormal "$back" BackgroundAlternate "$alternate" DecorationFocus "#$hex" DecorationHover "#$hex" \
        ForegroundNormal "$text" ForegroundInactive "$soft" ForegroundActive "$accent" ForegroundLink "$accent" ForegroundVisited "$accent" \
        ForegroundNegative '#ee3a1f' ForegroundNeutral '#f2b200' ForegroundPositive '#00bfa5'
    done
  } > "$schemes/Perigee.colors"
  { cat "$schemes/Perigee.colors"; printf '\n[UiSettings]\nColorScheme=Perigee\n'; } > "$dir/kdeglobals"
}

# Hyprland's own windows, such as the one to share the screen: hypr/hyprtoolkit.conf includes this
hyprtoolkit() {
  cat > "$HOME/.local/state/perigee/hyprtoolkit.conf" <<CONF
background = rgb(${base#?})
base = rgb(${base#?})
alternate_base = rgb(${selection#?})
text = rgb(${ink#?})
bright_text = rgb(${base#?})
accent = rgb($hex)
accent_secondary = rgb($hex)
font_family = $font
font_family_monospace = $font
rounding_large = ${radius%px}
rounding_small = ${radius%px}
icon_theme = $icons
CONF
}

libadwaita
firefox
qt
kde
hyprtoolkit
btop
mpv

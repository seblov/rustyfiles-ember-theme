#!/usr/bin/env bash
# RustyFiles Ember theme installer for Linux Mint Cinnamon
set -euo pipefail

PKG="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VERSION="$(cat "$PKG/VERSION" 2>/dev/null || echo "1.0.0")"
THEME_NAME="RustyFiles-Ember"
ICON_THEME="RustyFiles"
PANEL_HEIGHT="${PANEL_HEIGHT:-28}"

DO_PANEL=1
DO_TERMINAL=1
DO_T3=1
DO_BRAVE=1
DO_RESTART=1
DO_SYSTEM=0

usage() {
  cat <<'EOF'
RustyFiles Ember theme installer for Linux Mint Cinnamon

Usage: ./install.sh [options]

Options:
  --panel-height N   Bottom panel height in px (default: 28)
  --no-panel         Do not change panel layout, size or applet settings
  --no-terminal      Do not configure the GNOME Terminal profile
  --no-t3            Do not install the T3 Code theme
  --no-brave         Do not install the Brave theme files / New Tab preset
  --no-apps          Same as --no-terminal --no-t3 --no-brave
  --no-restart       Do not restart Cinnamon automatically
  --system           Also install system-wide copies and configure the LightDM
                     greeter (uses sudo)
  -h, --help         Show this help

Run this as your normal desktop user (not with sudo). The user-level install
does not need root privileges.
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --panel-height)
      [ "$#" -ge 2 ] || { echo "Missing value for --panel-height" >&2; exit 2; }
      PANEL_HEIGHT="$2"; shift 2 ;;
    --no-panel) DO_PANEL=0; shift ;;
    --no-terminal) DO_TERMINAL=0; shift ;;
    --no-t3) DO_T3=0; shift ;;
    --no-brave) DO_BRAVE=0; shift ;;
    --no-apps) DO_TERMINAL=0; DO_T3=0; DO_BRAVE=0; shift ;;
    --no-restart) DO_RESTART=0; shift ;;
    --system) DO_SYSTEM=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

case "$PANEL_HEIGHT" in
  ''|*[!0-9]*) echo "--panel-height must be a whole number (e.g. 28)" >&2; exit 2 ;;
esac
if [ "$PANEL_HEIGHT" -lt 20 ] || [ "$PANEL_HEIGHT" -gt 96 ]; then
  echo "--panel-height must be between 20 and 96" >&2; exit 2
fi

if [ "$(id -u)" -eq 0 ]; then
  echo "Please run install.sh as your normal desktop user, not root." >&2
  echo "(sudo is only used automatically when you pass --system.)" >&2
  exit 1
fi

for cmd in gsettings dconf python3; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Missing required command: $cmd" >&2
    exit 1
  fi
done
for path in "theme/$THEME_NAME" "icons/$ICON_THEME" "fonts" "wallpapers/rustyfiles-ember.png"; do
  if [ ! -e "$PKG/$path" ]; then
    echo "Package is incomplete: missing $path" >&2
    exit 1
  fi
done

echo "RustyFiles Ember theme installer v$VERSION"
echo "Package: $PKG"
echo

# ------------------------------------------------------------------ backups
BACKUP_ROOT="$HOME/.rustyfiles-theme-backup"
BACKUP="$BACKUP_ROOT/install-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP" "$BACKUP_ROOT"
ln -sfn "$BACKUP" "$BACKUP_ROOT/latest"
dconf dump / > "$BACKUP/dconf-before.ini" 2>/dev/null || true
gsettings list-recursively > "$BACKUP/gsettings-before.txt" 2>/dev/null || true

backup_path() {
  local p="$1"
  local rel="${p#"$HOME"/}"
  if [ -e "$p" ] || [ -L "$p" ]; then
    mkdir -p "$BACKUP/files/$(dirname "$rel")"
    cp -a "$p" "$BACKUP/files/$rel"
    printf '%s\n' "$rel" >> "$BACKUP/existed.txt"
  else
    printf '%s\n' "$rel" >> "$BACKUP/new-paths.txt"
  fi
}

echo "==> Backing up current settings to $BACKUP"
echo

# ------------------------------------------------------------- file installs
echo "==> Installing theme, icons, fonts, wallpapers and launchers..."

backup_path "$HOME/.themes/$THEME_NAME"
mkdir -p "$HOME/.themes"
rm -rf "$HOME/.themes/$THEME_NAME"
cp -a "$PKG/theme/$THEME_NAME" "$HOME/.themes/$THEME_NAME"

backup_path "$HOME/.icons/$ICON_THEME"
mkdir -p "$HOME/.icons"
rm -rf "$HOME/.icons/$ICON_THEME"
cp -a "$PKG/icons/$ICON_THEME" "$HOME/.icons/$ICON_THEME"
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t "$HOME/.icons/$ICON_THEME" >/dev/null 2>&1 || true
fi

backup_path "$HOME/.local/share/fonts/rustyfiles"
mkdir -p "$HOME/.local/share/fonts/rustyfiles"
cp -a "$PKG/fonts/." "$HOME/.local/share/fonts/rustyfiles/"
if command -v fc-cache >/dev/null 2>&1; then
  fc-cache -f "$HOME/.local/share/fonts/rustyfiles" >/dev/null 2>&1 || fc-cache -f >/dev/null 2>&1 || true
fi

backup_path "$HOME/.local/share/backgrounds/rustyfiles"
mkdir -p "$HOME/.local/share/backgrounds/rustyfiles/alternates"
cp -a "$PKG/wallpapers/." "$HOME/.local/share/backgrounds/rustyfiles/"

mkdir -p "$HOME/.local/share/applications"
for launcher in nemo.desktop brave-browser.desktop; do
  if [ -f "$PKG/apps/$launcher" ]; then
    backup_path "$HOME/.local/share/applications/$launcher"
    cp -f "$PKG/apps/$launcher" "$HOME/.local/share/applications/$launcher"
  fi
done
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true
fi
echo "  theme -> ~/.themes/$THEME_NAME"
echo "  icons -> ~/.icons/$ICON_THEME"
echo "  fonts -> ~/.local/share/fonts/rustyfiles"
echo "  wallpaper -> ~/.local/share/backgrounds/rustyfiles/rustyfiles-ember.png"
echo

# --------------------------------------------------------------- GTK settings
echo "==> Configuring GTK settings and applications..."
backup_path "$HOME/.config/gtk-3.0/settings.ini"
backup_path "$HOME/.config/gtk-4.0/settings.ini"
backup_path "$HOME/.gtkrc-2.0"
python3 "$PKG/lib/apply_config.py" gtk-settings "$HOME"
cat > "$HOME/.gtkrc-2.0" <<'EOF'
# RustyFiles Ember theme for GTK2 apps
gtk-theme-name = "RustyFiles-Ember"
gtk-icon-theme-name = "RustyFiles"
gtk-font-name = "Instrument Sans 10"
gtk-enable-animations = 0
gtk-menu-images = 1
gtk-button-images = 0
EOF

if [ "$DO_TERMINAL" -eq 1 ]; then
  if command -v dconf >/dev/null 2>&1; then
    python3 "$PKG/lib/apply_config.py" terminal || echo "  warning: could not configure GNOME Terminal automatically"
  fi
fi

if [ "$DO_T3" -eq 1 ]; then
  T3DIR="$HOME/.t3/userdata"
  backup_path "$T3DIR/themes/rustyfiles-ember.json"
  backup_path "$T3DIR/themes/rustyfiles-ember.png"
  backup_path "$T3DIR/settings.json"
  mkdir -p "$T3DIR/themes"
  cp -f "$PKG/t3code/rustyfiles-ember.json" "$T3DIR/themes/rustyfiles-ember.json"
  cp -f "$PKG/t3code/rustyfiles-ember.png" "$T3DIR/themes/rustyfiles-ember.png"
  T3CLI=""
  if command -v t3 >/dev/null 2>&1; then T3CLI="$(command -v t3)"
  elif [ -x "$HOME/.t3/bin/t3" ]; then T3CLI="$HOME/.t3/bin/t3"; fi
  if [ -n "$T3CLI" ]; then
    if timeout 15 "$T3CLI" theme set rustyfiles-ember >/dev/null 2>&1; then
      echo "  T3 Code theme applied (rustyfiles-ember)."
    else
      echo "  T3 Code theme files installed. Select 'RustyFiles Ember' in T3 Code -> Settings -> Appearance."
    fi
  else
    echo "  T3 Code theme files installed. Select 'RustyFiles Ember' in T3 Code -> Settings -> Appearance."
  fi
fi

if [ "$DO_BRAVE" -eq 1 ]; then
  EXT="$HOME/.local/share/rustyfiles/brave-ember-theme"
  backup_path "$EXT"
  mkdir -p "$(dirname "$EXT")"
  rm -rf "$EXT"
  cp -a "$PKG/brave/brave-ember-theme" "$EXT"
  BRAVE_PROFILE="$HOME/.config/BraveSoftware/Brave-Browser/Default"
  if [ -d "$BRAVE_PROFILE" ]; then
    if pgrep -x brave >/dev/null 2>&1 || pgrep -x brave-browser >/dev/null 2>&1; then
      echo "  Brave is running: New Tab preset was not modified."
      echo "  Close Brave and rerun install.sh, or set the New Tab background manually (see README)."
    else
      mkdir -p "$BRAVE_PROFILE/sanitized_background_images"
      backup_path "$BRAVE_PROFILE/Preferences"
      backup_path "$BRAVE_PROFILE/sanitized_background_images/ntp_background.png"
      cp -f "$PKG/wallpapers/rustyfiles-ember.png" "$BRAVE_PROFILE/sanitized_background_images/ntp_background.png"
      if [ -f "$BRAVE_PROFILE/Preferences" ]; then
        python3 "$PKG/lib/apply_config.py" brave-prefs "$BRAVE_PROFILE/Preferences" || true
      fi
      echo "  Brave New Tab preset applied."
    fi
  else
    echo "  Brave profile not found; theme files are in $EXT."
  fi
  echo "  Brave theme activation (one-time): open brave://extensions -> Developer mode ->"
  echo "  Load unpacked -> $EXT"
fi
echo

# ------------------------------------------------------------- gsettings apply
echo "==> Applying Cinnamon / GTK settings..."

gset() {
  local schema="$1" key="$2" value="$3"
  if ! gsettings list-keys "$schema" >/dev/null 2>&1; then
    echo "  warning: schema $schema not found, skipping $key"
    return 0
  fi
  if ! gsettings set "$schema" "$key" "$value" >/dev/null 2>&1; then
    echo "  warning: could not set $schema $key"
  fi
}

# Interface: theme, icons, fonts, dark mode
gset org.cinnamon.theme name "'RustyFiles-Ember'"
gset org.cinnamon.desktop.interface gtk-theme "'RustyFiles-Ember'"
gset org.cinnamon.desktop.interface icon-theme "'RustyFiles'"
gset org.cinnamon.desktop.interface font-name "'Instrument Sans 10'"
gset org.cinnamon.desktop.wm.preferences theme "'RustyFiles-Ember'"
gset org.cinnamon.desktop.wm.preferences titlebar-font "'Bricolage Grotesque 96pt SemiBold 10'"
gset org.cinnamon.desktop.wm.preferences titlebar-uses-system-font false
gset org.cinnamon app-menu-icon-name "'rustyfiles'"
gset org.gnome.desktop.interface gtk-theme "'RustyFiles-Ember'"
gset org.gnome.desktop.interface icon-theme "'RustyFiles'"
gset org.gnome.desktop.interface font-name "'Instrument Sans 10'"
gset org.gnome.desktop.interface document-font-name "'Instrument Sans 10'"
gset org.gnome.desktop.interface color-scheme "'prefer-dark'"
gset org.nemo.desktop font "'Instrument Sans 10'"
gset org.nemo.desktop background-fade false

# Wallpaper
WALL="file://$HOME/.local/share/backgrounds/rustyfiles/rustyfiles-ember.png"
gset org.cinnamon.desktop.background picture-uri "'$WALL'"
gset org.cinnamon.desktop.background picture-options "'zoom'"
gset org.cinnamon.desktop.background primary-color "'#0a0a0c'"
gset org.cinnamon.desktop.background secondary-color "'#0a0a0c'"
gset org.gnome.desktop.background picture-uri "'$WALL'"
gset org.gnome.desktop.background picture-uri-dark "'$WALL'"
gset org.gnome.desktop.background picture-options "'zoom'"
gset org.gnome.desktop.background primary-color "'#0a0a0c'"
gset org.gnome.desktop.background secondary-color "'#0a0a0c'"

# Disable animations
gset org.cinnamon.desktop.interface enable-animations false
gset org.gnome.desktop.interface enable-animations false
gset org.cinnamon desktop-effects false
gset org.cinnamon desktop-effects-change-size false
gset org.cinnamon desktop-effects-on-dialogs false
gset org.cinnamon desktop-effects-on-menus false
gset org.cinnamon desktop-effects-workspace false
gset org.cinnamon desktop-effects-map "'none'"
gset org.cinnamon desktop-effects-minimize "'none'"
gset org.cinnamon desktop-effects-close "'none'"
gset org.cinnamon enable-vfade false
gset org.cinnamon startup-animation false
gset org.cinnamon.muffin background-transition "'none'"

# Lock screen typography
gset org.cinnamon.desktop.screensaver font-time "'Doto Black 64'"
gset org.cinnamon.desktop.screensaver font-date "'Instrument Sans 18'"
gset org.cinnamon.desktop.screensaver font-message "'Instrument Sans 14'"
gset org.cinnamon.desktop.screensaver use-custom-format true
gset org.cinnamon.desktop.screensaver time-format "'%H:%M'"
gset org.cinnamon.desktop.screensaver date-format "'%A %-e %B'"

if [ "$DO_PANEL" -eq 1 ]; then
  backup_path "$HOME/.config/cinnamon/spices"
  python3 "$PKG/lib/apply_config.py" cinnamon-applets "$HOME/.config/cinnamon/spices" || true
  gset org.cinnamon panels-height "['1:${PANEL_HEIGHT}']"
  gset org.cinnamon panel-zone-icon-sizes '[{"panelId": 1, "left": 20, "center": 20, "right": 18}]'
  gset org.cinnamon panel-zone-symbolic-icon-sizes '[{"panelId": 1, "left": 16, "center": 20, "right": 16}]'
  APPLET_LAYOUT="$(python3 "$PKG/lib/apply_config.py" applets-layout 2>/dev/null || true)"
  if [ -n "$APPLET_LAYOUT" ]; then
    gset org.cinnamon enabled-applets "$APPLET_LAYOUT"
  fi
  echo "  panel configured (height ${PANEL_HEIGHT}px, icons 20px, centered Start button)."
fi
echo

# --------------------------------------------------------------- system files
if [ "$DO_SYSTEM" -eq 1 ]; then
  echo "==> Installing system-wide copies and LightDM greeter (sudo)..."
  sudo mkdir -p /usr/share/themes /usr/share/icons /usr/local/share/fonts /usr/share/backgrounds /etc/lightdm
  sudo rm -rf "/usr/share/themes/$THEME_NAME"
  sudo cp -a "$PKG/theme/$THEME_NAME" "/usr/share/themes/$THEME_NAME"
  sudo rm -rf "/usr/share/icons/$ICON_THEME"
  sudo cp -a "$PKG/icons/$ICON_THEME" "/usr/share/icons/$ICON_THEME"
  sudo rm -rf /usr/local/share/fonts/rustyfiles
  sudo mkdir -p /usr/local/share/fonts/rustyfiles
  sudo cp -a "$PKG/fonts/." /usr/local/share/fonts/rustyfiles/
  sudo rm -rf /usr/share/backgrounds/rustyfiles
  sudo mkdir -p /usr/share/backgrounds/rustyfiles
  sudo cp -a "$PKG/wallpapers/." /usr/share/backgrounds/rustyfiles/
  sudo fc-cache -f >/dev/null 2>&1 || true
  if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    sudo gtk-update-icon-cache -f -t "/usr/share/icons/$ICON_THEME" >/dev/null 2>&1 || true
  fi
  if [ -f /etc/lightdm/slick-greeter.conf ]; then
    sudo cp -a /etc/lightdm/slick-greeter.conf "/etc/lightdm/slick-greeter.conf.bak-rustyfiles-$(date +%Y%m%d-%H%M%S)"
  fi
  sudo tee /etc/lightdm/slick-greeter.conf >/dev/null <<EOF
[Greeter]
background=/usr/share/backgrounds/rustyfiles/rustyfiles-ember.png
theme-name=$THEME_NAME
icon-theme-name=$ICON_THEME
font-name=Instrument Sans 10
cursor-theme-name=Bibata-Modern-Classic
draw-user-backgrounds=false
clock-format=%a %d %b, %H:%M
EOF
  echo "  system-wide theme, icons, fonts, wallpaper and LightDM greeter installed."
  echo
fi

# ------------------------------------------------------------------- restart
echo "==> Finishing up..."
if [ "$DO_RESTART" -eq 1 ]; then
  if { [ "${XDG_CURRENT_DESKTOP:-}" = "X-Cinnamon" ] || pgrep -x cinnamon >/dev/null 2>&1; } && command -v gdbus >/dev/null 2>&1; then
    echo "  Restarting Cinnamon to apply theme/panel changes..."
    if timeout 8 gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.RestartCinnamon true >/dev/null 2>&1; then
      sleep 2
    else
      echo "  Could not restart Cinnamon automatically. Log out and back in if the panel/theme did not update."
    fi
  else
    echo "  Log out and back in to apply the Cinnamon theme and panel changes."
  fi
fi

cat <<EOF

RustyFiles Ember v$VERSION installed.

Included:
  - Theme: RustyFiles-Ember (Cinnamon, GTK 2/3/4, Muffin/Metacity)
  - Icons: RustyFiles (with circular ember-gradient Start icon)
  - Fonts: Instrument Sans, Bricolage Grotesque, Doto
  - Wallpaper: Ember Ribbon (plus alternates in ~/.local/share/backgrounds/rustyfiles/alternates)
  - Optional app extras: GNOME Terminal, T3 Code, Brave

Backup of your previous setup: $BACKUP
To undo this install:  cd "$PKG" && ./uninstall.sh
$( [ "$DO_SYSTEM" -eq 1 ] && printf 'For the system-wide files too:  cd "%s" && ./uninstall.sh --system\n' "$PKG" )

T3 Code: if it was not running when you installed, restart it or select
"RustyFiles Ember" under Settings -> Appearance.
Brave: load the unpacked theme once at brave://extensions (Developer mode ->
Load unpacked -> ~/.local/share/rustyfiles/brave-ember-theme), then restart
Brave if the New Tab still shows an old image.

Note: the Fn/left-Control hardware key swap is a MacBook-specific hid_apple
setting and is not part of this theme package.
EOF

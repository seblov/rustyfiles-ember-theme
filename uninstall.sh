#!/usr/bin/env bash
# Restore the setup backed up by install.sh
set -euo pipefail

DO_SYSTEM=0
BACKUP=""

usage() {
  cat <<'EOF'
RustyFiles Ember theme uninstaller

Usage: ./uninstall.sh [--system] [--backup DIR]

Restores your previous Cinnamon/GTK/panel/terminal settings and files from the
most recent install.sh backup, and removes files the installer added.

Options:
  --backup DIR   Use a specific backup directory instead of the latest one
                 (default: ~/.rustyfiles-theme-backup/latest)
  --system       Also remove system-wide copies and restore the LightDM greeter
                 backup made by install.sh --system (uses sudo)
  -h, --help     Show this help

Note: this restores the snapshot taken by install.sh. Changes you made after
installing (new files, panel edits, browser data) are not deleted except where
they were overwritten from the backup.
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --system) DO_SYSTEM=1; shift ;;
    --backup)
      [ "$#" -ge 2 ] || { echo "Missing value for --backup" >&2; exit 2; }
      BACKUP="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

if [ "$(id -u)" -eq 0 ]; then
  echo "Please run uninstall.sh as your normal desktop user, not root." >&2
  exit 1
fi
if [ -z "$BACKUP" ]; then
  BACKUP_ROOT="$HOME/.rustyfiles-theme-backup"
  if [ -L "$BACKUP_ROOT/latest" ] || [ -d "$BACKUP_ROOT/latest" ]; then
    BACKUP="$(readlink -f "$BACKUP_ROOT/latest")"
  elif [ -d "$BACKUP_ROOT" ]; then
    BACKUP="$(ls -dt "$BACKUP_ROOT"/install-* 2>/dev/null | head -1 || true)"
  fi
fi
if [ -z "$BACKUP" ] || [ ! -d "$BACKUP" ]; then
  echo "No install backup found. Pass --backup DIR or specify the backup directory manually." >&2
  exit 1
fi

echo "Restoring previous setup from: $BACKUP"

# 1. Restore dconf data (Cinnamon theme/panel layout, animations, GTK, terminal, wallpaper...)
if [ -f "$BACKUP/dconf-before.ini" ]; then
  if ! dconf load / < "$BACKUP/dconf-before.ini"; then
    echo "  warning: dconf restore reported an error; check your settings." >&2
  fi
fi

# 2. Restore files and directories that existed before install.sh ran
if [ -d "$BACKUP/files" ]; then
  (cd "$BACKUP/files" && cp -a . "$HOME/")
fi

# 3. Remove files/directories that install.sh created new
if [ -f "$BACKUP/new-paths.txt" ]; then
  sort -u "$BACKUP/new-paths.txt" | while IFS= read -r rel; do
    if [ -n "$rel" ]; then
      rm -rf "$HOME/$rel"
    fi
  done
fi

# 4. Refresh caches
if command -v fc-cache >/dev/null 2>&1; then
  fc-cache -f >/dev/null 2>&1 || true
fi
if [ -d "$HOME/.icons/RustyFiles" ] && command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t "$HOME/.icons/RustyFiles" >/dev/null 2>&1 || true
fi
if [ -d "$HOME/.local/share/applications" ] && command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true
fi

# 5. Remove system-wide copies if requested
if [ "$DO_SYSTEM" -eq 1 ]; then
  echo "Removing system-wide theme files (sudo)..."
  sudo rm -rf /usr/share/themes/RustyFiles-Ember \
              /usr/share/icons/RustyFiles \
              /usr/local/share/fonts/rustyfiles \
              /usr/share/backgrounds/rustyfiles
  LATEST_BAK="$(ls -t /etc/lightdm/slick-greeter.conf.bak-rustyfiles-* 2>/dev/null | head -1 || true)"
  if [ -n "$LATEST_BAK" ]; then
    sudo cp -a "$LATEST_BAK" /etc/lightdm/slick-greeter.conf
    echo "  restored LightDM greeter config from $LATEST_BAK"
  else
    echo "  note: no LightDM greeter backup found; leaving /etc/lightdm/slick-greeter.conf in place."
  fi
  if command -v fc-cache >/dev/null 2>&1; then
    sudo fc-cache -f >/dev/null 2>&1 || true
  fi
fi

# 6. Restart Cinnamon so the restored theme/panel take effect
if { [ "${XDG_CURRENT_DESKTOP:-}" = "X-Cinnamon" ] || pgrep -x cinnamon >/dev/null 2>&1; } && command -v gdbus >/dev/null 2>&1; then
  echo "Restarting Cinnamon..."
  if timeout 8 gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.RestartCinnamon true >/dev/null 2>&1; then
    sleep 2
  else
    echo "  Could not restart Cinnamon automatically; log out and back in."
  fi
fi

echo
echo "Previous user setup restored."
echo "If you activated the Brave theme, switch back to your old theme under"
echo "brave://settings/appearance or brave://extensions; Brave's own data is left in place."
echo "T3 Code's previous theme settings were restored from backup."

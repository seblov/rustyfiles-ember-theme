#!/usr/bin/env bash
# RustyFiles Ember theme — curl | bash installer
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/seblov/rustyfiles-ember-theme/main/remote-install.sh | bash
#
# Installer flags can be passed after `bash -s --`, e.g.:
#   curl -fsSL https://raw.githubusercontent.com/seblov/rustyfiles-ember-theme/main/remote-install.sh \
#     | bash -s -- --no-apps
#
# Environment overrides:
#   RUSTYFILES_THEME_REPO         GitHub repo slug, default: seblov/rustyfiles-ember-theme
#   RUSTYFILES_THEME_REF          Branch/tag to download, default: main
#   RUSTYFILES_THEME_TARBALL_URL  Full URL to a .tar.gz (skips GitHub codeload)
set -euo pipefail

REPO_SLUG="${RUSTYFILES_THEME_REPO:-seblov/rustyfiles-ember-theme}"
REF="${RUSTYFILES_THEME_REF:-main}"
ARCHIVE_URL="${RUSTYFILES_THEME_TARBALL_URL:-https://codeload.github.com/${REPO_SLUG}/tar.gz/${REF}}"

if [ "$(id -u)" -eq 0 ]; then
  echo "Please run this installer as your normal desktop user, not as root." >&2
  exit 1
fi

case "$REPO_SLUG" in
  OWNER/*)
    if [ -z "${RUSTYFILES_THEME_TARBALL_URL:-}" ]; then
      echo "Please set RUSTYFILES_THEME_REPO=<github-user>/rustyfiles-ember-theme (replace OWNER)." >&2
      exit 1
    fi
    ;;
esac

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/rustyfiles-ember-remote.XXXXXX")"
cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

ARCHIVE="$TMP_DIR/theme.tar.gz"
echo "==> Downloading RustyFiles Ember theme from ${ARCHIVE_URL}"

if command -v curl >/dev/null 2>&1; then
  curl -fsSL "$ARCHIVE_URL" -o "$ARCHIVE"
elif command -v wget >/dev/null 2>&1; then
  wget -qO "$ARCHIVE" "$ARCHIVE_URL"
else
  echo "Error: curl or wget is required." >&2
  exit 1
fi

mkdir -p "$TMP_DIR/src"
tar -xzf "$ARCHIVE" -C "$TMP_DIR/src" --strip-components=1

if [ ! -f "$TMP_DIR/src/install.sh" ]; then
  echo "Error: downloaded archive does not contain install.sh." >&2
  exit 1
fi

# When this script is piped into bash, stdin is the script pipe itself.
# Give the installer a real terminal for sudo prompts when one exists.
CHILD_STDIN="/dev/null"
if [ -t 0 ]; then
  CHILD_STDIN="/dev/stdin"
elif (exec < /dev/tty) 2>/dev/null; then
  CHILD_STDIN="/dev/tty"
fi

set +e
bash "$TMP_DIR/src/install.sh" "$@" < "$CHILD_STDIN"
STATUS=$?
set -e
exit "$STATUS"

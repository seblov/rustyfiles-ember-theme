#!/usr/bin/env bash
# Build release artifacts for RustyFiles Ember theme:
#   tar.gz, zip, self-extracting installer .sh, and .deb
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAME="rustyfiles-ember-theme"
VERSION="$(cat "$ROOT/VERSION" | tr -d '[:space:]')"
DIST="$ROOT/dist"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/rustyfiles-ember-build.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

for cmd in tar gzip zip base64 python3 dpkg-deb sha256sum; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "Missing build dependency: $cmd" >&2; exit 1; }
done

rm -rf "$DIST"
mkdir -p "$DIST"

echo "==> Staging $NAME-$VERSION"
STAGE="$WORK/$NAME-$VERSION"
mkdir -p "$STAGE"
# Copy package payload, excluding repo-only files.
cp -a "$ROOT"/. "$STAGE"/
rm -rf "$STAGE/.git" "$STAGE/dist" "$STAGE/packaging" "$STAGE/.github" "$STAGE/remote-install.sh" "$STAGE/.gitignore"
find "$STAGE" -name '__pycache__' -type d -prune -exec rm -rf {} + 2>/dev/null || true
find "$STAGE" -name '*.pyc' -type f -delete 2>/dev/null || true
# Normalize permissions regardless of the builder's umask.
find "$STAGE" -type d -exec chmod 755 {} +
find "$STAGE" -type f -exec chmod 644 {} +
chmod 755 "$STAGE/install.sh" "$STAGE/uninstall.sh" "$STAGE/lib/apply_config.py"

echo "==> Building tar.gz and zip"
tar -C "$WORK" -czf "$DIST/$NAME-$VERSION.tar.gz" "$NAME-$VERSION"
( cd "$WORK" && zip -qr "$DIST/$NAME-$VERSION.zip" "$NAME-$VERSION" )

echo "==> Building self-extracting installer"
INSTALLER="$DIST/rustyfiles-ember-installer-$VERSION.sh"
{
  cat <<HEAD
#!/usr/bin/env bash
# RustyFiles Ember theme — self-extracting installer for Linux Mint Cinnamon
# Run:  bash rustyfiles-ember-installer-$VERSION.sh
# Or right-click -> Run as Program / double-click and choose Run.
set -euo pipefail

if [ "\$(id -u)" -eq 0 ]; then
  echo "Please run this installer as your normal desktop user, not with sudo." >&2
  exit 1
fi

TMP_RUN="\$(mktemp -d "\${TMPDIR:-/tmp}/rustyfiles-ember-install.XXXXXX")"
cleanup() { rm -rf "\$TMP_RUN"; }
trap cleanup EXIT

awk 'found { print } /^__RUSTYFILES_PAYLOAD_BELOW__\$/ { found=1 }' "\$0" \\
  | base64 -d | tar -xz -C "\$TMP_RUN"

set +e
bash "\$TMP_RUN/$NAME-$VERSION/install.sh" "\$@"
STATUS=\$?
set -e
exit "\$STATUS"
__RUSTYFILES_PAYLOAD_BELOW__
HEAD
  base64 -w 76 "$DIST/$NAME-$VERSION.tar.gz"
} > "$INSTALLER"
chmod 755 "$INSTALLER"

echo "==> Building .deb"
DEB_ROOT="$WORK/${NAME}_${VERSION}_all"
mkdir -p \
  "$DEB_ROOT/DEBIAN" \
  "$DEB_ROOT/usr/share/$NAME" \
  "$DEB_ROOT/usr/share/themes" \
  "$DEB_ROOT/usr/share/icons" \
  "$DEB_ROOT/usr/share/fonts/truetype" \
  "$DEB_ROOT/usr/share/backgrounds" \
  "$DEB_ROOT/usr/bin" \
  "$DEB_ROOT/usr/share/applications" \
  "$DEB_ROOT/usr/share/doc/$NAME"

cp -a "$STAGE/." "$DEB_ROOT/usr/share/$NAME/"
cp -a "$STAGE/theme/RustyFiles-Ember" "$DEB_ROOT/usr/share/themes/RustyFiles-Ember"
cp -a "$STAGE/icons/RustyFiles" "$DEB_ROOT/usr/share/icons/RustyFiles"
mkdir -p "$DEB_ROOT/usr/share/fonts/truetype/rustyfiles"
cp -a "$STAGE/fonts/." "$DEB_ROOT/usr/share/fonts/truetype/rustyfiles/"
cp -a "$STAGE/wallpapers/." "$DEB_ROOT/usr/share/backgrounds/rustyfiles/"
cp "$ROOT/README.md" "$DEB_ROOT/usr/share/doc/$NAME/README.md"
cp -a "$STAGE/fonts/licenses" "$DEB_ROOT/usr/share/doc/$NAME/font-licenses"
cp "$ROOT/packaging/deb/copyright" "$DEB_ROOT/usr/share/doc/$NAME/copyright"

cat > "$DEB_ROOT/usr/bin/rustyfiles-ember-theme" <<'WRAPPER'
#!/bin/sh
# Re-apply the RustyFiles Ember theme for the current desktop user.
exec /usr/share/rustyfiles-ember-theme/install.sh "$@"
WRAPPER
chmod 755 "$DEB_ROOT/usr/bin/rustyfiles-ember-theme"

cat > "$DEB_ROOT/usr/share/applications/rustyfiles-ember-theme.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Apply RustyFiles Ember Theme
Comment=Apply or re-apply the RustyFiles Ember desktop theme for the current user
Exec=/usr/bin/rustyfiles-ember-theme
Icon=rustyfiles
Terminal=true
Categories=Settings;DesktopSettings;
Keywords=theme;rustyfiles;ember;appearance;
DESKTOP
chmod 644 "$DEB_ROOT/usr/share/applications/rustyfiles-ember-theme.desktop"

sed "s/@VERSION@/$VERSION/g" "$ROOT/packaging/deb/changelog.in" | gzip -9 -n > "$DEB_ROOT/usr/share/doc/$NAME/changelog.gz"
chmod 644 "$DEB_ROOT/usr/share/doc/$NAME/changelog.gz"

cp "$ROOT/packaging/deb/postinst" "$DEB_ROOT/DEBIAN/postinst"
cp "$ROOT/packaging/deb/postrm" "$DEB_ROOT/DEBIAN/postrm"
chmod 755 "$DEB_ROOT/DEBIAN/postinst" "$DEB_ROOT/DEBIAN/postrm"
INSTALLED_SIZE="$(du -sk "$DEB_ROOT/usr" | awk '{print $1}')"
sed -e "s/@VERSION@/$VERSION/g" -e "s/@INSTALLED_SIZE@/$INSTALLED_SIZE/g" \
  "$ROOT/packaging/deb/control.in" > "$DEB_ROOT/DEBIAN/control"
chmod 644 "$DEB_ROOT/DEBIAN/control"
find "$DEB_ROOT" -type d -exec chmod 755 {} +
find "$DEB_ROOT" -type f -exec chmod 644 {} +
chmod 755 \
  "$DEB_ROOT/DEBIAN/postinst" \
  "$DEB_ROOT/DEBIAN/postrm" \
  "$DEB_ROOT/usr/bin/rustyfiles-ember-theme" \
  "$DEB_ROOT/usr/share/$NAME/install.sh" \
  "$DEB_ROOT/usr/share/$NAME/uninstall.sh" \
  "$DEB_ROOT/usr/share/$NAME/lib/apply_config.py"
dpkg-deb --build --root-owner-group "$DEB_ROOT" "$DIST/${NAME}_${VERSION}_all.deb" >/dev/null

echo "==> Checksums"
( cd "$DIST" && sha256sum "$NAME-$VERSION.tar.gz" "$NAME-$VERSION.zip" "rustyfiles-ember-installer-$VERSION.sh" "${NAME}_${VERSION}_all.deb" > SHA256SUMS )
cat "$DIST/SHA256SUMS"
echo
echo "Artifacts in $DIST:"
ls -lh "$DIST"

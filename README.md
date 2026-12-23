# RustyFiles Ember theme for Linux Mint Cinnamon

A complete dark **RustyFiles Ember** desktop theme for Linux Mint Cinnamon: charcoal glass surfaces, ember-orange (`#FF6A1A`) accents, rounded Fluent-style controls, compact centered dock-like panel, custom circular orange→red glowing Start icon, matching icon theme, fonts, Ember Ribbon wallpapers, terminal palette, T3 Code theme and Brave extras.

![Desktop preview](previews/desktop.png)

## Install

Pick whichever method you prefer. All of them do the same thing; your current settings are backed up first.

### Option A — `.deb` package (double-click and install)

Download `rustyfiles-ember-theme_1.0.0_all.deb` from the Releases page, then either:

- double-click it in Nemo and install with the Software Manager / GDebi, **or**
- install from a terminal:

```bash
sudo apt install ./rustyfiles-ember-theme_1.0.0_all.deb
```

The package:

- installs the theme, icons, fonts and wallpapers system-wide and configures the LightDM greeter,
- automatically applies the theme for the active desktop user when installed from a desktop session,
- adds **Apply RustyFiles Ember Theme** to the applications menu (and the `rustyfiles-ember-theme` command) so you can re-apply it or apply it for another user at any time.

If you install it over SSH / without an active desktop session, log in and run **Apply RustyFiles Ember Theme** from the menu once.

To remove the system files:

```bash
sudo apt remove rustyfiles-ember-theme
```

Per-user theme files/settings stay in your home folder so nothing breaks; use your backup in `~/.rustyfiles-theme-backup/latest` if you want to revert them as well.

### Option B — Single-file click-to-run `.sh` installer

Download `rustyfiles-ember-installer-1.0.0.sh` from Releases, then either right-click → **Run as Program** (or double-click and choose **Run**), or:

```bash
chmod +x rustyfiles-ember-installer-1.0.0.sh
./rustyfiles-ember-installer-1.0.0.sh
```

It is self-extracting: it unpacks the theme to a temporary folder, runs the installer, and cleans up.

### Option C — One-line curl install from this repo

```bash
curl -fsSL https://raw.githubusercontent.com/seblov/rustyfiles-ember-theme/main/remote-install.sh | bash
```

Pass installer flags after `bash -s --`:

```bash
curl -fsSL https://raw.githubusercontent.com/seblov/rustyfiles-ember-theme/main/remote-install.sh \
  | bash -s -- --no-apps
```

To install a specific branch or tag instead of `main`, add `RUSTYFILES_THEME_REF=v1.0.0` before `bash`. To install from a fork, also set `RUSTYFILES_THEME_REPO=youruser/rustyfiles-ember-theme`.

Or clone and run locally:

```bash
git clone https://github.com/seblov/rustyfiles-ember-theme.git
cd rustyfiles-ember-theme
./install.sh
```

### Option D — Tarball or zip

```bash
tar -xzf rustyfiles-ember-theme-1.0.0.tar.gz
cd rustyfiles-ember-theme-1.0.0
chmod +x install.sh uninstall.sh
./install.sh
```

### Installer options

```text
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
```

Example — only theme + panel, no app-specific extras:

```bash
./install.sh --no-apps
```

The installer restarts Cinnamon so the new look appears immediately. If Cinnamon does not restart automatically, log out and back in once.

## Requirements

- Linux Mint with Cinnamon (built and tested on **Linux Mint 22.3 / Cinnamon 6.6**).
- `bash`, `python3`, `gsettings`, `dconf`.
- Optional app extras: GNOME Terminal, T3 Code, Brave (missing apps are skipped).
- No root privileges are needed for the user-level install (`.sh`, curl, tarball). `--system` and the `.deb` use `sudo`.

## What's included

| Part | Details |
|---|---|
| **Cinnamon / GTK theme** | `RustyFiles-Ember` for Cinnamon, GTK 2/3/4 and Muffin/Metacity. Styled panel, menus, dialogs, notifications, calendar, Nemo and switches. |
| **Icon theme** | `RustyFiles`, inheriting Linux Mint's orange folder set, with a RustyFiles file-manager mark and a custom dark glass circular Start icon whose lightning bolt fades from orange to red. |
| **Fonts** | Instrument Sans (UI), Bricolage Grotesque (titles), Doto Black (lock-screen clock / brand numerals). SIL Open Font License; licenses in `fonts/licenses/`. |
| **Wallpapers** | Ember Ribbon main wallpaper (`wallpapers/rustyfiles-ember.png`) plus alternates in `wallpapers/alternates/`. |
| **Panel setup** | 28px compact bottom panel by default, centered Start button beside the centered app icons, compact right-hand tray, vertically centered icons, animations disabled. |
| **Terminal** | GNOME Terminal "RustyFiles Ember" profile: charcoal background, warm ember cursor and matching 16-color palette. |
| **T3 Code** | `RustyFiles Ember` theme file + background image, applied automatically when the T3 CLI is available. |
| **Brave** | Ember browser theme (unpacked extension), reduced-motion launcher entry, and optional New Tab wallpaper preset. |

## After installing: app-specific notes

### T3 Code

Theme files are copied to `~/.t3/userdata/themes/rustyfiles-ember.json` and `rustyfiles-ember.png`. If the `t3` CLI (or `~/.t3/bin/t3`) is available, the installer runs `t3 theme set rustyfiles-ember` automatically. Otherwise select **RustyFiles Ember** under **Settings → Appearance** in T3 Code.

### Brave

Brave requires a one-time confirmation to load an unpacked theme:

1. Open `brave://extensions`.
2. Turn on **Developer mode**.
3. Click **Load unpacked** and select `~/.local/share/rustyfiles/brave-ember-theme`.
4. Restart Brave or open a fresh window.

The installer adds a Brave launcher override in `~/.local/share/applications/brave-browser.desktop` with `--force-prefers-reduced-motion`.

If Brave is **closed** during installation, the installer preconfigures the New Tab background and hides extra widgets. If Brave was running, close it and re-run the installer, or set it manually:

- New Tab → gear icon → **Background Image** → **Upload from device** → choose `~/.local/share/backgrounds/rustyfiles/rustyfiles-ember.png`.
- Turn off the search widget, Top Sites and Cards for a clean wallpaper New Tab.

### Wallpaper alternates

Available in `~/.local/share/backgrounds/rustyfiles/alternates/`:

- `ember-ribbon-1.png` — the default Ember Ribbon
- `ember-fold-4.png` — smooth fold with deep black negative space
- `ember-lines-3.png` — overlapping curves with thin ember edge lines
- `ember-dunes-2.png` — muted dark night dunes

## What the installer changes

- `~/.themes/RustyFiles-Ember`, `~/.icons/RustyFiles`, `~/.local/share/fonts/rustyfiles`, `~/.local/share/backgrounds/rustyfiles`
- `~/.local/share/applications/nemo.desktop` (uses the RustyFiles icon) and `brave-browser.desktop` (reduced-motion flag)
- `~/.config/gtk-3.0/settings.ini`, `~/.config/gtk-4.0/settings.ini`, `~/.gtkrc-2.0`
- Cinnamon theme, GTK theme, icons, fonts, titlebar font, wallpaper, lock-screen fonts, animation switches, panel height/icon sizes, Start button and applet settings
- Panel: keeps your existing right-side applets (removes the cornerbar), moves the Start/menu button to the center zone beside the app list, and sets the menu to the circular bolt icon with no label
- Current default GNOME Terminal profile's colors/font
- T3 Code theme files and (if Brave is closed) Brave New Tab preferences
- With `--system`: `/usr/share/themes/RustyFiles-Ember`, `/usr/share/icons/RustyFiles`, `/usr/local/share/fonts/rustyfiles`, `/usr/share/backgrounds/rustyfiles`, and `/etc/lightdm/slick-greeter.conf` (existing greeter config is backed up)

Everything overwritten is backed up to `~/.rustyfiles-theme-backup/install-<timestamp>/` (linked as `~/.rustyfiles-theme-backup/latest`).

## Uninstall

```bash
./uninstall.sh
```

Restores previous Cinnamon/GTK/panel/terminal settings and files from the latest backup, removes newly added theme files, and restarts Cinnamon.

If you installed with `--system`:

```bash
./uninstall.sh --system
```

Restore a specific backup:

```bash
./uninstall.sh --backup ~/.rustyfiles-theme-backup/install-YYYYMMDD-HHMMSS
```

Brave keeps the loaded unpacked theme in its own preferences: switch back to your old theme under `brave://settings/appearance` or remove it from `brave://extensions` if desired.

## Repo layout & building releases

```text
install.sh / uninstall.sh       user-level installer & rollback
remote-install.sh               curl | bash bootstrap (downloads this repo and runs install.sh)
lib/apply_config.py             settings helpers (INI, Cinnamon applets, Brave, Terminal)
theme/ icons/ fonts/ wallpapers/ t3code/ brave/ apps/ previews/
packaging/build-all.sh          builds tar.gz, zip, .deb and self-extracting installer into dist/
packaging/deb/                  .deb control/postinst/postrm templates
.github/workflows/release.yml   builds all artifacts and attaches them to GitHub Releases on v* tags
```

Build everything locally (requires `dpkg-deb`, `zip`, `python3`):

```bash
./packaging/build-all.sh
ls dist/
```

Publish a release:

```bash
git tag v1.0.0
git push origin main --tags
```

The GitHub Actions workflow builds the artifacts and creates a Release with the `.deb`, `.sh` installer, tarball, zip and checksums attached. Pushing the `v1.0.0` tag triggers it automatically; releases are published at <https://github.com/seblov/rustyfiles-ember-theme/releases>.

## Notes

- **Not included:** the Fn/left-Control key swap. That is a MacBook-specific `hid_apple` kernel setting (`swap_fn_leftctrl=1`) and does not apply to other machines.
- RustyFiles-derived brand artwork and fonts originate from the public [gelenmedya/rustyfiles](https://github.com/gelenmedya/rustyfiles) repo (MIT); bundled fonts are under the SIL Open Font License (see `fonts/licenses/`).
- Designed for Cinnamon on Linux Mint; other desktops (GNOME, XFCE, KDE) only pick up the GTK/font/icon parts.

## Preview

![Wallpaper](previews/wallpaper.png)

![Panel context menu](previews/panel-menu.png)

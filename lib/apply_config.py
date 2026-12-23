#!/usr/bin/env python3
"""Configuration helpers for the RustyFiles Ember theme installer."""
from __future__ import annotations

import ast
import glob
import json
import os
import re
import subprocess
import sys
import uuid


# --------------------------------------------------------------------------- INI

def update_ini(path: str, updates: dict[str, str], section: str = "Settings") -> None:
    lines: list[str] = []
    if os.path.exists(path):
        with open(path, "r", encoding="utf-8", errors="replace") as fh:
            lines = fh.read().splitlines()

    sec_start = None
    sec_end = len(lines)
    for i, line in enumerate(lines):
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            if sec_start is not None:
                sec_end = i
                break
            if stripped[1:-1].strip() == section:
                sec_start = i

    if sec_start is None:
        if lines and lines[-1].strip():
            lines.append("")
        lines.append(f"[{section}]")
        sec_start = len(lines) - 1
        sec_end = len(lines)

    remaining = dict(updates)
    out = lines[: sec_start + 1]
    for line in lines[sec_start + 1 : sec_end]:
        match = re.match(r"^\s*([^#;=\s][^=]*?)\s*=", line)
        if match and match.group(1).strip() in remaining:
            key = match.group(1).strip()
            out.append(f"{key}={remaining.pop(key)}")
        else:
            out.append(line)
    for key, value in remaining.items():
        out.append(f"{key}={value}")
    out.extend(lines[sec_end:])
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write("\n".join(out).rstrip("\n") + "\n")


def gtk_settings(base: str) -> None:
    common = {
        "gtk-application-prefer-dark-theme": "1",
        "gtk-enable-animations": "0",
        "gtk-enable-primary-paste": "true",
        "gtk-font-name": "Instrument Sans 10",
        "gtk-icon-theme-name": "RustyFiles",
        "gtk-theme-name": "RustyFiles-Ember",
        "gtk-cursor-theme-name": "Bibata-Modern-Classic",
        "gtk-cursor-theme-size": "24",
        "gtk-menu-images": "1",
        "gtk-button-images": "0",
    }
    for version in ("gtk-3.0", "gtk-4.0"):
        update_ini(os.path.join(base, ".config", version, "settings.ini"), common)
    print("  updated GTK 3/4 settings.ini")


# --------------------------------------------------------------------- Cinnamon

def update_cinnamon_applets(spices_dir: str) -> None:
    updates = {
        "menu@cinnamon.org": {
            "menu-custom": True,
            "menu-icon": "rustyfiles-bolt",
            "menu-icon-size": 20,
            "menu-label": "",
            "enable-animation": False,
            "activate-on-hover": False,
        },
        "grouped-window-list@cinnamon.org": {
            "title-display": 1,
            "launcher-animation-effect": 1,
            "animate-thumbnails": False,
            "enable-hover-peek": False,
            "enable-window-count-badges": False,
            "enable-notification-badges": False,
        },
        "calendar@cinnamon.org": {
            "use-custom-format": True,
            "custom-format": "%a %d %b  %H:%M",
        },
    }
    for applet_uuid, wanted in updates.items():
        files = sorted(glob.glob(os.path.join(spices_dir, applet_uuid, "*.json")))
        if not files:
            print(f"  note: no Cinnamon config yet for {applet_uuid}; log in once, then rerun installer if needed")
            continue
        for path in files:
            try:
                with open(path, "r", encoding="utf-8") as fh:
                    data = json.load(fh)
            except Exception as exc:
                print(f"  warning: could not read {path}: {exc}")
                continue
            changed = False
            for key, value in wanted.items():
                if isinstance(data.get(key), dict) and "value" in data[key]:
                    data[key]["value"] = value
                    changed = True
            if changed:
                with open(path, "w", encoding="utf-8") as fh:
                    json.dump(data, fh, indent=4)
        print(f"  configured {applet_uuid}")


def applets_layout() -> None:
    raw = subprocess.check_output(
        ["gsettings", "get", "org.cinnamon", "enabled-applets"], text=True
    ).strip()
    try:
        items = [str(x) for x in ast.literal_eval(raw)]
    except Exception:
        items = []

    items = [x for x in items if "cornerbar@cinnamon.org" not in x]

    def parts(entry: str) -> list[str]:
        p = entry.split(":")
        return p + [""] * (5 - len(p))

    menu = next((x for x in items if "menu@cinnamon.org" in x), None)
    grouped = next((x for x in items if "grouped-window-list@cinnamon.org" in x), None)
    sep = next((x for x in items if "separator@cinnamon.org" in x), None)

    panel = parts(menu)[0] if menu else "panel1"
    menu_id = (parts(menu)[4] if menu else "") or "0"
    group_id = (parts(grouped)[4] if grouped else "") or "2"

    rest = [x for x in items if x not in (menu, grouped, sep)]
    if sep:
        sp = parts(sep)
        zone = sp[1] if sp[1] in ("left", "right", "center") else "left"
        sep_entry = ":".join(
            [panel, zone, sp[2] or "1", sp[3] or "separator@cinnamon.org", sp[4] or "1"]
        )
    else:
        sep_entry = f"{panel}:left:1:separator@cinnamon.org:1"

    new_items = [
        f"{panel}:center:0:menu@cinnamon.org:{menu_id}",
        sep_entry,
        f"{panel}:center:1:grouped-window-list@cinnamon.org:{group_id}",
    ] + rest
    print(repr(new_items))


# ------------------------------------------------------------------------ Brave

def brave_prefs(path: str) -> None:
    with open(path, "r", encoding="utf-8") as fh:
        data = json.load(fh)
    brave = data.setdefault("brave", {})
    ntp = brave.setdefault("new_tab_page", {})
    ntp["background"] = {
        "random": False,
        "selected_value": "ntp_background.png",
        "type": "custom_image",
    }
    ntp["custom_background_image_list"] = ["ntp_background.png"]
    ntp["show_background_image"] = True
    for key in ("show_brave_news", "show_clock", "show_rewards", "show_stats", "show_together"):
        ntp[key] = False
    ntp["shows_options"] = True
    legacy = data.setdefault("ntp", {})
    legacy["shortcust_visible"] = False
    legacy["custom_background_inspiration"] = False
    search = brave.setdefault("brave_search", {})
    search["show-ntp-search"] = False
    brave.setdefault("today", {})["should_show_toolbar_button"] = False
    brave.setdefault("rewards", {})["show_brave_rewards_button_in_location_bar"] = False
    with open(path, "w", encoding="utf-8") as fh:
        json.dump(data, fh, separators=(",", ":"))
    print("  updated Brave New Tab preferences")


# --------------------------------------------------------------------- Terminal

def dconf_write(path: str, value: str) -> None:
    subprocess.run(["dconf", "write", path, value], check=True)


def dconf_read(path: str) -> str:
    proc = subprocess.run(["dconf", "read", path], capture_output=True, text=True)
    return proc.stdout.strip() if proc.returncode == 0 else ""


def gv_str(value: str) -> str:
    return "'" + value.replace("'", "\\'") + "'"


def gv_list(values: list[str]) -> str:
    return "[" + ", ".join(gv_str(v) for v in values) + "]"


def terminal_profile() -> None:
    base = "/org/gnome/terminal/legacy"
    current = dconf_read(f"{base}/profiles:/default").strip().strip("'")
    if not current:
        current = str(uuid.uuid4())
    profile = f"{base}/profiles:/:{current}/"

    dconf_write(f"{base}/theme-variant", gv_str("dark"))
    dconf_write(f"{base}/default-show-menubar", "false")
    dconf_write(f"{base}/headerbar", "true")

    values = {
        "visible-name": gv_str("RustyFiles Ember"),
        "use-theme-colors": "false",
        "background-color": gv_str("#0d0d10"),
        "foreground-color": gv_str("#f2f0ec"),
        "bold-color": gv_str("#ffffff"),
        "bold-color-same-as-fg": "false",
        "bold-is-bright": "true",
        "cursor-colors-set": "true",
        "cursor-background-color": gv_str("#ff6a1a"),
        "cursor-foreground-color": gv_str("#0d0d10"),
        "cursor-shape": gv_str("block"),
        "cursor-blink-mode": gv_str("off"),
        "text-blink-mode": gv_str("off"),
        "highlight-colors-set": "true",
        "highlight-background-color": gv_str("#ff6a1a"),
        "highlight-foreground-color": gv_str("#1a0d04"),
        "use-system-font": "false",
        "font": gv_str("DejaVu Sans Mono 11"),
        "default-size-columns": "100",
        "default-size-rows": "28",
        "scrollbar-policy": gv_str("automatic"),
        "palette": gv_list(
            [
                "#1b1b1f", "#ff5c5c", "#9fd356", "#f2b33d",
                "#6cb8f0", "#c792ea", "#3dd6c6", "#d9d6d1",
                "#6b6b72", "#ff7a7a", "#b4e58a", "#ffd08a",
                "#8fcbff", "#e0b0ff", "#7ee8dc", "#ffffff",
            ]
        ),
    }
    for key, value in values.items():
        dconf_write(profile + key, value)

    list_raw = dconf_read(f"{base}/profiles:/list")
    try:
        profile_list = [str(x) for x in ast.literal_eval(list_raw)] if list_raw else []
    except Exception:
        profile_list = []
    if current not in profile_list:
        profile_list.append(current)
    dconf_write(f"{base}/profiles:/list", gv_list(profile_list))
    dconf_write(f"{base}/profiles:/default", gv_str(current))
    print(f"  configured GNOME Terminal profile {current}")


# ------------------------------------------------------------------------ main

def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    cmd = sys.argv[1]
    if cmd == "gtk-settings":
        if len(sys.argv) < 3:
            return 2
        gtk_settings(sys.argv[2])
    elif cmd == "cinnamon-applets":
        if len(sys.argv) < 3:
            return 2
        update_cinnamon_applets(sys.argv[2])
    elif cmd == "applets-layout":
        applets_layout()
    elif cmd == "brave-prefs":
        if len(sys.argv) < 3:
            return 2
        brave_prefs(sys.argv[2])
    elif cmd == "terminal":
        terminal_profile()
    else:
        print(f"Unknown command: {cmd}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

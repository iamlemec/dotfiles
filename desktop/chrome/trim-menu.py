#!/usr/bin/env python3
"""Disable QR generation, Cast, page Lens and Translate in Google Chrome on Arch.

Quit Chrome, then run ./trim-menu.py as your normal user. Only the Translate
policy uses sudo. It affects all users and can make Chrome show a managed label.
"""

import argparse
import json
import os
from pathlib import Path
import re
import stat
import subprocess
import tempfile


CONFIG = Path(os.getenv("XDG_CONFIG_HOME") or Path.home() / ".config")
DATA = Path(os.getenv("XDG_DATA_HOME") or Path.home() / ".local/share")
STATE = CONFIG / "google-chrome/Local State"
FLAGS = CONFIG / "chrome-flags.conf"
DESKTOP = DATA / "applications/google-chrome.desktop"
SYSTEM_DESKTOP = Path("/usr/share/applications/google-chrome.desktop")
POLICY = Path("/etc/opt/chrome/policies/managed/trim-menu-translate.json")
DISABLE = ("MediaRouter", "LensOverlay", "LensStandalone")
SWITCH = re.compile(r'(?<!\S)"?--disable-features="?([^"\s]*)"?(?=\s|$)')
CHROME = re.compile(r"^Exec=(?:/\S*/)?google-chrome(?:-stable)?(?=\s|$)")


def merge_flags(text, required, *, desktop=False):
    """Merge all active lists, preserving other arguments, comments and %U."""
    lines = text.splitlines(keepends=True)
    names = []
    first = None
    for i, line in enumerate(lines):
        if line.lstrip().startswith("#"):
            continue
        for match in SWITCH.finditer(line):
            if first is None:
                first = i
            names.extend(match[1].split(","))
        if first is not None and i != first:
            lines[i] = SWITCH.sub("", line)

    names = list(dict.fromkeys(filter(None, [*names, *required])))
    option = "--disable-features=" + ",".join(names)
    if first is not None:
        replacements = iter([option])
        lines[first] = SWITCH.sub(lambda _: next(replacements, ""), lines[first])
        return "".join(lines), names
    if desktop:
        return CHROME.sub(lambda m: m[0] + " " + option, text), names
    if text and not text.endswith("\n"):
        text += "\n"
    return text + option + "\n", names


def launcher_files():
    # Arch's wrapper reads chrome-flags.conf for direct launches from Hyprland.
    # Include its list in desktop actions too in case the last switch wins.
    flags, shared = merge_flags(FLAGS.read_text() if FLAGS.exists() else "", DISABLE)
    source = DESKTOP if DESKTOP.exists() else SYSTEM_DESKTOP
    entries = source.read_text().splitlines(keepends=True)
    commands = [i for i, line in enumerate(entries) if line.startswith("Exec=")]
    if not commands:
        raise SystemExit(f"No Chrome command found in {source}")
    for i in commands:
        if not CHROME.match(entries[i]):
            raise SystemExit(f"Unexpected launcher command in {source}: {entries[i].strip()}")
        entries[i], _ = merge_flags(entries[i], shared, desktop=True)
    return flags, "".join(entries)


def needs_policy():
    installed = False
    for file in POLICY.parent.glob("*.json"):
        try:
            data = json.loads(file.read_bytes())
        except ValueError:
            data = None
        if not isinstance(data, dict) or "TranslateEnabled" not in data:
            if file == POLICY:
                raise SystemExit(f"Refusing to overwrite unrelated settings in {file}")
            continue
        if data["TranslateEnabled"] is not False:
            raise SystemExit(f"Conflicting TranslateEnabled setting in {file}")
        installed = True
    return not installed


def write_file(file, content, mode):
    file = file.resolve()
    file.parent.mkdir(parents=True, exist_ok=True)
    if file.exists():
        mode = stat.S_IMODE(file.stat().st_mode)
    with tempfile.NamedTemporaryFile(dir=file.parent, delete=False) as tmp:
        path = Path(tmp.name)
        try:
            tmp.write(content)
            tmp.flush()
            path.chmod(mode)
            os.replace(path, file)
        finally:
            path.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dry-run", action="store_true", help="Show changes without writing or using sudo.")
    args = parser.parse_args()
    if os.geteuid() == 0:
        raise SystemExit("Run as your normal user. The script calls sudo only for the policy.")

    flags, desktop = launcher_files()
    original = STATE.read_bytes() if STATE.exists() else None
    state = json.loads(original if original is not None else b"{}")
    if not isinstance(state, dict):
        raise SystemExit(f"Expected a JSON object in {STATE}")
    changes = {}
    if state.get("qr_code_generator_enabled") is not False:
        state["qr_code_generator_enabled"] = False
        changes[STATE] = json.dumps(state, ensure_ascii=False, allow_nan=False, separators=(",", ":")).encode()
    for file, text in ((FLAGS, flags), (DESKTOP, desktop)):
        if not file.exists() or file.read_bytes() != text.encode():
            changes[file] = text.encode()
    install_policy = needs_policy()
    if not changes and not install_policy:
        print("Chrome menu settings are already up to date.")
        return

    for file in changes:
        print(f"Update {file}")
        if file == STATE:
            print("  qr_code_generator_enabled = false")
        elif file == DESKTOP:
            for line in desktop.splitlines():
                if line.startswith("Exec="):
                    print(" ", line)
        else:
            print("  Disable", ", ".join(DISABLE))
    if install_policy:
        print(f"Install {POLICY} with sudo (TranslateEnabled = false for all users).")
    if args.dry_run:
        print("Dry run. No changes made.")
        return

    def check_chrome():
        if os.path.lexists(STATE.parent / "SingletonLock"):
            raise SystemExit("Quit Chrome completely, then rerun this script.")
        if STATE in changes and (STATE.read_bytes() if STATE.exists() else None) != original:
            raise SystemExit("Chrome settings changed. Rerun this script.")

    check_chrome()
    if install_policy:
        subprocess.run(["sudo", "/usr/bin/install", "-Dm644", "/dev/stdin", str(POLICY)],
                       input=b'{"TranslateEnabled":false}\n', check=True)
    check_chrome()
    for file, content in changes.items():
        write_file(file, content, 0o600 if file == STATE else 0o644)
    print("Done. Start Chrome normally. Check TranslateEnabled at chrome://policy.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        raise SystemExit(str(error))

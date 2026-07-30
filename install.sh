#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later

set -eu

project_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
bin_dir=${XDG_BIN_HOME:-"$HOME/.local/bin"}
rule_name=60-alienware-aw-elc.rules
rule_source="$project_dir/udev/$rule_name"
rule_target="/etc/udev/rules.d/$rule_name"
user_only=false

if [ "${1:-}" = "--user-only" ]; then
    user_only=true
elif [ "$#" -ne 0 ]; then
    echo "usage: ./install.sh [--user-only]" >&2
    exit 2
fi

command -v python3 >/dev/null 2>&1 || {
    echo "python3 is required" >&2
    exit 1
}

if [ "$user_only" = false ] && [ "$(id -u)" -ne 0 ] \
    && ! command -v sudo >/dev/null 2>&1; then
    echo "sudo is unavailable; rerun with --user-only" >&2
    exit 1
fi

shortcuts="lights-off lights-on lights-dim lights-status lights-color lights-effect lights-preset lights-presets lights-colors"
for shortcut in $shortcuts; do
    target="$bin_dir/$shortcut"
    if [ -e "$target" ] && [ ! -L "$target" ]; then
        echo "refusing to replace non-symlink: $target" >&2
        exit 1
    fi
done

mkdir -p "$bin_dir"
install -m 0755 "$project_dir/alien-lights" "$bin_dir/alien-lights"
for shortcut in $shortcuts; do
    ln -sfn alien-lights "$bin_dir/$shortcut"
done

if [ "$user_only" = false ]; then
    if [ "$(id -u)" -eq 0 ]; then
        install -m 0644 "$rule_source" "$rule_target"
        udevadm control --reload-rules
        udevadm trigger --action=change --subsystem-match=usb \
            --attr-match=idVendor=187c --attr-match=idProduct=0550
    elif command -v sudo >/dev/null 2>&1; then
        sudo install -m 0644 "$rule_source" "$rule_target"
        sudo udevadm control --reload-rules
        sudo udevadm trigger --action=change --subsystem-match=usb \
            --attr-match=idVendor=187c --attr-match=idProduct=0550
    fi
fi

case ":$PATH:" in
    *":$bin_dir:"*) ;;
    *) echo "Add $bin_dir to PATH before using the shortcut commands." ;;
esac

if command -v getent >/dev/null 2>&1 && getent group plugdev >/dev/null 2>&1; then
    if ! id -nG | tr ' ' '\n' | grep -qx plugdev; then
        echo "Note: add your user to plugdev or rely on desktop uaccess permissions."
    fi
fi

echo "Installed $($bin_dir/alien-lights --version) to $bin_dir."

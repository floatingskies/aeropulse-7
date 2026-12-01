#!/bin/bash

set -euox pipefail

# PS1 style boot screen, from https://github.com/MrE8065/PSLinux (GPL-3.0)
# Installed next to PlymouthVista, switch with `7just set-boot-screen ps1`

THEME_DIR="/usr/share/plymouth/themes/pslinux"

cd /tmp

git clone --depth 1 https://github.com/MrE8065/PSLinux.git PSLinux

mkdir -p "$THEME_DIR/frames"
install -m 0644 /tmp/PSLinux/pslinux/pslinux.plymouth "$THEME_DIR/pslinux.plymouth"
install -m 0644 /tmp/PSLinux/pslinux/pslinux.script "$THEME_DIR/pslinux.script"
install -m 0644 /tmp/PSLinux/pslinux/frames/*.png "$THEME_DIR/frames/"

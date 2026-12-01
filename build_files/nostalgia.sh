#!/bin/bash

set -euox pipefail

# 2009 - 2014 nostalgia pack. The games everybody had preinstalled on a
# Windows 7 machine, plus the two apps that still feel like that era.
dnf install -y \
    aisleriot \
    gnome-mines \
    gnome-chess \
    kpat \
    kmahjongg \
    audacious \
    audacious-plugins \
    pidgin

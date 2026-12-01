#!/bin/bash

set -euox pipefail

FEDORA_VERSION=$(rpm -E %fedora)

# MacBook Air (2012 - 2017) support on top of the Desktop image.
#
# Already in the kernel and working out of the box: applesmc (fans, keyboard
# backlight, sensors), bcm5974 (trackpad) and snd_hda_intel (speakers/headphone
# jack). What is missing is the Broadcom BCM4322/BCM4360 Wi-Fi card and the
# FaceTime HD camera, which only live in RPM Fusion.

# ublue images usually have RPM Fusion already, this only enables it if not
if ! dnf install -y akmod-wl; then
    dnf install -y \
        "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${FEDORA_VERSION}.noarch.rpm" \
        "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${FEDORA_VERSION}.noarch.rpm"
    dnf install -y akmod-wl
fi

# RPM Fusion does not ship the camera akmod for every release, and its firmware
# can't be shipped either way, so a missing akmod must not break the image
dnf install -y akmod-facetimehd || \
    echo "akmod-facetimehd is not available for Fedora ${FEDORA_VERSION}, skipping the camera driver"

# akmods builds the modules on first boot, which needs the kernel headers
dnf install -y akmods kmodtool kernel-devel-matched

cat >/etc/modules-load.d/kin7-macbook.conf <<EOF
applesmc
bcm5974
EOF

# the codec clicks/pops on these machines when it gets power saved
cat >/etc/modprobe.d/kin7-macbook.conf <<EOF
options snd_hda_intel power_save=0
EOF

# panel self refresh flickers on the Haswell/Broadwell panels, and suspend
# only works reliably in the deep sleep state
mkdir -p /usr/lib/bootc/kargs.d
cat >/usr/lib/bootc/kargs.d/70-macbook-air.toml <<EOF
kargs = ["i915.enable_psr=0", "mem_sleep_default=deep"]
EOF

#!/bin/bash

set -euox pipefail

FEDORA_VERSION=$(rpm -E %fedora)

# MacBook Air (2012 - 2017) support on top of the Desktop image.
#
# Already in the kernel and working out of the box: applesmc (fans, keyboard
# backlight, sensors), bcm5974 (trackpad) and snd_hda_intel (speakers/headphone
# jack). What is missing is the Broadcom BCM4322/BCM4360 Wi-Fi card and the
# FaceTime HD camera, which only live in RPM Fusion.

# the modules are compiled against the headers of the kernel that ships in the
# image, so the tooling has to be there before the akmods arrive
dnf install -y akmods kmodtool kernel-devel-matched

# bootc images carry OSTREE_VERSION in /etc/os-release, which makes the akmod
# %post build the module through akmodsbuild as root. akmodsbuild refuses to
# run as root and dnf5 treats the failed scriptlet as a failed transaction
# (RHBZ#2459819), so hide it for the install and put it back afterwards
OSTREE_VERSION_LINE="$(grep -m1 '^OSTREE_VERSION=' /etc/os-release || true)"
if [[ -n "${OSTREE_VERSION_LINE}" ]]; then
    sed -i '/^OSTREE_VERSION=/d' /etc/os-release
fi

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

if [[ -n "${OSTREE_VERSION_LINE}" ]]; then
    echo "${OSTREE_VERSION_LINE}" >> /etc/os-release
fi

# akmods cannot build at boot in an immutable image, so compile the modules for
# the shipped kernel now. akmods (unlike the %post scriptlet) drops to the
# akmods user for the compile and installs the resulting kmod rpm
mkdir -p /run/akmods /var/log/akmods
for KERNEL_VERSION in $(ls /usr/lib/modules); do
    akmods --force --kernels "${KERNEL_VERSION}" --kmod wl
    akmods --force --kernels "${KERNEL_VERSION}" --kmod facetimehd || \
        echo "could not build the FaceTime HD camera driver for ${KERNEL_VERSION}"
done
rm -rf /run/akmods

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

#!/bin/bash

# rip snailatte/sevulet, gone but not forgotten
set -euox pipefail

cd /tmp

clone --depth 1 https://gitgud.io/atmk/libaero-qt.git
cd libaero-qt
build-and-install
cd /tmp

clone --depth 1 https://gitgud.io/atmk/kitemviews.git
cd kitemviews
build-and-install
cd /tmp

clone --depth 1 https://gitgud.io/atmk/gwenview-aero.git
cd gwenview-aero
build-and-install
cd /tmp

clone --depth 1 https://gitgud.io/atmk/dolphin-aero.git
cd dolphin-aero
build-and-install
cd /tmp

clone --depth 1 https://gitgud.io/wackyideas/linver.git
mkdir -p linver/build
cd linver/build
qmake6 ../linver.pro
make
make install
cd /tmp

clone --depth 1 https://github.com/actuallyaridan/linux-taskmgr.git
cd linux-taskmgr
build-and-install
cd /tmp 

clone --depth 1 https://gitgud.io/aeroshell/aeroshell-gadgets.git
cd aeroshell-gadgets
build-and-install
cd /tmp

clone --depth 1 https://github.com/actuallyaridan/linux-explorer.git
cd linux-explorer
build-and-install
cd /tmp

clone --depth 1 https://gitgud.io/Gamer95875/Windows-7-Better.git
mv Windows-7-Better /usr/share/themes

# Control Panel: the Windows 7 Control Panel rebuilt in Qt6. It was written for
# Arch, so the patch points its package and firewall lookups at the image's
# kin7-pacman / kin7-firewall helpers (rpm, rpm-ostree and firewalld under the
# hood). Pinned to the commit the patch was made against.
clone https://github.com/actuallyaridan/linux-control.git
cd linux-control
git checkout 280a1bd
git apply /ctx/patches/linux-control-kin7.patch
build-and-install
cd /tmp

# Device Manager, so the Control Panel's System page hands off to a real app
clone --depth 1 https://github.com/actuallyaridan/linux-devmgmt.git devmgmt
cd devmgmt
build-and-install
cd /tmp

# App Store, on its flatpak branch: it drives libflatpak directly, so every
# package it installs is a flatpak. That is the model an immutable Fedora wants,
# and it replaces Discover as the only store on this image.
clone https://gitgud.io/atmk/app-store.git
cd app-store
git checkout flatpak
# cppgir's generated headers are looked up in /usr/include, which Qt's imported
# targets do not add on their own.
sed -i '/target_link_libraries(app-store/i target_include_directories(app-store PRIVATE "/usr/include")' CMakeLists.txt
# The branch includes its list view through a header upstream kitemviews has not
# shipped; the class itself is in extras/easyitemlistwidget.h, which the page
# includes right after, so the missing line just goes away.
sed -i '/kitemviews\/extras\/enhanceditemlistview.h/d' src/pages/installed.h
build-and-install
# The flatpak branch declares no install() rules, so its configure step installs
# nothing and the binary would be left behind with /tmp. The QML is compiled
# into the executable through the qrc target, so the binary is what the
# app-store.desktop entry needs on PATH.
install -Dm755 build/bin/app-store /usr/bin/app-store
cd /tmp

# Flathub is the store's only source, so ship the remote: the first launch has
# something to install from, and nobody has to run flatpak remote-add by hand.
install -d /etc/flatpak/remotes.d
curl -fsSL --retry 5 --retry-delay 5 --connect-timeout 30 \
    -o /etc/flatpak/remotes.d/flathub.flatpakrepo \
    https://dl.flathub.org/repo/flathub.flatpakrepo

# git clone https://github.com/ublue-os/yafti-gtk.git
# cd yafti-gtk
# git checkout f26443c8669edae05b35e20ad16fc74568637874
# git apply /ctx/patches/seven-portal-app.patch
# git apply /ctx/patches/seven-portal-desktop.patch
# cp io.github.ublue_os.yafti_gtk.desktop /usr/share/applications/seven-portal.desktop
# mkdir -p /usr/share/kin7
# cp yafti_gtk.py /usr/share/kin7
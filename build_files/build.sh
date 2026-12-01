#!/bin/bash

set -ouex pipefail

build-and-install() {
    cmake -G Ninja -DCMAKE_INSTALL_PREFIX=/usr $@ -B build .
    cmake --build build
    cmake --install build
}

export -f build-and-install

cd /ctx

./deps.sh
./fonts-wallpapers.sh
./atp.sh
./extras.sh
./plymouthvista.sh
./plymouth-ps1.sh
./nostalgia.sh

# MacBook Air (2012 - 2017) edition, see Containerfile.macbook
if [[ ${MACBOOK:-0} == "1" ]]; then
    ./macbook.sh
fi

./os-release.py
./finalize.sh


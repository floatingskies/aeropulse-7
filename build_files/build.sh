#!/bin/bash

set -ouex pipefail

build-and-install() {
    cmake -G Ninja -DCMAKE_INSTALL_PREFIX=/usr "$@" -B build .
    cmake --build build
    cmake --install build
}

clone() {
    # git clone with retries. gitgud.io drops HTTP/2 streams when it is busy,
    # so each attempt is pinned to HTTP/1.1 and a half written checkout is
    # thrown away before the next one. Takes the same arguments as git clone.
    local depth=() url dir attempt=1
    if [[ ${1:-} == --depth ]]; then
        depth=(--depth "$2")
        shift 2
    fi
    url=$1
    dir=${2:-$(basename "$url" .git)}
    until git -c http.version=HTTP/1.1 -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=60 \
        clone "${depth[@]}" "$url" "$dir"; do
        if (( attempt >= 5 )); then
            echo "failed after ${attempt} attempts: git clone $url" >&2
            return 1
        fi
        rm -rf "$dir"
        attempt=$((attempt + 1))
        sleep $((attempt * 5))
    done
}

export -f build-and-install
export -f clone

cd /ctx

./deps.sh
./fonts-wallpapers.sh
./atp.sh
./extras.sh
./plymouthvista.sh
./plymouth-ps1.sh
./nostalgia.sh
./firefox.sh
./debloat.sh
./tuning.sh

# MacBook Air (2012 - 2017) edition, see Containerfile.macbook
if [[ ${MACBOOK:-0} == "1" ]]; then
    ./macbook.sh
fi

./os-release.py
./finalize.sh


#!/bin/bash

set -euox pipefail

DEFAULT_WP="/usr/share/wallpapers/Win7 - #0/contents/images/1920x1200.jpg"

# Every size Plasma may ask for. The real picture is stored once and the rest
# are links, so new panel and display sizes never need the artwork rebuilt.
WALLPAPER_SIZES=(
    640x480 800x600 1024x768 1280x720 1280x800 1280x1024 1366x768 1440x900
    1600x900 1600x1200 1638x1024 1680x1050 1920x1080 1920x1200 2048x1152
    2256x1504 2560x1400 2560x1440 2560x1600 2880x1800 3024x1964 3440x1440
    3840x2160
)

fetch () {
    # $1 = destination, $2 = url. Retried, and an empty file counts as failure
    # so a broken mirror cannot silently ship a zero byte font.
    curl -fL --retry 3 --retry-delay 2 --retry-all-errors --connect-timeout 20 -o "$1" "$2"
    test -s "$1"
}

retry () {
    local attempt=1
    until "$@"; do
        if (( attempt >= 3 )); then
            echo "failed after ${attempt} attempts: $*" >&2
            return 1
        fi
        attempt=$((attempt + 1))
        sleep $((attempt * 2))
    done
}

make_wallpaper () {
    # $1 = Display name
    # $2 = Path to image
    # $3 = Default size of image
    # $4 = Author of wallpaper
    if [[ ! -s "$2" ]]; then
        echo "skipping wallpaper '$1': '$2' is missing" >&2
        return 0
    fi
    WP_PATH="/usr/share/wallpapers/$1/contents/images"
    IMG_SUFFIX=${2##*.}
    mkdir -p "$WP_PATH"
    cp "$2" "$WP_PATH/$3.$IMG_SUFFIX"
    for ii in "${WALLPAPER_SIZES[@]}"; do
        # the real image is already there, everything else is a link to it
        if [[ $ii != "$3" ]]; then
            ln -sf "$WP_PATH/$3.$IMG_SUFFIX" "$WP_PATH/$ii.$IMG_SUFFIX"
        fi
    done

    echo "{\"KPlugin\":{\"Name\":\"$1\",\"Authors\":[{\"Name\":\"$4\"}]}}" > "/usr/share/wallpapers/$1/metadata.json"
}

make_wallpaper_set () {
    # $1 = Directory of source images
    # $2 = Display name prefix
    # $3 = Author of the wallpapers
    [[ -d "$1" ]] || return 0
    for ii in "$1"/*; do
        # img12.jpg -> "WinXP - #12"
        IMG_NAME=$(basename "$ii")
        make_wallpaper "$2 - #${IMG_NAME//[^0-9]/}" "$ii" 1920x1200 "$3"
    done
}

cd /tmp

# fonts
retry git clone --depth 1 https://github.com/mrbvrz/segoe-ui-linux.git /tmp/segoe
# NOTE: raw.githubusercontent.com, the /blob/ pages serve HTML, not fonts
fetch /usr/share/fonts/lucon.ttf https://raw.githubusercontent.com/FSKiller/Microsoft-Fonts/main/lucon.ttf
fetch /usr/share/fonts/comic.ttf https://raw.githubusercontent.com/FSKiller/Microsoft-Fonts/main/comic.ttf
fetch /usr/share/fonts/comicbd.ttf https://raw.githubusercontent.com/FSKiller/Microsoft-Fonts/main/comicbd.ttf
fetch /usr/share/fonts/comici.ttf https://raw.githubusercontent.com/FSKiller/Microsoft-Fonts/main/comici.ttf
# free fonts that stand in for the ones Microsoft doesn't let us ship
fetch /usr/share/fonts/ComicRelief-Regular.ttf https://raw.githubusercontent.com/google/fonts/main/ofl/comicrelief/ComicRelief-Regular.ttf
fetch /usr/share/fonts/ComicRelief-Bold.ttf https://raw.githubusercontent.com/google/fonts/main/ofl/comicrelief/ComicRelief-Bold.ttf
fetch /usr/share/fonts/ComicMono.ttf https://raw.githubusercontent.com/dtinth/comic-mono-font/master/ComicMono.ttf
fetch /usr/share/fonts/ComicMono-Bold.ttf https://raw.githubusercontent.com/dtinth/comic-mono-font/master/ComicMono-Bold.ttf
# domain seemingly went down out of nowhere? now including font in system files
# curl -o /tmp/tv.zip https://www.yohng.com/files/TerminalVector.zip
fetch /tmp/hack.zip https://github.com/ryanoasis/nerd-fonts/releases/download/v3.3.0/Hack.zip
# unzip tv.zip
unzip -o hack.zip

cp HackNerdFont*.ttf /usr/share/fonts
# cp TerminalVector.ttf /usr/share/fonts
cp -r /tmp/segoe/font /usr/share/fonts

# called in finialize.sh now
# fc-cache -f -r -v

# wallpapers
# split in two because GitHub rejects files over 100MB
tar -xvf /ctx/wallpapers.tar.gz
tar -xvf /ctx/wallpapers-extra.tar.gz
ls /tmp

# The Fedora/KDE wallpaper packages stay installed (Plasma pulls them in), but
# their artwork would break the immersion, so the directory is emptied and every
# wallpaper in the image comes from this build
rm -rf /usr/share/wallpapers
mkdir -p /usr/share/wallpapers

make_wallpaper_set /tmp/wallpapers/win7 "Win7" "Microsoft"
make_wallpaper_set /tmp/wallpapers/xp "WinXP" "Microsoft"
make_wallpaper_set /tmp/wallpapers/vista "WinVista" "Microsoft"
make_wallpaper_set /tmp/wallpapers/longhorn "Longhorn" "Microsoft"
make_wallpaper_set /tmp/wallpapers/nostalgia "Nostalgia" "Microsoft"

# Regional packs: six wallpapers per country (biomes, landscapes, landmarks),
# all real photographs shot between 2005 and 2014 under a free licence. PACKS.tsv
# carries the label and attribution for each one, CREDITS.md ships in the image
# at /usr/share/kin7/wallpaper-credits.md.
NATIONS_DIR=/ctx/wallpapers-nations
if [[ -d "$NATIONS_DIR" ]]; then
    mkdir -p /usr/share/kin7
    cp "$NATIONS_DIR/CREDITS.md" /usr/share/kin7/wallpaper-credits.md
    while IFS=$'\t' read -r REL LABEL AUTHOR; do
        [[ -n "$REL" ]] || continue
        [[ "$REL" == \#* ]] && continue
        make_wallpaper "Win7 $LABEL" "$NATIONS_DIR/$REL.jpg" 1920x1200 "$AUTHOR"
    done < "$NATIONS_DIR/PACKS.tsv"
    make_wallpaper "WinVista - Aurora" "$NATIONS_DIR/aurora.jpg" 1920x1200 "Francisco Diez, CC BY 2.0"
fi

for i in /tmp/wallpapers/cachyos/*; do
    make_wallpaper "$(basename "$i")" "$i" 3840x2160 "CachyOS"
done

ln -s "/usr/share/wallpapers/Win7 - #0" /usr/share/wallpapers/Default

# same for the GNOME/Fedora backgrounds Plasma falls back to
rm -rf /usr/share/backgrounds
mkdir -p /usr/share/backgrounds

ln -sf "$DEFAULT_WP" /usr/share/backgrounds/default.jxl
ln -sf "$DEFAULT_WP" /usr/share/backgrounds/default-dark.jxl

FEDORA_BG_DIR="/usr/share/backgrounds/fedora-workstation"
mkdir -p $FEDORA_BG_DIR

ln -s "$DEFAULT_WP" $FEDORA_BG_DIR/default.jxl
ln -s "$DEFAULT_WP" $FEDORA_BG_DIR/default-dark.jxl

ln -s "$DEFAULT_WP" $FEDORA_BG_DIR/default.png
ln -s "$DEFAULT_WP" $FEDORA_BG_DIR/default-dark.png

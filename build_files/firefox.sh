#!/bin/bash

# Geckium and Betterfox, for every account on the image.
#
# Geckium is the 2008-2011 browser interface (Chrome/Firefox 3 era) built as a
# userChrome theme plus a userChromeJS layer; Betterfox is the tuned preference
# list that keeps Firefox fast and quiet on a desktop. Both are installed
# system-wide: Geckium as Firefox's own autoconfig plus its profile files, and
# Betterfox as installation defaults, so no account has to copy anything by
# hand. The wiki's /var/lib/extensions + systemd-sysext recipe exists for
# people overlaying a running immutable system; this image is built, so the
# files go straight into the Firefox directory.

set -oeux pipefail

FIREFOX_DIR=/usr/lib64/firefox
if [[ ! -d $FIREFOX_DIR ]]; then
    echo "firefox is not installed; skipping Geckium and Betterfox"
    exit 0
fi

GECKIUM_TAG=b0.20.21.2
GECKIUM_ZIP=Geckium_Public_Beta_1.19.7.zip
GECKIUM_SHA256=c0dae8145f0e35ec3cd2be043c3aa56dcf3e570b0745d5e33282f55e6b63a207

BETTERFOX_COMMIT=067172a4b0dc90e78e5b8b94d9abfe6430c6a7be

cd /tmp
rm -rf geckium geckium.zip

# Geckium is JavaScript with full browser privileges, so it is pinned to one
# release and checked: the bytes this image ships are the bytes that were
# reviewed, not whatever "latest" means on build day.
curl -fsSL --retry 5 --retry-delay 5 --connect-timeout 30 -o geckium.zip \
    "https://github.com/Neo-Kitchenfox/Geckium/releases/download/${GECKIUM_TAG}/${GECKIUM_ZIP}"
printf '%s  %s\n' "$GECKIUM_SHA256" geckium.zip | sha256sum -c -
unzip -q geckium.zip -d geckium

# Firefox-side half: defaults/pref/config-prefs.js switches the autoconfig on
# and config.js is the script it runs at every startup.
install -d "$FIREFOX_DIR/defaults/pref"
cp -a "geckium/Firefox Folder/." "$FIREFOX_DIR/"

# Profile-side half: the theme itself. It cannot go into a profile at build
# time because profiles do not exist yet, so it waits next to Firefox and the
# hook below copies it into each profile on first launch.
rm -rf "$FIREFOX_DIR/geckium-profile"
install -d "$FIREFOX_DIR/geckium-profile"
cp -a "geckium/Profile Folder/chrome" "geckium/Profile Folder/chrThemes" \
    "$FIREFOX_DIR/geckium-profile/"

# Insert the bootstrap right after the line autoconfig skips, so it runs before
# Geckium's own startup code looks for the chrome directory.
python3 - "$FIREFOX_DIR/config.js" /ctx/firefox-profile-hook.js <<'PY'
import pathlib, sys

config, hook = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
text = config.read_text()
if "Aeropulse 7: Geckium profile bootstrap" in text:
    sys.exit(0)
lines = text.splitlines(keepends=True)
config.write_text(
    lines[0] + hook.read_text().rstrip("\n") + "\n" + "".join(lines[1:])
)
PY

# Betterfox: installation defaults instead of one profile's user.js, so the
# same list applies to every account and can still be changed in about:config.
curl -fsSL --retry 5 --retry-delay 5 --connect-timeout 30 \
    -o "$FIREFOX_DIR/defaults/pref/50-betterfox.js" \
    "https://raw.githubusercontent.com/yokoffing/Betterfox/${BETTERFOX_COMMIT}/user.js"
sed -i -E 's/^user_pref\(/pref(/' "$FIREFOX_DIR/defaults/pref/50-betterfox.js"
sed -i "1i // Betterfox ${BETTERFOX_COMMIT} (user.js as installation defaults)\n// https://github.com/yokoffing/Betterfox\n" \
    "$FIREFOX_DIR/defaults/pref/50-betterfox.js"

# Geckium is a userChrome theme, so Firefox has to load profile chrome at all;
# this is the pref its first-run setup would otherwise have to ask for.
cat > "$FIREFOX_DIR/defaults/pref/50-aeropulse-browser.js" <<'EOF'
// Aeropulse 7 browser defaults.
pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
EOF

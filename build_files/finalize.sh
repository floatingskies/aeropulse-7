#!/bin/bash

rsync -rvK /ctx/sys/ /

# kdeglobals locks the global theme to the Aero look-and-feel. Upstream owns
# that plugin id, so point the lock at whatever was actually installed, and
# drop the lock rather than stranding everyone on Breeze if it disappears.
LNF_ROOT=/usr/share/plasma/look-and-feel
LNF_PACKAGE="authui7"
if [[ ! -d "$LNF_ROOT/$LNF_PACKAGE" ]]; then
    LNF_PACKAGE=""
    for ii in "$LNF_ROOT"/*; do
        [[ -d "$ii" ]] || continue
        CANDIDATE="$(basename "$ii")"
        case "$CANDIDATE" in
            org.kde.*) continue ;;
        esac
        LNF_PACKAGE="$CANDIDATE"
        break
    done
fi

if [[ -n "$LNF_PACKAGE" ]]; then
    sed -i "s|^LookAndFeelPackage\[\$i\]=.*|LookAndFeelPackage[\$i]=${LNF_PACKAGE}|" /etc/xdg/kdeglobals
    echo "Global theme locked to ${LNF_PACKAGE}"
else
    sed -i '/^LookAndFeelPackage\[\$i\]=/d' /etc/xdg/kdeglobals
    echo "warning: no Aero global theme found, leaving the global theme unlocked"
fi

# same idea for the other two locked themes: a lock pointing at a theme that
# no longer exists is worse than no lock at all, so only keep it if it resolves
if [[ ! -d "/usr/share/icons/Windows 7 Aero" ]]; then
    sed -i '/^Theme\[\$i\]=Windows 7 Aero$/d' /etc/xdg/kdeglobals
    echo "warning: 'Windows 7 Aero' icon theme not found, leaving icons unlocked"
fi

if [[ ! -d "/usr/share/sounds/Windows 7" ]]; then
    sed -i '/^Theme\[\$i\]=Windows 7$/d' /etc/xdg/kdeglobals
    echo "warning: 'Windows 7' sound theme not found, leaving sounds unlocked"
fi

# The 2009-2011 application icons (Firefox 3.5, Thunderbird's blue bird, the
# Winamp bolt, VLC's cone) ship in this image as extra files in the Aero icon
# theme. A theme only searches the directories its index lists, so add every
# app size directory that exists to Directories= (and give the new ones their
# section), otherwise the icons would sit there invisible.
python3 - <<'PY'
import pathlib, sys

theme = pathlib.Path("/usr/share/icons/Windows 7 Aero")
index, apps = theme / "index.theme", theme / "apps"
if not index.is_file() or not apps.is_dir():
    sys.exit(0)

lines = index.read_text().splitlines()
start = next((i for i, l in enumerate(lines) if l.strip().startswith("Directories=")), None)
if start is None:
    sys.exit(0)
end = start
while lines[end].rstrip().endswith(","):
    end += 1

listed = [d.strip() for d in "".join(
    l.strip() for l in lines[start:end + 1]).split("=", 1)[1].split(",") if d.strip()]
added = []
for size_dir in sorted(p.name for p in apps.iterdir() if p.is_dir()):
    entry = f"apps/{size_dir}"
    if entry not in listed:
        listed.append(entry)
        added.append(entry)
if not added:
    sys.exit(0)

lines[start:end + 1] = ["Directories=" + ",".join(listed)]
text = "\n".join(lines) + "\n"
for entry in added:
    if f"[{entry}]" not in text:
        text += (f"\n[{entry}]\nSize={entry.split('/')[1]}\n"
                 "Type=Fixed\nContext=Applications\n")
index.write_text(text)
print("icon theme now lists:", " ".join(added))
PY

gtk-update-icon-cache -f -t "/usr/share/icons/Windows 7 Aero" >/dev/null 2>&1 || true

# Plasma style and colour scheme are locked too: a global theme switch would
# have replaced both, and a KCM is not the only way to change them. ATP owns the
# names, so prefer whatever looks like the Aero theme and never lock a Breeze one.
pick_theme () {
    # $1 = directory, $2 = file suffix (empty for directories)
    local dir="$1" suffix="$2" fallback="" name ii
    for ii in "$dir"/*"$suffix"; do
        [[ -e "$ii" ]] || continue
        name="$(basename "$ii" "$suffix")"
        case "$name" in
            *[Bb]reeze*) continue ;;
        esac
        if [[ "$name" == *[Aa]ero* ]]; then
            echo "$name"
            return 0
        fi
        [[ -z "$fallback" ]] && fallback="$name"
    done
    [[ -n "$fallback" ]] && echo "$fallback"
}

PLASMA_STYLE="$(pick_theme /usr/share/plasma/desktoptheme '')"
COLOUR_SCHEME="$(pick_theme /usr/share/color-schemes '.colors')"

if [[ -n "$PLASMA_STYLE" ]]; then
    printf '[Theme]\nname[$i]=%s\n' "$PLASMA_STYLE" >> /etc/xdg/plasmarc
    echo "Plasma style locked to ${PLASMA_STYLE}"
else
    echo "warning: no Aero Plasma style found, leaving the Plasma style unlocked"
fi

if [[ -n "$COLOUR_SCHEME" ]]; then
    sed -i "0,/^\[General\]$/s//[General]\nColorScheme[\$i]=${COLOUR_SCHEME}/" /etc/xdg/kdeglobals
    echo "Colour scheme locked to ${COLOUR_SCHEME}"
else
    echo "warning: no Aero colour scheme found, leaving colours unlocked"
fi

fc-cache -f -r -v

if [[ $GAMER == "1" ]]; then
    /ctx/gamer.sh
else
    systemctl disable plasmalogin.service
    systemctl enable sddm.service
fi

rm /etc/profile.d/user-motd
rm /usr/libexec/ublue-motd

echo "aeropulse7" >> /etc/hostname

cat > /usr/share/kin7/image-info.json <<EOF
{
  "image-name": "aeropulse-7",
  "image-vendor": "floatingskies",
  "image-ref": "aeropulse-7",
  "image-tag": "dev",
  "image-branch": "dev",
  "base-image-name": "kinoite",
  "fedora-version": "$(rpm -E %fedora)",
  "version": "$(rpm -E %fedora)",
  "version-pretty": "$(rpm -E %fedora)"
}
EOF

# bazzite-deck will totally break with this changed
# if [[ $GAMER == "0" ]]; then
#    cp -f /usr/share/kin7/image-info.json /usr/share/ublue-os/image-info.json
# fi


mv /usr/bin/plasma-systemmonitor /usr/bin/plasma-systemmonitor.real
ln -s /usr/bin/plasma-systemmonitor-wrapper /usr/bin/plasma-systemmonitor
# The taskbar, start menu and logout dialog all run "kstart ksysguard" and
# kstart looks the name up on PATH, so without this the entry does nothing.
# "ksysgaurd" (upstream's spelling) never matches; this one routes the jump
# list through the wrapper, which honours the 7just task manager choice.
ln -s /usr/bin/plasma-systemmonitor-wrapper /usr/bin/ksysguard

sed -i "s/Exec=plasma-systemmonitor/Exec=plasma-systemmonitor.real/g" /usr/share/applications/org.kde.plasma-systemmonitor.desktop

# The image ships its own Control Panel, so KDE's System Settings is hidden from
# the menu and from search instead of offering the same settings twice. The
# individual modules stay reachable: the Control Panel opens the ones it does
# not cover itself with kcmshell6.
for entry in /usr/share/applications/kdesystemsettings.desktop \
             /usr/share/applications/systemsettings.desktop; do
    [[ -f $entry ]] || continue
    grep -qx 'NoDisplay=true' "$entry" && continue
    sed -i '/^\[Desktop Entry\]/a NoDisplay=true' "$entry"
done

# ...and the start menu's "Control Panel" tile opens the real Control Panel
# rather than the hidden KDE window.
SIDE_PANEL_MODELS=/usr/share/plasma/plasmoids/io.gitgud.wackyideas.SevenStart/contents/ui/SidePanelModels.qml
if [[ -f $SIDE_PANEL_MODELS ]]; then
    sed -i 's#executableString: "systemsettings",#executableString: "control",#' "$SIDE_PANEL_MODELS"
fi

mv /usr/bin/dolphin /usr/bin/dolphin.real
ln -s /usr/bin/dolphin-wrapper /usr/bin/dolphin
sed -i "s/Exec=dolphin/Exec=dolphin.real/g" /usr/share/applications/org.kde.dolphin.desktop

TAG="Desktop"
if [[ $GAMER == "1" ]]; then
    TAG="Gamer"
fi
sed -i "s/Variant=.*/Variant=${TAG} Edition/g" /etc/xdg/aerothemeplasma/kcm-about-distrorc


# install -d /usr/share/bash-completion/completions /usr/share/zsh/site-functions /usr/share/fish/vendor_completions.d/
# 7just --completions bash | sed -E 's/([\(_" ])just/\17just/g' > /usr/share/bash-completion/completions/7just
# 7just --completions zsh | sed -E 's/([\(_" ])just/\17just/g' > /usr/share/zsh/site-functions/_7just
# 7just --completions fish | sed -E 's/([\(_" ])just/\17just/g' > /usr/share/fish/vendor_completions.d/7just.fish

systemctl enable podman.socket
systemctl enable kin7-init.service
systemctl enable kin7-init-wrappers.service

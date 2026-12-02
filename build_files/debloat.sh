#!/bin/bash

# Removes the KDE applications that have no place on a Windows 7 desktop, and
# cleans the build up afterwards. Packages only: the KDE libraries and Plasma
# itself stay, because KWin, Plasma and the Aero theme all depend on them.
#
# Nothing here is allowed to break the build if the base image stops shipping a
# package: each pattern is resolved against the installed set first, and the
# resulting list is what gets removed.

set -ouex pipefail

BLOAT=(
    # Music player: Audacious is the Winamp of this desktop.
    'elisa*'
    # Discover drags in PackageKit and its own flatpak backends; the image ships
    # the App Store on libflatpak instead.
    'plasma-discover*'
    # KDE help center: Help and Support lives in the Control Panel.
    'khelpcenter'
    # Accessibility toys and single-purpose tools Windows never shipped.
    'kmag' 'kmousetool' 'kmouth' 'kcharselect' 'kcolorchooser' 'ktimer' 'kontrast'
    # Webcam, remote-desktop server, download manager, torrent client.
    'kamera' 'kamoso' 'krfb' 'kget' 'ktorrent' 'dragon*'
    # A second browser and a second mail/groupware suite: Firefox and Thunderbird
    # are the ones a 2009 desktop actually used.
    'falkon*' 'kmail*' 'kontact*' 'korganizer*' 'akregator*' 'kaddressbook*' 'kleopatra*'
    # Fedora's ISO writer is a live-media tool, not a desktop program.
    'mediawriter'
)

present=()
for pattern in "${BLOAT[@]}"; do
    while read -r pkg; do
        [[ -n $pkg ]] && present+=("$pkg")
    done < <(rpm -qa --qf '%{NAME}\n' "$pattern" 2>/dev/null)
done

if (( ${#present[@]} )); then
    mapfile -t present < <(printf '%s\n' "${present[@]}" | sort -u)
    printf 'removing: %s\n' "${present[*]}"
    dnf remove -y "${present[@]}"
else
    echo "nothing to remove"
fi

# --- base cleanup ------------------------------------------------------------
# Leftovers that only cost image size and cold-cache reads. Licences and man
# pages stay, as does the package database. (/var/cache is a build cache mount,
# so cleaning it would buy nothing and slow every later build down.)
rm -rf /var/lib/PackageKit /usr/share/gtk-doc
rm -rf /usr/share/doc/*/html
find /usr/share/doc -mindepth 1 -maxdepth 1 -type d -empty -delete 2>/dev/null || true

# No preinstalled flatpaks to keep in sync on first boot; the App Store installs
# what the user asks for.
rm -rf /var/lib/flatpak/app /var/lib/flatpak/runtime /var/lib/flatpak/exports

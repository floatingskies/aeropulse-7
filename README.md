> [!NOTE]  
> **This project is NOT affiliated with Microsoft or Windows; We do not claim ownership to any of the assets included.**
# 🪟🐧 Aeropulse 7

### An OCI image that layers [AeroThemePlasma](https://gitgud.io/aeroshell/atp/aerothemeplasma/) on top of Fedora Kinoite

Aeropulse 7 is this project's build of [Kinoite 7](https://github.com/skullbite/kinoite-7). The OS name, the About panel, the hostname (`aeropulse7`) and the boot screen say Aeropulse 7, the base is still Kinoite 7 on Fedora Kinoite.

![Aeropulse 7 Preview](https://github.com/skullbite/kinoite-7/blob/main/repo_files/Preview.png?raw=true)

## Features
- Desktop + Gamer editions! (See install)
- Wallpapers from Windows XP, Vista, Longhorn and 7, plus a 2009-2014 nostalgia pack
- Regional wallpaper packs for the USA, Brazil, Australia, Canada, Japan, Germany, the United Kingdom, France, India and China: six wallpapers per country covering its biomes, landscapes and landmarks (Amazônia, Lençóis Maranhenses, Costa Brasileira, the Pantanal and Iguaçu for Brazil alone), all real freely licensed photographs taken between 2005 and 2014, plus an aurora for Vista. Full attribution in `/usr/share/kin7/wallpaper-credits.md`
- The Aero theme is locked: the global theme, icons, sounds, colour scheme and Plasma style are immutable in system config and the theme pages are hidden, so nothing can switch the desktop back to Breeze (wallpapers, fonts and input settings stay yours)
- Fedora's and KDE's stock wallpapers are cleared out of the image — the packages stay installed so nothing breaks, but none of their artwork is offered
- Comic Sans MS as the default UI font, with Comic Relief and Comic Mono included (Comic Mono in the terminal)
- Windows 7 boot animation, or the [PSLinux](https://github.com/MrE8065/PSLinux) PS1 boot animation (`7just set-boot-screen`)
- A 2009-2014 nostalgia pack (Solitaire, Minesweeper, Mahjongg, Audacious, Pidgin...)
- MacBook Air (2012 - 2017) edition, with Wi-Fi/camera/suspend fixes (See install)
- KDE's System Settings is hidden from the menu and from search so the Control Panel is the one settings window; the individual modules stay available because the Control Panel hands off to them
- The Windows 7 Control Panel is included, with its Linux side wired to Fedora: Programs and Features lists real packages from `rpm`, update checks and uninstalls go through `rpm-ostree` (applied on reboot), Installed Updates reads the deployment history and the Firewall page reads `firewalld` — no pacman, yay or ufw anywhere
- Immersive recreations of Windows 7 apps (WIP)

## Install
> [!WARNING]
> It is not recommended to rebase from an OS that uses GNOME for the desktop (Fedora Silverblue, Bazzite-GNOME, Bluefin, etc), as it may break the KDE/ATP desktop on Kinoite 7.
>
> Please [reinstall](#neither-of-these) instead.

#### Coming from Fedora Kinoite or a derivative (Bazzite-KDE, Aurora, etc):

##### Desktop
```sh
rpm-ostree rebase ostree-image-signed:docker://ghcr.io/floatingskies/aeropulse-7:latest 
```

##### Desktop + NVIDIA drivers
```sh
rpm-ostree rebase ostree-image-signed:docker://ghcr.io/floatingskies/aeropulse-7-nvidia:latest 
```

##### Bazzite Deck + Kinoite 7
```sh
rpm-ostree rebase ostree-image-signed:docker://ghcr.io/floatingskies/aeropulse-7-gamer:latest 
```

##### Bazzite Deck + Kinoite 7 + NVIDIA drivers
```sh
rpm-ostree rebase ostree-image-signed:docker://ghcr.io/floatingskies/aeropulse-7-gamer-nvidia:latest 
```

##### MacBook Air (2012 - 2017)
```sh
rpm-ostree rebase ostree-image-signed:docker://ghcr.io/floatingskies/aeropulse-7-macbook:latest 
```

> [!NOTE]
> This edition adds the Broadcom Wi-Fi driver, the FaceTime HD camera driver (when RPM Fusion ships `akmod-facetimehd` for the release), and fixes for the flickering panel and suspend. The camera still needs its firmware, which has to be extracted from a macOS install (`akmod-facetimehd` only builds the driver, the firmware can't be shipped).
----
#### Coming from another bootc OS:
> [!NOTE]
> It is recommended to rebase to a signed image after this (shown above)

##### Desktop
```sh
sudo bootc switch ghcr.io/floatingskies/aeropulse-7:latest
```

##### Desktop + NVIDIA drivers
```sh
sudo bootc switch ghcr.io/floatingskies/aeropulse-7-nvidia:latest
```
##### Bazzite Deck + Kinoite 7
```sh
sudo bootc switch ghcr.io/floatingskies/aeropulse-7-gamer:latest 
```

##### Bazzite Deck + Kinoite 7 + NVIDIA drivers
```sh
sudo bootc switch ghcr.io/floatingskies/aeropulse-7-gamer-nvidia:latest
```

##### MacBook Air (2012 - 2017)
```sh
sudo bootc switch ghcr.io/floatingskies/aeropulse-7-macbook:latest
```
---

### Neither of these?
Currently there is no ISO to install Kinoite 7 with. Install [Fedora Kinoite](https://fedoraproject.org/atomic-desktops/kinoite/download/), and [rebase](#coming-from-fedora-kinoite-or-a-derivative-bazzite-kde-aurora-etc) to Kinoite 7 afterwards.

## Verify the image
Builds are signed with Aeropulse 7's own cosign key, generated without a passphrase and separate from the upstream Universal Blue / Kinoite 7 key. The public half is `cosign.pub` in this repo and ships in the image:

```sh
cosign verify --key https://raw.githubusercontent.com/arikcnovais/aeroium/main/cosign.pub \
  ghcr.io/floatingskies/aeropulse-7:latest
```

## Credits
- Universal Blue: [Bootc Image Template](https://github.com/ublue-os/image-template), [Bazzite-Deck](https://github.com/ublue-os/bazzite) image, and [Kinoite](https://github.com/ublue-os/main) image
- WackyIdeas + AeroShell Community: [AeroThemePlasma](https://gitgud.io/aeroshell/atp/aerothemeplasma)
- catpswin56: [AeroShell Gadgets](https://gitgud.io/aeroshell/aeroshell-gadgets), [Linver (About Windows Recreation)](https://gitgud.io/wackyideas/linver)
- furkrn: [PlymouthVista](https://github.com/furkrn/PlymouthVista)
- ActuallyAridan: [Task Manager Recreation](https://github.com/actuallyaridan/linux-taskmgr), [File Explorer Recreation](https://github.com/actuallyaridan/linux-explorer), [Control Panel Recreation](https://github.com/actuallyaridan/linux-control)
- Albert Tomanek: Aero [Dolphin](https://gitgud.io/atmk/dolphin-aero)/[GwenView](https://gitgud.io/atmk/dolphin-gwenview)
- Shiny Lisan: Assisted in setting a default wallpaper for the OS
- The photographers behind the regional wallpapers: Wolfgang Moroder, David Berkowitz, Weyf, Florian Fuchs, Midori, Ximonic (Simo Räsänen), Fuzzypiggy, Getfunky Paris, Yann, thierrytutin and Francisco Diez, via [Wikimedia Commons](https://commons.wikimedia.org) (CC BY, CC BY-SA and CC0; see `/usr/share/kin7/wallpaper-credits.md`)
- Frutiger Aero Archive: [W7](https://frutigeraeroarchive.org/wallpapers/windows_7), [XP](https://frutigeraeroarchive.org/wallpapers/windows_xp), [Vista](https://frutigeraeroarchive.org/wallpapers/windows_vista), [Longhorn](https://frutigeraeroarchive.org/wallpapers/windows_vista_beta) and [Microsoft](https://frutigeraeroarchive.org/wallpapers/microsoft) wallpapers
- MrE8065: [PSLinux (PS1 boot screen)](https://github.com/MrE8065/PSLinux)
- Jeff Davis / Loudifier: [Comic Relief](https://github.com/loudifier/Comic-Relief)
- dtinth: [Comic Mono](https://github.com/dtinth/comic-mono-font)
- CachyOS: Two extra [wallpapers](https://github.com/CachyOS/cachyos-wallpapers) (wave, wave2-dark)
- WinBlues 7: Doing this idea first
- Kinoite 7: Being the perfect base for this mod/fork

## "How is this different from WinBlues 7?"
[WinBlues 7](https://github.com/winblues/winblues7) is another image built by [ledif](https://github.com/ledif) that installs ATP for KDE.

- Kinoite 7 ships both a Desktop and Deck (Gamer) image, whereas WinBlues 7 only ships a Deck Release. 
- WinBlues 7 only ships ATP on top of Bazzite Deck, no additional software related to the ATP experience is included.

I heavily recommend checking out the [WinBlues](https://github.com/winblues) project for more bootc OSes meant to simulate older versions of windows for modern linux.

#!/bin/bash

# Host tuning for Aeropulse 7. Everything here is a file on disk (sysctl,
# systemd drop-ins, masked units) so it survives image updates, and none of it
# touches the Aero look: it is the layer that makes a 2009 desktop feel fast on
# 2020s hardware.

set -ouex pipefail

# --- kernel / network --------------------------------------------------------
# Small-file and desktop workloads: keep the page cache, write back in bigger
# bursts, and use BBR with fq so a slow upload no longer stalls the desktop.
install -d /etc/sysctl.d
cat > /etc/sysctl.d/90-aeropulse-desktop.conf <<'EOF'
# Memory: favour keeping the working set resident over swapping.
vm.swappiness = 10
vm.vfs_cache_pressure = 50
vm.dirty_ratio = 15
vm.dirty_background_ratio = 5
vm.max_map_count = 1048576
vm.overcommit_memory = 1
vm.panic_on_oom = 0

# File/event watches: KDE, IDEs and browsers all ask for far more than the
# stock limits, and every shortage ends in a stalled app.
fs.inotify.max_user_watches = 524288
fs.inotify.max_user_instances = 1024
fs.file-max = 2097152

# Network: BBR + fq is the single biggest win for browsing and game downloads.
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
net.ipv4.tcp_fastopen = 3
net.ipv4.tcp_mtu_probing = 1
net.core.somaxconn = 4096
net.ipv4.ip_local_port_range = 1024 65535

# Desktop: the NMI watchdog costs a timer tick per core and buys us nothing.
kernel.nmi_watchdog = 0
kernel.sched_autogroup_enabled = 1
EOF

# --- systemd -----------------------------------------------------------------
# The journal keeps the last few sessions' worth of logs and nothing more; it is
# the biggest source of surprise disk writes on an idle desktop.
install -d /etc/systemd/journald.conf.d
cat > /etc/systemd/journald.conf.d/90-aeropulse.conf <<'EOF'
[Journal]
SystemMaxUse=128M
RuntimeMaxUse=64M
SystemMaxFileSize=16M
ForwardToSyslog=no
ForwardToWall=no
EOF

# A shutdown that waits 90 seconds for a stuck unit is the difference between
# "Shut down" and "the machine is still on"; 10 seconds is plenty for a desktop.
install -d /etc/systemd/system.conf.d
cat > /etc/systemd/system.conf.d/90-aeropulse.conf <<'EOF'
[Manager]
DefaultTimeoutStopSec=10s
EOF

# --- daemons this desktop has no use for -------------------------------------
# Masked rather than disabled: a unit that a future package update pulls back in
# still cannot start. Everything listed is either crash reporting, package
# metadata polling, or hardware probing for equipment a Windows 7 machine never
# had. Printing, Bluetooth, sound, networking, time sync and updates stay on.
UNITS=(
    abrtd.service
    abrt-journal-core.service
    abrt-oops.service
    abrt-vmcore.service
    abrt-xorg.service
    cups-browsed.service
    kdump.service
    ModemManager.service
    NetworkManager-wait-online.service
    packagekit.service
    packagekit-offline-update.service
    dnf-makecache.timer
)
for unit in "${UNITS[@]}"; do
    systemctl mask "$unit" >/dev/null 2>&1 || true
    printf 'masked %s\n' "$unit"
done

# Trim the SSD once a week instead of waiting for it to slow down.
systemctl enable fstrim.timer >/dev/null 2>&1 || true

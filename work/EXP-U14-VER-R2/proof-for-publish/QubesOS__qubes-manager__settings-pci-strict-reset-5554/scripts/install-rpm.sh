#!/bin/bash
# install-rpm.sh <rpm...>: install test builds in this private lab's dom0 (lane EXP-U14-VER-R2)
set -u
D=/root/completion-20261212/EXP-U14-VER-R2; P=/usr/lib/python3.13/site-packages
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
for r in "$@"; do sha256sum "$r"; done
echo "\$ rpm -Uvh --oldpackage --replacepkgs $(for r in "$@"; do basename $r; done | tr '\n' ' ')"
rpm -Uvh --oldpackage --replacepkgs "$@" 2>&1 | grep -v "^$" | tail -6
rpm -q qubes-desktop-linux-manager qubes-manager
for r in "$@"; do n=$(rpm -qp --qf "%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}" "$r" 2>/dev/null); rpm -q "$n" >/dev/null 2>&1 || echo "INSTALL FAILED: $n is not installed"; done
for f in qubes_config/global_config/device_attachments.py qubes_config/global_config/device_widgets.py qui/devices/device_widget.py qui/tools/qubes_device_agent.py qubes_config/global_config/basics_handler.py qubes_config/global_config/updates_handler.py qubes_config/global_config/global_config.py qubesmanager/settings.py; do
  echo "$(sha256sum < $P/$f | cut -c1-16) $f"; done
echo "$(date -u +%FT%TZ) EXP-U14-VER-R2 installed: $(for r in "$@"; do basename $r; done | tr '\n' ' ')" >> $D/SWAP.log

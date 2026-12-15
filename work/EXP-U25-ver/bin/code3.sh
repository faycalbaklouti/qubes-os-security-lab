#!/bin/bash
W=/srv/qubes-lab/runs/EXP-U25-ver; cd $W/src || exit 1
echo "### core-admin-linux $(git -C qubes-core-admin-linux rev-parse HEAD)"
for f in 00-qubes-ignore-devices.rules 11-qubes-ignore-zvol-devices.rules 12-qubes-ignore-lvm-devices.rules 99z-qubes-mark-ready.rules; do echo "--- system-config/$f"; cat -n qubes-core-admin-linux/system-config/$f; done
echo "### diff v4.3.26..HEAD for the rules"; git -C qubes-core-admin-linux diff v4.3.26 HEAD --stat -- system-config/ | tail -5
echo "### git log 00-qubes-ignore-devices.rules"; git -C qubes-core-admin-linux log --format='%h %cI %an %s' -- system-config/00-qubes-ignore-devices.rules
echo "### linux-utils $(git -C qubes-linux-utils rev-parse HEAD): udev dir"; ls -la qubes-linux-utils/udev/
echo "--- udev-qubes-block.rules"; cat -n qubes-linux-utils/udev/udev-qubes-block.rules
echo "--- udev-block-add-change"; cat -n qubes-linux-utils/udev/udev-block-add-change
echo "--- udev-block-remove"; cat -n qubes-linux-utils/udev/udev-block-remove

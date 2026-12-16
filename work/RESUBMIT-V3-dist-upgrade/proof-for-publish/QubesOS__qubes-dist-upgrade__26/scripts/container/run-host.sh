#!/bin/bash
# Usage: bash run-host.sh on a host with sudo and podman; inner.sh runs in a Fedora 41 container that sees one loop partition only.
set -u
W=/srv/qubes-lab/runs/RESUBMIT-CODE-dist-upgrade/ctest
cd "$W" || exit 1
echo "## $(date -u +%Y-%m-%dT%H:%M:%SZ) host=container-host boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "## scripts: main $(cat main.rev), branch $(cat branch.rev)"
rm -f pv.img
truncate -s 64M pv.img
printf 'label: gpt\n,,L\n' | sfdisk -q pv.img > /dev/null || exit 1
LOOP=$(sudo losetup -P -f --show "$W/pv.img") || exit 1
sudo udevadm settle
PART=${LOOP}p1
if [ -b "$PART" ]; then
    echo "## the container sees one block device: $PART (partition 1 of a 64 MiB loop device)"
    sudo podman run --rm --pull=missing --security-opt unmask=/sys/dev/block --device "$PART" -e PART="$PART" -v "$W:/work" registry.fedoraproject.org/fedora:41 bash /work/inner.sh
    echo "## container exit status: $?"
else
    echo "## no partition node $PART"
fi
sudo losetup -d "$LOOP"
echo "## loop devices left on pv.img: $(sudo losetup -j "$W/pv.img" | wc -l)"
rm -f pv.img

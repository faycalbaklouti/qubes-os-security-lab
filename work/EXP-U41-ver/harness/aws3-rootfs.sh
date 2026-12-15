#!/bin/bash
# EXP-U41-ver: Debian trixie initramfs with iproute2, ethtool, python3 (aws3)
set -eu
R=/srv/qubes-lab/runs/EXP-U41-ver
mkdir -p $R/rootfs-build && cd $R/rootfs-build
podman rm -f u41ver-rootfs >/dev/null 2>&1 || true
podman run --name u41ver-rootfs docker.io/library/debian:trixie bash -c 'apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends iproute2 ethtool python3 kmod pciutils procps >/dev/null && apt-get clean && rm -rf /var/lib/apt/lists/* /usr/share/doc /usr/share/man /usr/share/locale /usr/share/info && dpkg-query -W iproute2 ethtool python3 | tr "\t" " "'
rm -rf root && mkdir root
podman export u41ver-rootfs | tar -x -C root
podman rm -f u41ver-rootfs >/dev/null
echo ROOTFS_DONE $(du -sh root | cut -f1)

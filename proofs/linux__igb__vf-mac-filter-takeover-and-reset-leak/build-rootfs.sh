#!/bin/bash
# sriov-verify: Debian trixie initramfs with iproute2, ethtool, python3 (build host)
set -eu
R=/srv/work/sriov-verify
mkdir -p $R/rootfs-build && cd $R/rootfs-build
podman rm -f sriov-verify-rootfs >/dev/null 2>&1 || true
podman run --name sriov-verify-rootfs docker.io/library/debian:trixie bash -c 'apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends iproute2 ethtool python3 kmod pciutils procps >/dev/null && apt-get clean && rm -rf /var/lib/apt/lists/* /usr/share/doc /usr/share/man /usr/share/locale /usr/share/info && dpkg-query -W iproute2 ethtool python3 | tr "\t" " "'
rm -rf root && mkdir root
podman export sriov-verify-rootfs | tar -x -C root
podman rm -f sriov-verify-rootfs >/dev/null
echo ROOTFS_DONE $(du -sh root | cut -f1)

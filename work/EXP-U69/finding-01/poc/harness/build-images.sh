#!/bin/bash
set -euo pipefail
cd /srv/e2e/EXP-U69/lab
cp /srv/qubes-lab/runs/completion-20261212/EXP-U70/vm/RPM-GPG-KEY-qubes-4.3-primary .
sha256sum RPM-GPG-KEY-qubes-4.3-primary /srv/qubes-lab/repos/qubes-builder-rpm/keys/RPM-GPG-KEY-qubes-4.3-primary
echo "images start $(date -u +%FT%TZ)"
sudo -n podman build -q -t localhost/exp-u69-kbuild -f Containerfile.kbuild .
sudo -n podman build -q -t localhost/exp-u69-rootfs -f Containerfile.rootfs .
sudo -n podman run --rm localhost/exp-u69-rootfs cat /etc/exp-u69-xen-version
echo "IMAGES_DONE $(date -u +%FT%TZ)"

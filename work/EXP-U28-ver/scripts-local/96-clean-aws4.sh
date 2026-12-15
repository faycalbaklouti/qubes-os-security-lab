#!/bin/bash
# remove this lane's work data from the host: ISO, GnuPG homes, backups and restored images, container image
set -u
W=/srv/qubes-lab/runs/EXP-U28-ver
echo "host=$(hostname) $(date -u +%FT%TZ)"; du -sh $W 2>/dev/null
for d in $W/sig/gnupg-*; do [ -d "$d" ] && gpgconf --homedir "$d" --kill all 2>/dev/null; done
podman rmi -f u28v-restore 2>&1 | tail -1
podman rmi docker.io/library/debian:13 2>&1 | tail -1
rm -rf $W
ls -d $W 2>&1 | tail -1; echo "images left: $(podman images | grep -c -E 'u28v-restore')"; ls /srv/e2e/ | tr '\n' ' '; echo; pgrep -af "qubes-u28v" | cut -c1-60; df -h /srv | tail -1

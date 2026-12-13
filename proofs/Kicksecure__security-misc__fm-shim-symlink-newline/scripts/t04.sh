#!/bin/bash
echo "vm=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) user=$(id -un) python=$(python3 -V 2>&1)"
dpkg-query -W -f='${Package} ${Version}\n' security-misc-shared
sha256sum /usr/lib/python3/dist-packages/fm_shim_frontend/fm_shim_frontend.py
python3 /run/u15/t04.py

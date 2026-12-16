#!/bin/bash
# Extract root.img from a template RPM and print its pacman keyring, one line
# per key: fingerprint, validity, expiry, capabilities (D = disabled), plus
# the owner trust list. Local master keys (pacman@localhost) are left out.
# Usage (inside the builder container, as root): keyring-dump.sh <rpm or root.img> <out>
set -eu
RPM="$1"
OUT="$2"
if [ "$(df -T /dev | tail -1 | cut -f 1 -d ' ')" = tmpfs ]; then
    mount -t devtmpfs none /dev
fi
W=$(mktemp -d /var/tmp/kd.XXXXXX)
cd "$W"
if [ "${RPM%.img}" != "$RPM" ]; then
    cp --sparse=always "$RPM" root.img
else
    rpm2cpio "$RPM" | cpio -idm --quiet './var/lib/qubes/vm-templates/*/root.img.part.*'
    cat ./var/lib/qubes/vm-templates/*/root.img.part.* | tar -xS -f -
    rm -rf ./var
fi
IMG=$(find . -name root.img -type f | head -1)
[ -n "$IMG" ] || { echo "no root.img in $RPM"; exit 1; }
LOOP=$(losetup -P -r -f --show "$IMG")
for i in $(seq 100); do [ -b "${LOOP}p3" ] && break; sleep 0.2; done
mkdir -p mnt
mount -o ro,noload "${LOOP}p3" mnt
cp -a mnt/etc/pacman.d/gnupg kr
chmod 700 kr
umount mnt
losetup -d "$LOOP"
rm -f "$IMG"
G=(gpg --homedir "$W/kr" --batch --no-permission-warning)
"${G[@]}" --check-trustdb >/dev/null 2>&1 || true
"${G[@]}" --list-keys --with-colons pacman@localhost 2>/dev/null | awk -F: '/^fpr/{print $10}' > masters
"${G[@]}" --list-keys --with-colons --fixed-list-mode 2>/dev/null |
    awk -F: '/^pub/{v=$2; e=$7; c=$12; getline; if ($1 == "fpr") print $10, v, (e == "" ? "-" : e), c}' |
    grep -v -F -f masters | sort > "$OUT.keys"
"${G[@]}" --export-ownertrust 2>/dev/null | grep -v '^#' | grep -v -F -f masters | sort > "$OUT.ownertrust"
echo "$(basename "$RPM"): $(wc -l < "$OUT.keys") keys, $(awk '$2 == "f"' "$OUT.keys" | wc -l) full validity, $(awk '$4 ~ /D/' "$OUT.keys" | wc -l) disabled, $(awk '$2 == "e"' "$OUT.keys" | wc -l) expired, $(wc -l < "$OUT.ownertrust") owner trust entries, $(wc -l < masters) local master keys"
rm -rf "$W"

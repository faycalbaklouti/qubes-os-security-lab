#!/bin/bash
set -eu
D=<lab-dir>/grsec
mkdir -p "$D"
cd "$D"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
curl -sS -m 120 -o Packages.gz https://apt.freedom.press/dists/trixie/main/binary-amd64/Packages.gz || curl -sS -m 120 -o Packages https://apt.freedom.press/dists/trixie/main/binary-amd64/Packages
[ -f Packages.gz ] && gunzip -f Packages.gz
python3 - <<'PY' > pkgs.txt
import re
blocks = open("Packages").read().split("\n\n")
for b in blocks:
    f = dict(re.findall(r"^([A-Za-z-]+): (.*)$", b, re.M))
    if f.get("Package", "").startswith(("securedrop-workstation-grsec", "linux-image-")) and "grsec" in b:
        print(f.get("Package"), f.get("Version"), f.get("Filename"), f.get("Depends", "")[:200])
PY
cat pkgs.txt
meta_dep=$(awk '$1=="securedrop-workstation-grsec"{print}' pkgs.txt | sort -V | tail -1)
echo "metapackage: $meta_dep"
img=$(awk '$1 ~ /^linux-image-.*grsec-workstation$/{print $1, $2, $3}' pkgs.txt | sort -k2 -V | tail -1)
echo "kernel package: $img"
fn=$(echo "$img" | awk '{print $3}')
[ -f "$(basename "$fn")" ] || curl -sS -m 1200 -O "https://apt.freedom.press/$fn"
sha256sum "$(basename "$fn")"
rm -rf x && mkdir x && dpkg-deb -x "$(basename "$fn")" x
echo "--- HID / input / VT relevant modules shipped"
find x -name '*.ko*' | grep -E '/(usbhid|hid-generic|hid|evdev|usbnet|cdc_ether|cdc_ncm|rndis_host|uvcvideo)\.ko' | sed 's#.*/##' | sort
echo "--- config"
cfg=$(find x/boot -name 'config-*' | head -1)
echo "$cfg"
grep -E '^(# )?CONFIG_(VT|VT_CONSOLE|INPUT_KEYBOARD|INPUT_EVDEV|USB_HID|HID_GENERIC|MAGIC_SYSRQ|MAGIC_SYSRQ_DEFAULT_ENABLE|GRKERNSEC|GRKERNSEC_DENYUSB|GRKERNSEC_DENYUSB_FORCE|GRKERNSEC_HARDEN_TTY|GRKERNSEC_SYSCTL|USB_AUTHORIZE|USB_DEFAULT_AUTHORIZATION_MODE)[ =]' "$cfg" || true
grep -c '^CONFIG_GRKERNSEC' "$cfg" || true

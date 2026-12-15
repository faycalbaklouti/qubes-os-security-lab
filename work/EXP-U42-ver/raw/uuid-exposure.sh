#!/bin/bash
# EXP-U42-ver: /boot UUID exposure check. The UUID is only matched in dom0; it is never sent to the qube.
set -u
VM=e2e-u42ver-uuid
LOOPF=/var/tmp/e2e-u42ver-blk.img
FAKE=0e0e0e0e-0000-4000-8000-000000000042
LOOPDEV=
echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
echo "packages: $(rpm -q qubes-core-dom0 qubes-core-dom0-linux xen-hypervisor qubes-core-qrexec-dom0 2>/dev/null | tr '\n' ' ')"
BU=$(blkid -s UUID -o value "$(findmnt -n -o SOURCE /boot)")
[ -n "$BU" ] || { echo "no /boot UUID"; exit 1; }
BN=$(echo "$BU" | tr -d -)
echo "/boot uuid length ${#BU} (value not printed)"
DVMT=$(qvm-prefs --get dom0 default_dispvm 2>/dev/null)
[ -n "$DVMT" ] || DVMT=$(qvm-ls --raw-data --fields NAME,TEMPLATE_FOR_DISPVMS | awk -F'|' '$2=="True"{print $1; exit}')
echo "dvm template: $DVMT"
cleanup() {
  [ -n "$LOOPDEV" ] && qvm-block detach "$VM" "dom0:${LOOPDEV##*/}" 2>/dev/null
  qvm-kill "$VM" >/dev/null 2>&1; qvm-remove -f "$VM" >/dev/null 2>&1
  [ -n "$LOOPDEV" ] && losetup -d "$LOOPDEV" 2>/dev/null
  rm -f "$LOOPF"
  echo "cleanup: qvm-check: $(qvm-check "$VM" 2>&1 | head -1); loops on file: $(losetup -j "$LOOPF" 2>/dev/null | wc -l)"
}
trap cleanup EXIT
qvm-create --class DispVM --template "$DVMT" --label red "$VM" || exit 1
qvm-start "$VM" || exit 1
check() {  # $1 label; stdin: text to search for the UUID in both forms
  local t; t=$(cat)
  printf '%-46s bytes=%-8s matches_dashed=%s matches_plain=%s\n' "$1" "${#t}" \
    "$(printf '%s' "$t" | grep -o -i -F -- "$BU" | wc -l)" "$(printf '%s' "$t" | grep -o -i -F -- "$BN" | wc -l)"
}
echo "--- what the qube can read (collected in the qube as root, matched in dom0)"
qvm-run -q -p -u root "$VM" 'qubesdb-multiread / 2>&1' | check "qube: qubesdb-multiread /"
qvm-run -q -p -u root "$VM" 'xenstore-ls -f 2>&1; for p in /local/domain/0 /vm /local/domain /libxl; do xenstore-ls -f $p 2>&1; done' | check "qube: xenstore (all readable trees)"
qvm-run -q -p -u root "$VM" 'cat /proc/cmdline; dmesg 2>&1; journalctl -b --no-pager 2>&1' | check "qube: cmdline, dmesg, journal"
qvm-run -q -p -u root "$VM" 'grep -r . /sys/hypervisor 2>/dev/null; cat /sys/class/dmi/id/* 2>/dev/null; ls -l /dev/disk/by-uuid/ 2>&1; blkid 2>&1' | check "qube: /sys/hypervisor, dmi, its own disks"
qvm-run -q -p -u root "$VM" 'qrexec-client-vm dom0 qubes.GetDate </dev/null 2>&1' | check "qube: qubes.GetDate reply"
echo "--- what dom0 publishes for the qube (dom0 side, full trees)"
qubesdb-multiread -d "$VM" / 2>&1 | check "dom0: QubesDB of the qube"
DID=$(xl domid "$VM"); VMU=$(xenstore-read /local/domain/$DID/vm 2>/dev/null)
xenstore-ls -f /local/domain/$DID 2>&1 | check "dom0: xenstore /local/domain/<id>"
[ -n "$VMU" ] && xenstore-ls -f "$VMU" 2>&1 | check "dom0: xenstore <vm path>"
xl list -l "$VM" 2>&1 | check "dom0: xl list -l (domain config)"
qvm-prefs "$VM" 2>&1 | check "dom0: qvm-prefs"
qvm-features "$VM" 2>&1 | check "dom0: qvm-features"
echo "--- control: the UUID is in dom0's own files (the matcher works)"
cat /boot/grub2/grub.cfg /etc/fstab 2>/dev/null | check "dom0: grub.cfg + fstab (control)"
echo "--- a qube sets any filesystem UUID on a disk given with qvm-block (fake UUID, not the /boot one)"
truncate -s 64M "$LOOPF"; LOOPDEV=$(losetup -f --show "$LOOPF"); echo "loop ${LOOPDEV##*/} attached as dom0:${LOOPDEV##*/}"
qvm-block attach "$VM" "dom0:${LOOPDEV##*/}" && sleep 3
qvm-run -q -p -u root "$VM" 'dev=$(lsblk -dn -b -o NAME,SIZE | awk "\$2==67108864{print \$1}" | tail -1); echo "qube sees /dev/$dev"; mkfs.ext4 -q -F -U '"$FAKE"' /dev/$dev && sync && echo "mkfs rc 0"'
qvm-block detach "$VM" "dom0:${LOOPDEV##*/}"; sleep 2
echo "dom0 blkid after detach: $(blkid -p -s UUID -o value "$LOOPDEV")   expected $FAKE"

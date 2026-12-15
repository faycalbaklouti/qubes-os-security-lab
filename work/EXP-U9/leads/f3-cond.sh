#!/bin/bash
# Finding 03 (read-only): evaluate the conditions of the shipped usbguard drop-in for several
# dom0 kernel command lines with systemd's own evaluator.  What qubes-pciback.sh does for the
# same command lines is read from its source (the lines are printed); the script is not run.
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
rpm -q qubes-core-dom0-linux usbguard systemd
D=/usr/lib/systemd/system/usbguard.service.d/30_qubes.conf
echo "### $D"; grep "^Condition" "$D"
echo "### qubes-pciback.sh lines that decide"; sed -n "66,73p;107,111p" /usr/lib/dracut/modules.d/90qubes-pciback/qubes-pciback.sh | sed "s/^/    /"; true || grep -n "getargbool\|usb_in_dom0=\|dom0_usb=\$(getarg\|Restricting USB\|not restricted" /usr/lib/dracut/modules.d/90qubes-pciback/qubes-pciback.sh
mapfile -t CONDS < <(grep "^Condition" "$D")
for c in \
  "ro rd.qubes.hide_all_usb" \
  "ro usbcore.authorized_default=0" \
  "ro rd.qubes.hide_all_usb rd.qubes.dom0_usb=00:14.0 usbcore.authorized_default=0" \
  "ro rd.qubes.hide_all_usb rd.qubes.dom0_usb=00:14.0" \
  "ro rd.qubes.dom0_usb=00:14.0" ; do
  echo
  echo "cmdline: $c"
  SYSTEMD_PROC_CMDLINE="$c" systemd-analyze condition "${CONDS[@]}" 2>&1 | grep -v "^test.service: " | tail -1 | sed 's/^/  usbguard.service: /'
done

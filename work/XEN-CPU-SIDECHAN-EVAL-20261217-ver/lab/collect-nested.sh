#!/bin/bash
set -euo pipefail
B=/srv/e2e/xcsver
V=/srv/qubes-lab/runs/completion-20261212/XEN-CPU-SIDECHAN-EVAL-20261217-ver
mkdir -p "$V/raw/nested" "$V/lab"
"$B/d0.py" run "tar czf - -C /root/xcs out xcs-test.sh; " > "$V/raw/nested/dom0-xcs-out.tgz"
tar xzf "$V/raw/nested/dom0-xcs-out.tgz" -C "$V/raw/nested"
"$B/d0.py" run "rpm -qa 'xen*' 'python3-xen*' kernel-qubes-vm | sort; grep -E '^GRUB_CMDLINE_XEN' /etc/default/grub; cat /etc/qubes-lab-image; journalctl -b -u lab-agent --no-pager | tail -3" > "$V/raw/nested/dom0-packages-and-grub.txt"
cp "$B/vm/boots.log" "$B/vm/install.info" "$V/raw/nested/"
cat "$B/vm/com1-all.log" "$B/vm/com1-boot.log" 2>/dev/null | grep -a -E '^\(XEN\)' > "$V/raw/nested/xen-serial-all-boots.txt" || true
grep -a -E 'Xen version|Command line|CPU Vendor|Unrecognised|Support for|Xen settings' "$V/raw/nested/xen-serial-all-boots.txt" > "$V/raw/nested/xen-serial-decisive-lines.txt" || true
cp "$B"/*.sh "$B"/*.py "$B/lab-agent.service" "$B/xcs-initrd.cpio.gz" "$V/lab/"
sha256sum "$V/raw/nested/dom0-xcs-out.tgz" "$V/lab/xcs-initrd.cpio.gz"
find "$V/raw/nested" -maxdepth 3 -type f | sort

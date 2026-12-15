#!/bin/bash
# r44-audit lab-only fix: longer systemd device/job timeouts on the dom0 kernel command line, so nested boots of this
# image survive a heavily loaded host (seen: initrd gave up on the LUKS partition after the default 90 s at ~60% steal).
L=/root/completion-20261212/r44-audit
P="systemd.default_device_timeout_sec=900 systemd.default_timeout_start_sec=900 rd.timeout=0"
exec >> $L/labfix.log 2>&1
echo "== $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id) persist timeouts"
cat /proc/cmdline
grep -q default_device_timeout_sec /etc/default/grub || echo "GRUB_CMDLINE_LINUX=\"\$GRUB_CMDLINE_LINUX $P\"" >> /etc/default/grub
grep -E '^GRUB_CMDLINE' /etc/default/grub
grub2-mkconfig -o /boot/grub2/grub.cfg >/dev/null 2>&1; echo "grub2-mkconfig rc=$?"
grep -m1 -E 'module2 +/vmlinuz' /boot/grub2/grub.cfg | grep -o 'systemd.default_device_timeout_sec=900.*' | head -1
echo PERSIST_DONE

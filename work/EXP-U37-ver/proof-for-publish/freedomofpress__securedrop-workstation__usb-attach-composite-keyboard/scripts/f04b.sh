#!/bin/bash
K=/root/proof
L=$K/logs
exec >>"$L/f04b.log" 2>&1
echo "===== f04b $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
qvm-device usb list
echo "--- sd-devices before typing"
timeout 300 qvm-run -p -u root sd-devices 'systemctl cat getty@tty1.service | grep -E "^# |Condition|ExecStart="; echo "qubes services: $(ls /run/qubes-service/ | tr "\n" " ")"; passwd -S root; passwd -S user; echo "kernel.sysrq=$(cat /proc/sys/kernel/sysrq)"; echo "foreground VT: $(fgconsole 2>&1)"; who; ls -la /tmp/test-kbd-* 2>&1'
echo "--- typing from the device in sys-usb"
timeout 300 qvm-run -p -u root sys-usb 'python3 - root user' < "$K/hidtype.py"
echo "hidtype rc=$?"
sleep 10
echo "--- sd-devices after typing"
timeout 300 qvm-run -p -u root sd-devices 'ls -la /tmp/test-kbd-* 2>&1; for f in /tmp/test-kbd-*.txt; do echo "$f: $(cat "$f")"; done; who; journalctl -b --no-pager -o short-iso | grep -iE "login|getty|tty1|pam_unix" | tail -20'
echo "STAGE_DONE f04b $(date -u +%FT%TZ)"

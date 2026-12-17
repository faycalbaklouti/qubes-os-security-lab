#!/bin/sh
cd /srv/qubes-lab/repos/qubes-video-companion && echo "qubes-video-companion $(git rev-parse --short HEAD) $(git log -1 --format=%cd --date=short)"
sha256sum sender/webcam.py
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) python=$(python3 -V 2>&1)"
for a in "" "dev-video0+640+480+30" "dev-video1" "dev-ATTACKER-chosen.name_9" "dev-x+1+1+1"; do
  echo "### arg='$a'"
  python3 /srv/qubes-lab/runs/completion-20261212/ENTRY-QREXEC-20261217/scripts/qvc_webcam_harness.py "$a" 2>&1
  echo "exit=$?"
done
echo "### qrexec argument charset (daemon side)"
grep -n -E "sanitize|allowed_chars|isalnum|'[+]'|\\\\+" /srv/qubes-lab/repos/qubes-core-qrexec/libqrexec/*.c /srv/qubes-lab/repos/qubes-core-qrexec/daemon/qrexec-daemon.c 2>/dev/null | grep -i -E "sanitiz|valid_char|is_valid|arg" | head -12


#!/bin/bash
set -u
C=/srv/e2e/u36v/vm/mux/ssh_config
OFF=$(stat -c %s /srv/e2e/u36v/vm/com1-boot.log)
echo "REBOOT start $(date -u +%FT%TZ) com1 offset $OFF"
ssh -F $C dom0 'qvm-shutdown --all --wait --timeout 300; echo "qubes running: $(qvm-ls --raw-data --fields NAME,STATE | grep -c Running)"; sync; systemctl reboot'
ssh -F $C -O exit dom0 2>/dev/null
sleep 20
VMDIR=/srv/e2e/u36v/vm BOOT_TIMEOUT=2400 LOG_OFFSET=$OFF python3 /srv/e2e/u36v/bin/unlock-wait-r44dev.py
echo "REBOOT end $(date -u +%FT%TZ)"

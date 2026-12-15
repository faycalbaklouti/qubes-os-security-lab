#!/usr/bin/env bash
D=/root/e2e/EXP-U33-F01-FABLE/v2
echo "before:"; pgrep -af "$D|e2e-u33f" | grep -v pgrep | cut -c1-170
for pat in "$D/matrix2.sh" "$D/arm.sh" "bash verifier.sh" "bash run_attack.sh" "bash post_crash.sh" "bash swap.sh"; do pkill -f "$pat" 2>/dev/null; done
sleep 1
pkill -f "flock -w 3600 /root/e2e/LOCK bash -c bash verifier.sh" 2>/dev/null
pkill -f "qvm-run -u SYSTEM .* e2e-u33f-win" 2>/dev/null
pkill -f "qvm-run -u SYSTEM -p e2e-u33f-win" 2>/dev/null
sleep 2
echo "after:"; pgrep -af "$D|e2e-u33f-win powershell|run_attack|matrix2" | grep -v pgrep | cut -c1-170
echo "lock holders:"; fuser -v /root/e2e/LOCK 2>&1 | tail -3
echo "$(date -u +%FT%TZ) EXP-U33-F01-FABLE NOTE: stopped my queued arms; the Windows qube e2e-u33f-win stopped answering under Driver Verifier, examining it (no dom0 change)" >> /root/e2e/SWAP.log
xl list | grep u33f

#!/bin/bash
cd /root/e2e/EXP-U11
pkill -f "bash t5b.sh"; pkill -f "bash t5b-start.sh"
for p in $(pgrep -f "qvm-run.*e2e-u11|qrexec-client -d e2e-u11"); do kill $p 2>/dev/null; done
echo "$(date -u +%FT%TZ) T5b first attempt: qrexec in e2e-u11-win no longer answered (qrexec-client: vchan connection timeout) after the interrupted T5 run and the killed qvm-run clients; not investigated further, qube restarted and T5b re-run. First attempt log kept as t5b-attempt1.log" >> NOTES.txt
mv t5b-filesender-regression.log t5b-attempt1.log 2>/dev/null
/root/e2e/L7/qw qvm-shutdown --wait --timeout 180 e2e-u11-win || /root/e2e/L7/qw qvm-kill e2e-u11-win
/root/e2e/L7/qw qvm-start e2e-u11-win
sleep 90
timeout 60 qvm-run --pass-io e2e-u11-win "echo alive" 2>&1 | tail -1 >> NOTES.txt
bash t5b.sh

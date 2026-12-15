#!/bin/bash
D=/root/e2e/RESUBMIT-CODE-core-agent-windows
echo "$(date -u +%FT%TZ) RESUBMIT-CODE-core-agent-windows NOTE: throwaway qube e2e-rcaw-win stopped answering qrexec at 11:42 UTC and spun on 3 vCPUs; restarting it (qvm-shutdown, then qvm-kill if needed); no dom0 change" >> /root/e2e/SWAP.log
date -u +%T
qvm-shutdown --wait --timeout 180 e2e-rcaw-win || { echo "shutdown timed out, killing"; qvm-kill e2e-rcaw-win; }
sleep 5
qvm-ls --raw-data --fields NAME,STATE e2e-rcaw-win
date -u +%T
qvm-start e2e-rcaw-win; echo "start rc=$?"
for i in $(seq 1 60); do timeout 20 qvm-run -u SYSTEM -p e2e-rcaw-win "cmd /c echo qrexec-ok" < /dev/null 2>/dev/null | grep -q qrexec-ok && { echo "qrexec answers at $(date -u +%T)"; break; }; sleep 10; done
echo RESTART_DONE

#!/bin/bash
# pr21-arms3.sh: the PR 21 arms after the stock arm, holding /root/e2e/LOCK (fd 9, closed for every child) so that no dom0 swap restarts qubesd during them.
D=/root/e2e/RESUBMIT-CODE-core-agent-windows
W() { bash $D/wrun.sh "$@" 9>&- | grep -v -E '^(Microsoft Windows|\(c\) Microsoft|C:\\Windows\\System32>|<Objs|$)'; }
R() { bash $D/run-pr21.sh "$@" > /dev/null 2>&1 9>&-; }
note() { echo "$(date -u +%FT%TZ) RESUBMIT-CODE-core-agent-windows $*" >> /root/e2e/SWAP.log; }
PATCHED=8d31174720360b9732771ed7619553b224c0f71eaac45466ea3c98eebe3c78ed
STOCK=b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca
exec 9>/root/e2e/LOCK
echo "=== pr21 arms3 $(date -u +%FT%TZ) waiting for LOCK"
flock -w 2400 9 || { echo "LOCK busy"; echo PR21_ARMS_DONE; exit 3; }
note "START: live runs for qubes-core-agent-windows#21 in the throwaway qube e2e-rcaw-win, holding LOCK so that no qubesd restart interrupts them; no package or dom0 config change (boot_id $(cat /proc/sys/kernel/random/boot_id))"
echo "=== LOCK taken $(date -u +%FT%TZ); dom0: $(rpm -q qubes-core-dom0)"
W SYSTEM $D/ps/lo-reset.ps1
W SYSTEM $D/ps/swap.ps1 pr21r3-Release
W SYSTEM $D/ps/hash.ps1 | grep -q $PATCHED || { echo "PATCHED BINARY NOT INSTALLED"; note "END: stopped, the patched binary didn't install; no dom0 change"; echo PR21_ARMS_DONE; exit 3; }
R patched3 race single dump bat exe vbs pdf pdfwarm docx txt txtsame names newtype handedit dump editor; echo "patched3 done $(date -u +%T)"
W SYSTEM $D/ps/hash.ps1 | grep -q $PATCHED || { echo "PATCHED BINARY GONE BEFORE THE UAC ARM"; note "END: stopped before the UAC arm; no dom0 change"; echo PR21_ARMS_DONE; exit 3; }
R uac3 uac-on reset pdf txt dump uac-off; echo "uac3 done $(date -u +%T)"
W SYSTEM $D/ps/swap.ps1 stock
W SYSTEM $D/ps/hash.ps1 | grep -q $STOCK || { echo "STOCK NOT RESTORED"; note "END: stopped, stock not restored in the throwaway qube; no dom0 change"; echo PR21_ARMS_DONE; exit 3; }
W SYSTEM $D/ps/lo-reset.ps1
R stock3-again bat txt docx; echo "stock3-again done $(date -u +%T)"
W SYSTEM $D/ps/hash.ps1
echo "dom0 at the end: $(rpm -q qubes-core-dom0)"
note "END: live runs for qubes-core-agent-windows#21 done; e2e-rcaw-win and e2e-rcaw-mgmt stay until this lane's cleanup; no dom0 change"
echo PR21_ARMS_DONE

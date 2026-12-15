#!/bin/bash
# pr21-arms.sh: the qubes.OpenInVM arms for PR 21 in e2e-rcaw-win: stock, this branch, this branch with UAC on, stock again.
D=/root/e2e/RESUBMIT-CODE-core-agent-windows
W() { bash $D/wrun.sh "$@" | grep -v -E '^(Microsoft Windows|\(c\) Microsoft|C:\\Windows\\System32>|<Objs|$)'; }
echo "=== pr21 arms $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
bash $D/push-builds.sh | grep pr21r3
W SYSTEM $D/ps/lopolicy.ps1
W user $D/ps/regtypes.ps1 before
W SYSTEM $D/ps/handlers.ps1 reset
W SYSTEM $D/ps/swap.ps1 stock
bash $D/run-pr21.sh stock3 files bat exe vbs pdf docx txt names > /dev/null 2>&1; echo "stock3 done $(date -u +%T)"
W SYSTEM $D/ps/swap.ps1 pr21r3-Release
bash $D/run-pr21.sh patched3 race single dump bat exe vbs pdf pdfwarm docx txt txtsame names newtype handedit dump editor > /dev/null 2>&1; echo "patched3 done $(date -u +%T)"
bash $D/run-pr21.sh uac3 uac-on reset pdf txt dump uac-off > /dev/null 2>&1; echo "uac3 done $(date -u +%T)"
W SYSTEM $D/ps/swap.ps1 stock
bash $D/run-pr21.sh stock3-again bat txt > /dev/null 2>&1; echo "stock3-again done $(date -u +%T)"
W SYSTEM $D/ps/hash.ps1
echo PR21_ARMS_DONE

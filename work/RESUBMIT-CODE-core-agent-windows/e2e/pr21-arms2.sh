#!/bin/bash
# pr21-arms2.sh: the PR 21 arms after the stock arm of 14:23-14:47: this branch, this branch with UAC on, stock again.
D=/root/e2e/RESUBMIT-CODE-core-agent-windows
W() { bash $D/wrun.sh "$@" | grep -v -E '^(Microsoft Windows|\(c\) Microsoft|C:\\Windows\\System32>|<Objs|$)'; }
PATCHED=8d31174720360b9732771ed7619553b224c0f71eaac45466ea3c98eebe3c78ed
STOCK=b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca
echo "=== pr21 arms2 $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
W SYSTEM $D/ps/lo-reset.ps1
W SYSTEM $D/ps/handlers.ps1 reset
W SYSTEM $D/ps/swap.ps1 pr21r3-Release
W SYSTEM $D/ps/hash.ps1 | grep -q $PATCHED || { echo "PATCHED BINARY NOT INSTALLED"; echo PR21_ARMS_DONE; exit 3; }
bash $D/run-pr21.sh patched3 race single dump bat exe vbs pdf pdfwarm docx txt txtsame names newtype handedit dump editor > /dev/null 2>&1; echo "patched3 done $(date -u +%T)"
W SYSTEM $D/ps/hash.ps1 | grep -q $PATCHED || { echo "PATCHED BINARY GONE BEFORE THE UAC ARM"; echo PR21_ARMS_DONE; exit 3; }
bash $D/run-pr21.sh uac3 uac-on reset pdf txt dump uac-off > /dev/null 2>&1; echo "uac3 done $(date -u +%T)"
W SYSTEM $D/ps/swap.ps1 stock
W SYSTEM $D/ps/hash.ps1 | grep -q $STOCK || { echo "STOCK NOT RESTORED"; echo PR21_ARMS_DONE; exit 3; }
W SYSTEM $D/ps/lo-reset.ps1
bash $D/run-pr21.sh stock3-again bat txt docx > /dev/null 2>&1; echo "stock3-again done $(date -u +%T)"
W SYSTEM $D/ps/hash.ps1
echo PR21_ARMS_DONE

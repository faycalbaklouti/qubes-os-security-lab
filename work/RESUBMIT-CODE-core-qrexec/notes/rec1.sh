#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
cd $R/JUDGE-QUEUE
echo "===== done/ADV20-REMOTEVM-10914-pr.md"; cat done/ADV20-REMOTEVM-10914-pr.md
echo; echo "===== items/ADV20-REMOTEVM-10914-pr.json"; cat items/ADV20-REMOTEVM-10914-pr.json
echo; echo "===== items/TIGHTEN-POSTS-20261214-r11-QubesOS-qubes-core-qrexec-263.json"; cat items/TIGHTEN-POSTS-20261214-r11-QubesOS-qubes-core-qrexec-263.json
echo; echo "===== claimed"; ls claimed | grep -iE "ADV20|qrexec-263|RESUBMIT" 
echo; echo "===== held"; ls held | grep -iE "ADV20|qrexec-263|RESUBMIT"
echo; echo "===== items (RESUBMIT / qrexec)"; ls -la items | grep -iE "RESUBMIT|qrexec" | head -40
echo; echo "===== ADV20-REMOTEVM"; ls -la $R/ADV20-REMOTEVM | head -80
echo; echo "===== JQ-ADV20-REMOTEVM"; ls -la $R/JQ-ADV20-REMOTEVM | head -60

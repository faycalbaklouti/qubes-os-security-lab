#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
P=/srv/qubes-lab/tracker/proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target
echo "===== tracker HEAD"; git -C /srv/qubes-lab/tracker log --oneline -1
echo "===== proof folder tree"; (cd $P && find . -type f | sort | head -150); echo; du -sh $P
echo "===== lane scripts"; ls -la $R/ADV20-REMOTEVM/scripts | head -150
echo "===== lane out/ logs/ patches/ planned/"; ls -la $R/ADV20-REMOTEVM/out $R/ADV20-REMOTEVM/logs $R/ADV20-REMOTEVM/patches $R/ADV20-REMOTEVM/planned | head -60

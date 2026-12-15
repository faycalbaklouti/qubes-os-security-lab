set -u
R=/srv/qubes-lab/runs/completion-20261212
flock $R/ISSUE-FIX-CLAIMS.lock -c '
  if grep -q "qubes-issues#10914 " '$R'/ISSUE-FIX-CLAIMS.txt; then echo ALREADY; else
    echo "QubesOS/qubes-issues#10914 ADV20-REMOTEVM $(date -u +%FT%TZ) (RemoteVM transport RPC gets the caller target instead of the resolved one; same root cause as tracker finding H02-01)" >> '$R'/ISSUE-FIX-CLAIMS.txt; echo CLAIMED; fi'
grep -n 10914 $R/ISSUE-FIX-CLAIMS.txt

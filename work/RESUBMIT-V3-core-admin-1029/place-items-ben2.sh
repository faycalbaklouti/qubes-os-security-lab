set -e
for f in /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/ben-threads-2/queue/*.json; do
  b=$(basename $f)
  [ -e /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/$b ] && { echo "exists: $b"; continue; }
  cp $f /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/.$b.tmp && mv /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/.$b.tmp /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/$b
  echo "placed $b"
done
ls -la --time-style=+%T /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/ | grep ben2

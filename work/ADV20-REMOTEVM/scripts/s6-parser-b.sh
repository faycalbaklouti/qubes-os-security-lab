set -u
awk 'NR>=712 && NR<=1046 || NR>=1061 && NR<=1110 || NR>=1141 && NR<=1345 {printf "%d: %s\n", NR, $0}' /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/parser-4315.py

#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
Q=$R/JUDGE-QUEUE
echo "== submissions.md rows for mgmt-salt"
grep -n -i -E 'mgmt-salt|11412|10243|disp-mgmt' /srv/qubes-lab/tracker/docs/submissions.md | head -40
echo "== tracker HEAD"
git -C /srv/qubes-lab/tracker log -1 --format='%H %cI %s'
echo "== queue entries"
ls -la $Q/items/ | grep -i -E 'mgmt-salt|11412|U17' 
ls -la $Q/done/ | grep -i -E 'mgmt-salt|11412|U17'
ls -la $Q/held/ | grep -i -E 'mgmt-salt|11412|U17'
ls -la $Q/claimed/ | grep -i -E 'mgmt-salt|11412|U17'
echo "== lane dirs"
ls -d $R/EXP-U17* $R/*U17* $R/TIGHTEN-POSTS-20261214 $R/*11412* 2>/dev/null
echo "== proof folder in tracker"
ls -la /srv/qubes-lab/tracker/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/ | head -80
echo "== council records mentioning mgmt-salt"
ls -d $R/COUNCIL/*salt* $R/COUNCIL/*U17* $R/COUNCIL/*11412* 2>/dev/null

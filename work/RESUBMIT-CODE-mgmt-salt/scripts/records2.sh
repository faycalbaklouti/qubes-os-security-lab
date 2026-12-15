#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
Q=$R/JUDGE-QUEUE
O=$R/RESUBMIT-CODE-mgmt-salt/records
mkdir -p $O
cp $Q/items/EXP-U17-rev2-01-qubes-mgmt-salt.json $Q/items/EXP-U17-rev-01-qubes-mgmt-salt.json $Q/items/EXP-U17-ver-01-qubes-mgmt-salt.json $Q/items/TIGHTEN-POSTS-20261214-r04-QubesOS-qubes-mgmt-salt-50.json $Q/items/TIGHTEN-POSTS-20261214-r28-QubesOS-qubes-issues-11412.json $O/ 2>&1
cp $Q/done/EXP-U17-rev2-01-qubes-mgmt-salt.md $O/done-EXP-U17-rev2-01.md
cp $Q/held/EXP-U17-rev-01-qubes-mgmt-salt.md $O/held-EXP-U17-rev-01.md
cp $Q/held/EXP-U17-ver-01-qubes-mgmt-salt.md $O/held-EXP-U17-ver-01.md
cp /srv/qubes-lab/tracker/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md $O/proof-README.md
cp /srv/qubes-lab/tracker/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/fix.patch $O/proof-fix.patch
cp /srv/qubes-lab/tracker/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/build-rpms.sh $O/proof-build-rpms.sh
ls -la $Q/claimed/EXP-U17-rev2-01-qubes-mgmt-salt/ $Q/claimed/TIGHTEN-POSTS-20261214-r04-QubesOS-qubes-mgmt-salt-50 2>&1
ls -la $Q/done/ $Q/held/ | grep -i -E 'TIGHTEN.*(r04|r28)'
for d in EXP-U17 EXP-U17-REV2 EXP-U17-rev EXP-U17-ver EXP-U17-sec2 EXP-U17-fablecr JQ-EXP-U17-REV2 JQ-11412-CLARITY TIGHTEN-POSTS-20261214; do echo "=== $d"; ls -la $R/$d | head -40; done
echo "=== proof logs + scripts"
ls -la /srv/qubes-lab/tracker/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/logs /srv/qubes-lab/tracker/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/logs/* /srv/qubes-lab/tracker/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/scripts

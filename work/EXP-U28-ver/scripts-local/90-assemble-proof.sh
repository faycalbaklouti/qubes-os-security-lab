#!/bin/bash
# Assemble the publishable proof folder from the lane's logs, scripts and patches.
# Internal names are replaced consistently in the published copies (the top README says so); nothing else is edited.
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U28-ver
L=/srv/qubes-lab/runs/completion-20261212/EXP-U28/patches
P=$V/proof; A=$V/aws4
rm -rf $P/*/logs $P/*/scripts $P/*/patch $P/sphinx
put() { local dst=$1; shift; mkdir -p $dst; for f in "$@"; do [ -e "$f" ] && cp -r "$f" $dst/ || echo "MISSING $f"; done; }

d=$P/01-connecttcp-single-port
put $d/logs $V/logs/baremetal/f01-connecttcp.txt
[ -e $A/logs/10-f01-connecttcp.attempt2-starved.txt ] && cp $A/logs/10-f01-connecttcp.attempt2-starved.txt $d/logs/nested-lab-partial.txt
put $d/scripts $V/scripts-local/80-f01-baremetal.sh $V/scripts-local/pol.py
put $d/patch $L/0001-firewall-limit-the-qubes.ConnectTCP-examples-to-the-.patch

d=$P/02-emergency-restore-verify-first
put $d/logs $V/logs/baremetal/f02a-backup.txt $A/logs/32-f02b-restore.txt $A/logs/33-f02c-lastpart.txt $A/restore/trials
put $d/scripts $V/scripts-local/82-f02a-baremetal.sh $V/scripts-local/page-steps.sh $V/scripts-local/flip.py $V/scripts-local/32-f02b-restore.sh $V/scripts-local/33-f02c-lastpart.sh
put $d/patch $V/patches-v2/v2-emergency-restore-verify-first.patch
cp $L/0006-backup-v4-emergency-restore-verify-every-part-before.patch $d/patch/first-version.patch

d=$P/03-restored-templates-old-repos
M=$V/logs/mainlab
put $d/logs $A/logs/40-f03-key42.txt $M/f03a.log $M/f03b.log $M/f03a-attempt1-keyring.log
mkdir -p $d/logs/out; for f in f03-install.txt f03-backup.txt f03-restore.txt f03-vmupdate.txt f03-distupgrade.txt f03-dom0-install.txt f03-dom0-remove.txt; do cp $M/out/$f $d/logs/out/; done
put $d/scripts $V/scripts-local/40-f03-key42.sh $V/scripts-local/41c-f03-mainlab.sh $V/scripts-local/41d-f03-distupgrade.sh
put $d/patch $V/patches-v2/v2-restore-old-templates.patch
cp $L/0005-backup-mention-template-upgrades-when-migrating-to-a.patch $d/patch/first-version.patch

d=$P/04-rpc-policy-filecopy
put $d/logs $V/logs/baremetal/f04-filecopy.txt
put $d/scripts $V/scripts-local/81-f04-baremetal.sh $V/scripts-local/pol.py
put $d/patch $L/0002-rpc-policy-show-the-example-in-the-R4.1-policy-forma.patch

d=$P/05-firewall-settings-note
put $d/logs $M/f05.log $M/f05-first-run.log $A/logs/50-inspect-fwmodel.txt
put $d/scripts $V/scripts-local/52-f05-mainlab.sh $V/scripts-local/fw_tab_apply.py $V/scripts-local/dnsq.py
put $d/patch $V/patches-v2/v2-firewall-settings-note.patch
cp $L/0007-firewall-say-which-rules-the-Settings-tab-keeps-open.patch $d/patch/first-version.patch

d=$P/06-verify-iso-validity
put $d/logs $A/logs/21-f06-signatures.txt $A/logs/20-f06a-lookalike.txt
mv $d/logs/21-f06-signatures.txt $d/logs/f06-signatures.txt; mv $d/logs/20-f06a-lookalike.txt $d/logs/f06a-lookalike.txt
put $d/scripts $V/scripts-local/21-f06-signatures.sh
put $d/patch $V/patches-v2/v2-verify-iso-validity.patch
cp $L/0003-verifying-signatures-say-that-a-good-ISO-signature-m.patch $d/patch/first-version.patch

put $P/sphinx $V/logs/08-sphinx-build.txt $V/logs/09-sphinx-strict.txt $V/logs/71-v2-build.txt $V/logs/72-v2-restore.txt $V/logs/73-final-build.txt $V/scripts/08-sphinx-build.sh $V/scripts/09-sphinx-strict.sh $V/scripts/73-final-build.sh
put $P/lab $A/logs/14-update-check2.txt

find $P -name '__pycache__' -prune -exec rm -rf {} \;
sed -i -e '/^ - /d' -e "s/^VMs not selected for backup:\$/VMs not selected for backup: (the shared lab's other qubes; list removed)/" $P/03-restored-templates-old-repos/logs/out/f03-backup.txt
find $P -type f \( -name '*.txt' -o -name '*.sh' -o -name '*.py' -o -name '*.md' -o -name '*.patch' -o -name '*.log' -o -name '*.repo' \) -print0 | xargs -0 sed -i \
  -e 's#/srv/qubes-lab/runs/completion-20261212/EXP-U28-ver#/work#g' \
  -e 's#/srv/qubes-lab/runs/completion-20261212/EXP-U28/patches#/work/patches-first-version#g' \
  -e 's#/srv/qubes-lab/runs/EXP-U28-ver#/work#g' \
  -e 's#/root/completion-20261212/EXP-U28-ver#/root/doc-check#g' \
  -e 's#e2e-l8-gitdvm#other-lab-qube#g' \
  -e 's#EXP-U28-ver #doc check #g' -e 's#EXP-U28-ver#doc-check#g' -e 's#EXP-U28#doc-recipes#g' \
  -e 's#u28vwork#docwork#g' -e 's#u28v#doc#g'
echo "left-over internal names (should be none):"; grep -r -n -E "EXP-U|u28|completion-2026" $P | cut -c1-160 | head -20
echo "size: $(du -sh $P | cut -f1); files: $(find $P -type f | wc -l)"
find $P -maxdepth 2 | sort | head -60

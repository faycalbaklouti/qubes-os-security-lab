#!/bin/bash
# Write PR-1024/evidence/lab-results.txt: the scenario headings and result lines of every lab run
# of the final PR 1024 packages. Usage: labresults.sh
L=/srv/lanes/RESUBMIT-CODE-core-admin-w2c
cd $L/lablogs2 || exit 1
out=$L/PR-1024/evidence/lab-results.txt
{
echo "Lab results for the PR 1024 packages. Qubes OS 4.3.2 (nested lab), 14 Dec 2026. Stock: qubes-core-dom0 4.3.53-1 from the current"
echo "repository. Test packages: v4.3.53 plus the qubes/backup.py hunk of the first commit (release 1.pr1024c1, backup.py sha256"
echo "29a4ede1) and of both commits (release 1.pr1024h, backup.py sha256 ce266056); each differs from an unmodified rebuild of the tag"
echo "in that one file. Each block has the scenario headings and the result lines of one run. Full logs: lablogs2/ in the lane dir."
echo "S and K scenarios: scripts e2e/backup.sh and e2e/s4.sh (target qube). L scenarios: e2e/local.sh (local target in dom0)."
for f in backup-stock1.log backup-pr1024c1.log s4-pr1024c1.log backup-pr1024h.log s4-pr1024h.log local-stock-cancel.log local-pr1024h-cancel.log local-stock-fill.log local-pr1024h-fill.log backup-stock5.log; do
  echo
  if [ ! -f $f ]; then echo "######## $f: not run yet when this file was written"; continue; fi
  echo "######## $f"
  grep -E "^=====|^qubes-core-dom0-|site-packages/qubes/backup.py$|SIGINT|^Backup error|^\[exit [0-9]+[ ,]|^\[afterwards|still running|has ended|is full|free on the target after|no verdict|a tar process|qubesadmin.backup: -> Done|DONE-" $f | grep -v "^\$ qvm-backup" | cut -c1-330
done
} > $out
wc -l $out

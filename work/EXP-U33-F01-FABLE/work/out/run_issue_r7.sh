#!/usr/bin/env bash
set -u
R=/srv/qubes-lab/runs/completion-20261212
X=$R/EXP-U33-F01-FABLE/work/ctx-issue-r7
cd /srv/lanes/EXP-U33-F01-FABLE/work
python3 /srv/lanes/council.py --item EXP-U33-F01-issue --round 7 --kind issue --repo QubesOS/qubes-issues \
  --author anthropic/claude-opus-5-5 \
  --context aws:$R/EXP-U33-XFAM/VERDICTS.md \
  --context aws:$X/02-shipped-driver.log \
  --context aws:$X/PLAN-holdfix.md \
  --context aws:$X/issue-r7-title.txt \
  aws:$R/EXP-U33-F01-FABLE/work/out/issue-r7.md
echo "COUNCIL_ISSUE_R7_EXIT=$?"

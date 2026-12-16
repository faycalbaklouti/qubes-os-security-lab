#!/usr/bin/env bash
set -u
R=/srv/qubes-lab/runs/completion-20261212
X=$R/EXP-U33-F01-FABLE/work/ctx-issue-r6
cd /srv/lanes/EXP-U33-F01-FABLE/work
python3 /srv/lanes/council.py --item EXP-U33-F01-issue --round 6 --kind issue --repo QubesOS/qubes-issues \
  --author anthropic/claude-opus-5-5 \
  --context aws:$R/EXP-U33-XFAM/VERDICTS.md \
  --context aws:$X/README-main.md \
  --context aws:$X/RESPONSES.md \
  --context aws:$X/mail-upstream-draft.txt \
  --context aws:$X/issue-r6-title.txt \
  aws:$R/EXP-U33-F01-FABLE/work/out/issue-r6.md
echo "COUNCIL_ISSUE_R6_EXIT=$?"

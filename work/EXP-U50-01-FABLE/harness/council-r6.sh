#!/bin/bash
set -u
cd /srv/lanes
L=/srv/qubes-lab/runs/completion-20261212/EXP-U50-01-FABLE
C=/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U50-01-FABLE
P=/srv/qubes-lab/runs/completion-20261212/EXP-U50-01-FABLE/proof-for-publish/QubesOS__qubes-issues__6768-prompt-under-qube-popup
Q="$(cat /srv/lanes/EXP-U50-01-FABLE/work/r11/question-r6.txt)"
python3 /srv/lanes/council.py --item EXP-U50-01-FABLE --round 6 --kind reply --repo QubesOS/qubes-issues --author anthropic/claude-opus-5-5 \
  --question "$Q" \
  --context aws:$L/PLAN.md \
  --context aws:$C/round-5/RESPONSES.md \
  --context aws:$P/README.md \
  --context aws:$P/xfce/run-2/run.log \
  --context aws:$L/ctx-r5/maintainer-statements-r5.md \
  --context aws:$L/ctx-r5/run2-trials.txt \
  --context aws:$L/ctx-r5/model-record-r5.md \
  --context aws:$L/ctx-r5/source-excerpt-screen-locker.md \
  --context aws:$P/kde/approvals-20261215T041328Z.txt \
  --context aws:$P/kde/approvals-20261215T045820Z.txt \
  --context aws:$P/kde/approvals-20261215T050404Z.txt \
  aws:$L/texts/comment.md
echo "COUNCIL-EXIT=$?"

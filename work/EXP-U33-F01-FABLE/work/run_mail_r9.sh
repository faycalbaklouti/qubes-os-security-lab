#!/usr/bin/env bash
set -u
R=/srv/qubes-lab/runs/completion-20261212
X=$R/EXP-U33-F01-FABLE/work/ctx-mail-r9
cd /srv/lanes/EXP-U33-F01-FABLE/work
python3 /srv/lanes/council.py --item EXP-U33-F01 --round 9 --kind mail --repo xen-project/win-pv-drivers \
  --author anthropic/claude-opus-5-5 \
  --context aws:$R/EXP-U33-XFAM/VERDICTS.md \
  --context aws:$X/README-main.md \
  --context aws:$X/README-driver-verifier.md \
  --context aws:$X/RESPONSES.md \
  --context aws:$X/PLAN.md \
  --context aws:$X/msg00075.txt \
  --context aws:$X/msg00082.txt \
  --context aws:$X/SUPPORT-excerpt.txt \
  aws:$R/EXP-U33-F01-FABLE/work/out/mail-r9.txt
echo "COUNCIL_MAIL_R9_EXIT=$?"

#!/bin/sh
cd /srv/lanes/FINDINGS-EXP-U43
python3 /srv/lanes/council.py --item FINDINGS-EXP-U43 --round 5 --kind prose --repo faycalbaklouti/qubes-os-security-lab --author anthropic/claude-opus-5-5 --question "$(cat notes/council-round-5-question.txt)" --context prompt.md --context PLAN.md --context /srv/lanes/council/FINDINGS-EXP-U43/round-4/RESPONSES.md --context src/EXP-U43-XFAM/VERDICTS.md --context src/EXP-U43-ver/SUMMARY.md --context SUMMARY.md docs.patch > notes/council-round-5.out 2>&1
echo "COUNCIL5_EXIT=$?" >> notes/council-round-5.out

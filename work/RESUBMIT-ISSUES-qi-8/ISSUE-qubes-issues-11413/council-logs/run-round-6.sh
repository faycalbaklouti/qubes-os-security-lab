#!/bin/bash
cd /srv/lanes/RESUBMIT-ISSUES-qi-8/tmp || exit 1
echo "WORKING: RESUBMIT-ISSUES-qi-8 - council round 6 for 11413"
python3 /srv/lanes/council.py --item RESUBMIT-ISSUES-qi-8-11413 --round 6 --kind prose --repo QubesOS/qubes-issues --author anthropic/claude-opus-5-5 \
  --question "$(cat /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/council-logs/round-6-question.txt)" \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/CONSTRAINTS.md \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/FACTS.md \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/PLAN.md \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/current-title.txt \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/style-check.txt \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/council-logs/RESPONSES-round-1.md \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/council-logs/RESPONSES-round-2.md \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/council-logs/RESPONSES-round-3.md \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/council-logs/RESPONSES-round-4.md \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/council-logs/RESPONSES-round-5.md \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/council-logs/body-round-5.md \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/COUNCIL-SUMMARIES.md \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/proof-README.md \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/issue-9421.txt \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/qsb-078-2022.txt \
  --context /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-4/inputs/u25vb-vb01.txt \
  --context /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-4/inputs/u25vb-vb03b.txt \
  --context /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-4/inputs/u25vb-vb07.txt \
  --context /srv/lanes/council/RESUBMIT-ISSUES-qi-8-11413/round-4/inputs/u25vb-vb08.txt \
  --context /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/vb-03b-clean.sh \
  /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/body.md > /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/council-logs/round-6.log 2>&1
echo "COUNCIL_EXIT=$?" >> /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/council-logs/round-6.log
tail -8 /srv/lanes/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11413/council-logs/round-6.log

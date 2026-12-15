#!/bin/bash
cd /srv/lanes/EXP-U36-01-FABLE || exit 9
L=/srv/lanes/EXP-U36-01-FABLE
python3 /srv/lanes/council.py --item EXP-U36-01-FABLE --round 2 --kind prose --repo QubesOS/qubes-core-admin \
  --author anthropic/claude-opus-5-5 \
  --question "Judge all five artifacts: the issue title and body for QubesOS/qubes-issues, the PR title and body for QubesOS/qubes-core-admin, and fix.patch (diff and commit message, written by Claude Fable 5.2). 1. Is [sec:low] the right tag under the Qubes threat model, given the evidence on both sides in CONTEXT-round2.md? 2. Do the first lines of the Brief summary and of the PR state the four security grounds from that evidence, without overclaiming? 3. Would marmarek and ben-grande understand the issue and the PR in 30 seconds, and what would they cut or move into a fold? 4. Does the patch or its commit message have a defect, and do the texts describe the change correctly? 5. Is anything visible or folded wrong, unsupported by the logs, or internal vocabulary?" \
  --context $L/CONTEXT-round2.md --context $L/PLAN.md \
  $L/issue-title.txt $L/issue.md $L/pr-title.txt $L/pr.md $L/fix.patch > $L/council-r2.log 2>&1
echo "COUNCIL_EXIT round=2 rc=$?"
tail -8 $L/council-r2.log

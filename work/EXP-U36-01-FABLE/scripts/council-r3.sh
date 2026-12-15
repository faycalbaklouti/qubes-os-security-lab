#!/bin/bash
cd /srv/lanes/EXP-U36-01-FABLE || exit 9
L=/srv/lanes/EXP-U36-01-FABLE
python3 /srv/lanes/council.py --item EXP-U36-01-FABLE --round 3 --kind prose --repo QubesOS/qubes-core-admin \
  --author anthropic/claude-opus-5-5 \
  --question "Round 2 blocked on overclaiming, a regression sentence that contradicted the logs, shutdown versus restart, incomplete folds, internal vocabulary in folds, extra examples in the issue and the cause of the container test failures; the answers are in round-2/RESPONSES.md. Judge the revised issue (title and body) and PR (title and body) and the revised commit message in fix.patch, whose tree is unchanged (38f107f4). Is every visible and folded claim supported by the logs in CONTEXT-round2.md, are the four security grounds first and honest, and is anything still unclear for marmarek or ben-grande?" \
  --context $L/CONTEXT-round2.md --context /srv/lanes/council/EXP-U36-01-FABLE/round-2/RESPONSES.md \
  $L/issue-title.txt $L/issue.md $L/pr-title.txt $L/pr.md $L/fix.patch > $L/council-r3.log 2>&1
echo "COUNCIL_EXIT round=3 rc=$?"
tail -8 $L/council-r3.log

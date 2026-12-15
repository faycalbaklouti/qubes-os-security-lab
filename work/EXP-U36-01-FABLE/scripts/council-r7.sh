#!/bin/bash
cd /srv/lanes/EXP-U36-01-FABLE || exit 9
L=/srv/lanes/EXP-U36-01-FABLE
python3 /srv/lanes/council.py --item EXP-U36-01-FABLE --round 7 --kind prose --repo QubesOS/qubes-core-admin \
  --author anthropic/claude-opus-5-5 \
  --question "Final confirmation on the exact bytes that would be posted. The arbiter round (round 6) found no blocking point and asked for small wording changes, which are applied (round-6/RESPONSES.md). Check only that these final texts and the commit message in fix.patch (tree unchanged, 38f107f4) are correct against the logs in CONTEXT-round2.md and that no change introduced an error. List as BLOCKING only an error of fact or a rule that a QubesOS maintainer would hold the post for." \
  --context $L/CONTEXT-round2.md --context /srv/lanes/council/EXP-U36-01-FABLE/round-6/RESPONSES.md \
  $L/issue-title.txt $L/issue.md $L/pr-title.txt $L/pr.md $L/fix.patch > $L/council-r7.log 2>&1
echo "COUNCIL_EXIT round=7 rc=$?"
tail -8 $L/council-r7.log

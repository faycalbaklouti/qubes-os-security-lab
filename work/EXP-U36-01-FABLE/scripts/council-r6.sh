#!/bin/bash
cd /srv/lanes/EXP-U36-01-FABLE || exit 9
L=/srv/lanes/EXP-U36-01-FABLE
python3 /srv/lanes/council.py --item EXP-U36-01-FABLE --round 6 --kind prose --repo QubesOS/qubes-core-admin \
  --author anthropic/claude-opus-5-5 \
  --question "This is the arbiter round after four prose rounds (qubes-submission-council step 5). Round 4 blocked on an unmarked excerpt in the issue fold, the cause of the container test failures, and an 81 s figure without a trace; the author fixed each point (round-4/RESPONSES.md). The tree is unchanged (38f107f4) and passed the shape round (round 5: ship from GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon). For each round-4 point, and for anything else, say which side marmarek and ben-grande would take: is the final issue (title and body) and PR (title and body, commit message in fix.patch) ready to post, or what exactly still blocks? Placeholders PROOF_URL, TRACKER_PROOF_URL and ISSUE_NUMBER are filled mechanically at posting time." \
  --context $L/CONTEXT-round2.md --context /srv/lanes/council/EXP-U36-01-FABLE/round-4/RESPONSES.md \
  $L/issue-title.txt $L/issue.md $L/pr-title.txt $L/pr.md $L/fix.patch > $L/council-r6.log 2>&1
echo "COUNCIL_EXIT round=6 rc=$?"
tail -8 $L/council-r6.log

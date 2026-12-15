#!/bin/bash
cd /srv/lanes/EXP-U36-01-FABLE || exit 9
L=/srv/lanes/EXP-U36-01-FABLE
python3 /srv/lanes/council.py --item EXP-U36-01-FABLE --round 4 --kind prose --repo QubesOS/qubes-core-admin \
  --author anthropic/claude-opus-5-5 \
  --question "Round 3 blocked on the tag direction at shutdown, an overbroad and misquoted policy sentence, wording that joined two live runs, summaries in place of complete output in the folds, and internal checkout paths; the answers are in round-3/RESPONSES.md. Judge the revised issue (title and body), PR (title and body) and the commit message in fix.patch (tree unchanged, 38f107f4). Is every visible and folded claim supported by the logs described in CONTEXT-round2.md, is each excerpt marked as such with a link to its complete log, and would marmarek and ben-grande find anything unclear or overstated?" \
  --context $L/CONTEXT-round2.md --context /srv/lanes/council/EXP-U36-01-FABLE/round-3/RESPONSES.md \
  $L/issue-title.txt $L/issue.md $L/pr-title.txt $L/pr.md $L/fix.patch > $L/council-r4.log 2>&1
echo "COUNCIL_EXIT round=4 rc=$?"
tail -8 $L/council-r4.log

#!/bin/sh
cd /srv/lanes/CLOSE-11414 || exit 1
python3 /srv/lanes/council.py --item CLOSE-11414 --round 9 --kind prose --repo faycalbaklouti/qubes-os-security-lab --author anthropic/claude-fable-5-2 \
  --question "$(cat question-round-9.txt)" \
  --context threads/thread-11414.md --context threads/thread-1033.md --context CONSTRAINTS.md --context PLAN.md \
  --context responses-round-7.md --context responses-round-8.md --context manpage-paranoid.txt \
  --context proof-README.md --context page-after-edit.md --context page-blame.txt --context index-row-current.md --context tracker-note.patch \
  --context /srv/lanes/rules/PROOF-RULES.md --context aws:/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/README.md \
  --context check-page-before-edit.txt --context check-page-after-edit.txt --context check-page-before-edit-default.txt --context check-page-after-edit-default.txt \
  --context check-tracker-insert.txt --context check-tracker-insert-plain.txt --context check-tracker-row.txt \
  --context check-commit-msg.txt --context check-commit-msg-row.txt --context check-index-before-edit.txt --context check-index-after-edit.txt \
  tracker-note.md > council-logs/round-9.log 2>&1
echo "COUNCIL-EXIT round-9 rc=$?" >> council-logs/round-9.log
tail -n 7 council-logs/round-9.log

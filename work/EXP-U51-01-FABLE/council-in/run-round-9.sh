#!/bin/bash
cd /srv/lanes/EXP-U51-01-FABLE/work
python3 /srv/lanes/council.py --item EXP-U51-01-FABLE --round 9 --kind prose \
  --repo QubesOS/qubes-issues --author anthropic/claude-opus-5-5 \
  --question "$(cat council-in/round-9-question.txt)" \
  --context council-in/round-9-context.md \
  --context /srv/lanes/council/EXP-U51-01-FABLE/round-8/RESPONSES.md \
  --context /srv/lanes/EXP-U51-01-FABLE/tmp/proof-001b2a06/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md \
  --context /srv/lanes/EXP-U51-01-FABLE/tmp/proof-001b2a06/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/ticket-steps.log \
  --context /srv/lanes/EXP-U51-01-FABLE/tmp/proof-001b2a06/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/ro-first.log \
  --context /srv/lanes/EXP-U51-01-FABLE/tmp/proof-001b2a06/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/run-stock-4.3.19.log \
  aws:/srv/qubes-lab/runs/completion-20261212/EXP-U51-01-FABLE/planned/issue-title.txt aws:/srv/qubes-lab/runs/completion-20261212/EXP-U51-01-FABLE/planned/issue-body.md > council-round-9.out 2>&1
echo "COUNCIL_EXIT=$?" >> council-round-9.out
tail -n 8 council-round-9.out

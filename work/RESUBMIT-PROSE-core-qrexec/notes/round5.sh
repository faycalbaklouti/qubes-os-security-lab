#!/bin/sh
set -u
L=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-PROSE-core-qrexec
C=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-qrexec
log=/tmp/rpcq263/round-5.log
echo "started $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)" > "$log"
python3 /srv/lanes/council.py --item RESUBMIT-PROSE-core-qrexec-263 --round 5 --kind prose --repo QubesOS/qubes-core-qrexec \
  --author anthropic/claude-opus-5-5 \
  --question "$(cat /tmp/rpcq263/round-5-question.txt)" \
  --context aws:$L/PR-263/context/CONTEXT.md --context aws:$L/PR-263/PLAN.md \
  --context aws:$L/PR-263/round-1-RESPONSES.md --context aws:$L/PR-263/round-2-RESPONSES.md \
  --context aws:$L/PR-263/round-3-RESPONSES.md --context aws:$L/PR-263/round-4-RESPONSES.md \
  --context aws:$C/PR-263/FACTS.md --context aws:$C/PR-263/patches/remotevm-transport-target-main.patch \
  --context aws:$L/PR-263/context/proof-README.md --context aws:$L/PR-263/context/traces.md \
  --context aws:$L/PR-263/context/issue-10914.md --context aws:$L/PR-263/context/limits-official.txt \
  --context aws:$L/PR-263/context/repro-setup.sh \
  aws:$L/PR-263/body.md >> "$log" 2>&1
echo "COUNCIL_EXIT=$?" >> "$log"

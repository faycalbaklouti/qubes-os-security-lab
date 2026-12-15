#!/bin/bash
cd /root/completion-20261212/EXP-U65/prompt || exit 1
echo "WORKING: EXP-U65 - KDE prompt trials start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname)"
python3 - "$@" <<'PY'
import os, sys
sys.argv = ["u65run.py", os.environ.get("TRIALS", "ktrials.json")] + sys.argv[1:]
sys.path.insert(0, "/root/completion-20261212/EXP-U65/prompt")
import u65run
print("leftover prompts closed before the batch:", u65run.close_leftover_prompts(), flush=True)
u65run.main()
PY
echo "BATCH_END $(date -u +%FT%TZ) rc=$?"

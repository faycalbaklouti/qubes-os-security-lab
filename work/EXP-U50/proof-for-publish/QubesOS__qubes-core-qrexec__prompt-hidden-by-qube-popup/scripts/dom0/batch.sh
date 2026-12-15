#!/bin/bash
# Run the EXP-U50 prompt trials under the display lock; close the leftover prompt first.
cd /root/e2e/EXP-U50/prompt || exit 1
echo "WORKING: EXP-U50 - prompt trials start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
flock -w 900 /root/e2e/LOCK.display python3 - "$@" <<'PY'
import os, sys
sys.argv = ["u50run.py", os.environ.get("TRIALS", "trials.json")] + sys.argv[1:]
sys.path.insert(0, "/root/e2e/EXP-U50/prompt")
import u50run
print("leftover prompts closed before the batch:", u50run.close_leftover_prompts(), flush=True)
u50run.main()
PY
echo "batch end $(date -u +%FT%TZ) rc=$?"

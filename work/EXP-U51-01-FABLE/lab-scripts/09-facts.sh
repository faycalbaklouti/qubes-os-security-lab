#!/bin/bash
echo "--- A: does the policy load when an include file is missing? (copy of the policy dir, one file removed)"
rm -rf /root/u51f/poltest; mkdir -p /root/u51f/poltest; cp -a /etc/qubes/policy.d /root/u51f/poltest/
rm /root/u51f/poltest/policy.d/include/admin-global-rwx
python3 - <<'PY'
import pathlib
from qrexec.policy.parser import FilePolicy
try:
    FilePolicy(policy_path=pathlib.Path("/root/u51f/poltest/policy.d"))
    print("policy loaded")
except Exception as e:
    print("policy does not load:", type(e).__name__, str(e)[:300])
PY
rm -rf /root/u51f/poltest
echo "--- B: update processes and pending dom0 updates"
pgrep -af "qubes-dom0-update" | cut -c1-100
grep -E '^\[|^enabled' /etc/yum.repos.d/qubes-dom0.repo | paste - - | head -12
timeout 600 qubes-dom0-update --check-only 2>&1 | tail -25; echo "check-only rc=${PIPESTATUS[0]}"
date -u +%FT%TZ

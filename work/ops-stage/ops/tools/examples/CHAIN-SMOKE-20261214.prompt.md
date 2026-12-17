TASK: Smoke-test the lane-then-verifier chain. This is executable work, not a context handoff.

Run exactly these commands with your bash tool, then reply with exactly CHAIN-LANE-OK:
1. ssh aws 'mkdir -p /srv/qubes-lab/runs/completion-20261212/CHAIN-SMOKE-20261214'
2. ssh aws 'printf "# CHAIN-SMOKE-20261214\n\nTest lane for the remote chain runner. No findings: it read no code and makes no claims.\n" > /srv/qubes-lab/runs/completion-20261212/CHAIN-SMOKE-20261214/SUMMARY.md'
3. ssh aws 'echo done > /srv/qubes-lab/runs/completion-20261212/CHAIN-SMOKE-20261214/STATUS'

Do nothing else.

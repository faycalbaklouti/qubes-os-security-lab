# RESUBMIT-V3-core-agent-linux-2-PR-705 round 3 (shape): answers

Author: Claude Opus 5.5 (this lane), 16 Dec 2026. Result: clean, one valid critique (GPT 6.3 Astra, OpenAI family; the
code was written by Claude Opus 5.5, Anthropic), verdict ship, nothing to delete. Tree reviewed and to be shipped:
9ffd21e4246d72d95de82e6e9f77e62d01372dad (commit f752f1b4). `git diff --shortstat` against main before and after the
round: 3 files changed, 36 insertions(+), 2 deletions(-). The tree is unchanged.

## NON-BLOCKING

1. Smallest fix (both forward chains to drop, keeping vifs, bridges and NetworkManager sharing): agreed.
2. State ownership (each family file owns its verdict, the hook decides sharing once per event): agreed.
3. No existing helper identifies shared connections; groups 1 and 2 are set by setup-ip and vif-route-qubes: agreed.
4. Nothing to delete; `reapply` stays (the live run shows the group follows `nmcli device modify`); the trailing
   counters follow the input chains: agreed.
5. Behaviour beyond the report (default drop, custom-forward rule for published ports, every group-0 bridge accepted,
   both families when either is shared, untested Debian, Docker and IPv6): agreed; the body states the
   published-port consequence and the bridge limit visibly, and the untested scope in the testing fold.

`style-check --kind shape`: 0 failures, 1 warning (size: 38 changed non-test lines, above 30). Reason: each family file
needs the same 5 lines, and the hook needs the applied-connection lookup over D-Bus that round 1 asked to keep; the
posted head had 79.

## Result

Ship tree 9ffd21e4 as reviewed.

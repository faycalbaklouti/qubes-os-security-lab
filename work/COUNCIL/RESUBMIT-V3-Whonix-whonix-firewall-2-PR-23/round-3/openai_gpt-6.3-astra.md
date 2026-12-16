BLOCKING: none

NON-BLOCKING:
- The smallest fix is to submit the existing lockdown commands in one transaction without losing the previous best-effort lockdown on failure. The diff does only that. | Keep the single hunk.
- `usr/libexec/whonix-firewall/enable-firewall:53–69` owns the lockdown rules. `on_failure()` at line 76 calls that function to generate the transaction and again only if the pipeline fails. | Keep both calls. Neither duplicates the rule definitions.
- I searched for `firewall_lockdown`, `nftables_cmd`, `--file` and existing firewall tests. `firewall-common:218–220,234–239` already writes and loads a ruleset, but requires the normal firewall script on disk. | Keep the existing command override at `enable-firewall:40` and the stdin pipeline.
- Neither `tests/test_firewall_dry_run.sh` nor `tests/test_reloadfirewall_errexit.sh` exercises this wrapper. The patch adds no tests or guard-only assertions. | Delete no tests or branches.
- `enable-firewall:76` adds a pipeline and a conditional retry. A rejected transaction retains the original sequential lockdown and its filtering gap. The default command, drop policies, failure markers, exit status and normal startup path remain unchanged. | Keep the fallback. Removing it would abandon lockdown entirely when the transaction fails.

CHOICE: n/a
VERDICT: ship

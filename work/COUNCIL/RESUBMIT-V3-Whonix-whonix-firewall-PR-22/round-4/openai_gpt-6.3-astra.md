BLOCKING: none

NON-BLOCKING:
- Smallest fix | Accept the three neighbor discovery messages a workstation sends, then reject remaining non-TCP traffic from both IP families. The production diff does only that.
- Ownership | `nft_output()` in `usr/bin/whonix-workstation-firewall:393-399` owns the decision. The generated rules in `test-output/new/workstation-default.nft:38-39`, `workstation-ip-list.nft:38-39` and `workstation-timesync.nft:76-77` record its output. `tests/test_firewall_dry_run.sh:356-366` checks the order. No second function computes the policy.
- Reuse | I searched `usr/bin`, `firewall-common` and `tests` for neighbor discovery rules, protocol rejects and ordering helpers. The existing five-type rules include router advertisements and redirects. No shared helper implements the narrower policy. Keep `test_workstation_default()` and its existing `pass` and `fail` helpers. `assert_contains()` checks presence only.
- Tests | Delete no added hunk, branch or test. The order check exercises generated output rather than a guard. All six mutations fail that check. The existing generic `counter accept` assertion at `tests/test_firewall_dry_run.sh:368` is redundant but predates this change. The temporary assertion accepting either reject form disappears from the final tree.
- Other behavior | The `!= tcp` operator and configuration defaults stay unchanged. Both restricted modes now accept the three outgoing discovery types. `timesync-fail-closed` also rejects other IPv6 non-TCP traffic before its per-user gateway exceptions. The allow-UDP and tunnel rulesets are byte-identical. Live packet verification of this tree remains pending.

CHOICE: n/a

VERDICT: ship

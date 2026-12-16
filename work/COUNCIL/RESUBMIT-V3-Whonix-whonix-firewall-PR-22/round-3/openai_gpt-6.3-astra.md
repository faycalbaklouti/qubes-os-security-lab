BLOCKING:
- `usr/bin/whonix-workstation-firewall:397`, `tests/test_firewall_dry_run.sh:360`, and the matching generated rules | Remove `nd-router-advert` and `nd-redirect` from the outgoing exception. Both become newly permitted in timesync-fail-closed and IP-list modes. RFC 4861 sections 6.2.4 and 8.3 explicitly prohibit hosts from sending these messages. The gateway's output rules and workstation's input rules don't establish a need for workstation output. ([rfc-editor.org](https://www.rfc-editor.org/rfc/rfc4861.html)) | Keep router solicitation, neighbor solicitation and neighbor advertisement before the family-independent reject. Remove the same two types from the three snapshots and the order assertion.

NON-BLOCKING:
- Smallest fix | Reject non-TCP output for both address families while preserving the neighbor discovery messages the workstation needs. The diff exceeds that scope by two message types.
- Ownership | `nft_output()` in `usr/bin/whonix-workstation-firewall:245` owns the policy. Lines 393–399 emit the exception and reject once. The snapshots reproduce them at `test-output/new/workstation-default.nft:38–39`, `workstation-ip-list.nft:38–39` and `workstation-timesync.nft:76–77`. The test checks their order at `tests/test_firewall_dry_run.sh:356–366`.
- Reuse | Searched `usr/` and `tests/` for `nd-neighbor`, `nd-redirect`, `meta l4proto`, `ip protocol != tcp`, `nft_output` and order assertions. `firewall-common:405` handles input. Gateway line 342 and host line 141 emit their own output rules. No shared output helper or order assertion exists. Keep `test_workstation_default()` and its existing `pass` and `fail` helpers.
- Tests | Keep the order check. All six negative cases fail it, including the missing neighbor advertisement. It checks generated behavior rather than a guard. The existing generic `counter accept` assertion at lines 367–368 is redundant because the preceding comparison already requires the unconditional accept.
- Other behavior | The `!=` operator and configuration defaults remain unchanged. Allow-UDP and tunnel output are identical. Timesync now rejects non-TCP IPv6 traffic before the existing user-specific gateway exceptions at lines 408–415. Both restricted modes newly accept outgoing neighbor discovery. The supplied results establish rule generation and syntax, not live packet behavior.

CHOICE: n/a

VERDICT: shrink

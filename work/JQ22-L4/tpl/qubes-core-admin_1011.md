Prevent two running qubes on the same NetVM from sharing an IP address and overwriting each other's `/qubes-firewall/<ip>/` rules in QubesDB, while keeping `qvm-clone` working on qubes with a manually set IP.

`qvm-clone` creates the destination qube halted and copies `ip` via the Admin API. Rejecting duplicate IPs on halted qubes breaks `qvm-clone`, while letting two qubes share an IP on the same NetVM lets the second replace the first's firewall rules in `sys-firewall`.

Halted qubes may still share an address, while at most one non-halted qube per address may use a given NetVM:

- `on_pre_spawn()` and `attach_network()` refuse to connect when another non-halted qube holds the IPv4/IPv6 address on that NetVM. Active qubes track their live interface address until detach or shutdown (recovered from libvirt XML on `domain-load`) so online `ip` edits keep protecting the live interface.
- Changing `ip`, `ip6`, `netvm`, or `default_netvm` on a non-halted qube fails on collision (checking auto IPv6 only when enabled on the target NetVM, without leaking qube names in Admin API errors).
- `reload_firewall_for_vm()` and `set_mapped_ip_info_for_vm()` skip halted duplicates when a running qube owns the address; pre-existing running duplicates fail closed to `drop` until one halts.
- `ip`/`ip6` use `clone=False` so disposables do not inherit manually set IPs, and new `qid`/`dispid` allocation avoids existing manually set addresses when free IDs exist.

### Tested

Unit tests: 15 new tests in `qubes/tests/vm/mix/net.py` fail on `main` and pass here (and on a `release4.3` backport; 100% diff coverage, `black -l 80`, 0 `pylint` 4.2 messages in touched files, conflict-free with #999/#1000/#1008/#1009/#1010). GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/3182392023).

End to end on Qubes OS 4.3.2 nested in KVM (Xen 4.19.6), with this commit cherry-picked onto `v4.3.53` (runtime changes identical, see [backport-equivalence.txt](@@LOG QubesOS__qubes-core-admin__1011 backport-equivalence.txt@@)) and installed as a `qubes-core-dom0` RPM. A running qube with the manually set IP `10.137.0.250` and the single rule `drop` was cloned with `qvm-clone`, and the clone's firewall was set to `accept`.

| | Stock 4.3.53 | With this PR |
|---|---|---|
| Start the clone while the original runs | starts | refused |
| NetVM rules for `10.137.0.250` | `accept` (the clone's) | `drop` (the original's) |
| Original qube's pings leaving the NetVM | 3 | 0 |
| Clone started after the original halts | starts with `accept` | starts with `accept` |
| Clone + start of qubes with automatic IPs | works | works |

```
# stock 4.3.53, both qubes running with 10.137.0.250
    QubesDB in test-fws /qubes-firewall/10.137.0.250/:
      0000 = action=accept
    PROBE test-a11 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 3
# with this PR, qubesd journal
2026-12-12T15:11:40+00:00 dom0 qubesd[104230]: ERROR: vm.test-b11: Start failed: Cannot start qube test-b11: address 10.137.0.250 is already used by another running qube on test-fws
    QubesDB in test-fws /qubes-firewall/10.137.0.250/:
      0000 = action=drop
    PROBE test-a11 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 0
```

The test harness retried the refused start several times, so the journal has the same refusal more than once ([journal excerpt](@@LOG QubesOS__qubes-core-admin__1011 logs/qubesd-journal-pr1011-refusal.txt@@)). Full logs and the package swap record: [proof](@@PROOF QubesOS__qubes-core-admin__1011@@). Qube names in the traces are shortened to `test-*`.

@@FOLD QubesOS__qubes-core-admin__1011 | Before: | Before: stock qubes-core-dom0 4.3.53@@

@@FOLD QubesOS__qubes-core-admin__1011 | After: | After: qubes-core-dom0 4.3.53 with this PR (same steps)@@

Fixes QubesOS/qubes-issues#11365

Written with AI assistance.

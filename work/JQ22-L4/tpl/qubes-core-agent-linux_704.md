Fixes two bugs in `FirewallWorker` (`qubesagent/firewall.py`) that leave existing connections open when `qvm-firewall` rules are tightened on a running qube.

Because the `forward` chain accepts `ct state established,related` before per-VM rules, tightening rules relies on `qubes-firewall` to delete newly blocked `conntrack` entries.

### Change

- Compare port-range bounds (`dstports`) and `dport` as integers instead of strings (`'2000' <= '18080' <= '20000'` was `False` lexicographically), raising `RuleParseError` on invalid ranges.
- Parse portless protocols (`icmp`, `icmpv6`, `gre`, numeric `unknown`) and `[OFFLOAD]` entries in `conntrack_get_connections()`, stopping at the reply tuple, and pass `--icmp-type` / `--icmpv6-type` (or omit `--dport`) in `conntrack_drop()`.
- Strip IPv6 link-local `%zone` suffixes and match Qubes virtual DNS (`10.139.1.1`/`2`, recorded pre-DNAT in `conntrack`) in `is_blocked()`.

### Tested

Bare-metal Qubes OS 4.3.2 (Xen 4.19.6), with this commit built into `qubes-core-agent` 4.3.48 RPMs and installed in the firewall qube's template. `qubesagent/firewall.py` is the same in `main` and `release4.3`, so the tested file is identical to this head ([backport-equivalence.txt](@@LOG QubesOS__qubes-core-agent-linux__704 backport-equivalence.txt@@)). A client kept a TCP connection to port 18080 open and kept pinging, then its rules were tightened to `drop proto=tcp dstports=2000-20000` and `drop proto=icmp`.

| After tightening (~21 s window) | Stock 4.3.48 | With this PR |
|---|---|---|
| Old conntrack entries (tcp/18080 `[OFFLOAD]`, icmp) | still there | removed |
| Bytes the server got on the old TCP connection | 3300 | 0 |
| Ping replies on the old flow | 33 | 0 |
| New connection | refused | refused |
| New connection after `qvm-firewall reset` | works | works |

```
# stock 4.3.48
server: receives between tighten+5s and reset: 33 bytes: 3300
client: ping replies between tighten+5s and reset: 33
# with this PR
server: receives between tighten+5s and reset: 0 bytes: 0
client: ping replies between tighten+5s and reset: 0
```

The IPv6 `%zone` and virtual-DNS parts are covered by unit tests only. GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3155691761). Full logs: [proof](@@PROOF QubesOS__qubes-core-agent-linux__704@@). Qube names in the traces are shortened to `test-*`.

@@FOLD QubesOS__qubes-core-agent-linux__704 | Before: | Before: stock qubes-core-agent 4.3.48 in the firewall qube@@

@@FOLD QubesOS__qubes-core-agent-linux__704 | After: | After: qubes-core-agent 4.3.48 with this PR (same steps)@@

Fixes QubesOS/qubes-issues#11321

Written with AI assistance.

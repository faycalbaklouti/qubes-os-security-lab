# Audit Summary: Q44-G-0147

- **Chunk**: `Q44-G-0147` (`qubes-core-agent-linux/network/vif-route-qubes:1-267`, tree `r44`, class `G`, 267 lines; byte-identical in `r43`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0147 LEDGER.tsv` -> `OK Q44-G-0147 rows=4` (exit `0`)

## Function Counts (`LEDGER.tsv`)
- **Total functions**: 4
- **clean**: 3 (`network_hooks`, `conntrack_purge`, `qubesdb_read_bool`)
- **lead**: 1 (`<script-main>`, containing 3 distinct leads in `FINDINGS.md`)
- **unreachable**: 0
- **not-built**: 0

## Leads Grouped by Confidence (`FINDINGS.md` — 3 leads total)

### High confidence (0)
- None.

### Medium confidence (3)
1. **LEAD Q44-G-0147-01** (`qubes-core-agent-linux/network/vif-route-qubes:80`) — Unvalidated QubesDB `/mapped-ip/$ip4/visible-ip` and `visible-gateway` (from dead `net.fake-*` validation handlers in `qubes-core-admin/qubes/vm/mix/net.py:686-700`) flow into `vif-qubes-nat.sh:73-91` root `nft` ruleset interpolation (including `nft` `include` in `sys-firewall`'s root mount namespace) and `ip` commands. **Duplicate status**: already reported in tracker (`ADV:02` / `XSW-02`, no upstream issue/PR, still unfixed in `r44` and `r43`); sibling found in `qubesagent/firewall.py:466-499`.
2. **LEAD Q44-G-0147-02** (`qubes-core-agent-linux/network/vif-route-qubes:215`) — On `online`, `conntrack_purge` executes before `nft add element $ipt qubes downstream { $addr }` (line 225) and before `ip route add` (line 246), creating a TOCTOU window in which a compromised upstream NetVM on `eth0` can hairpin-seed an `ESTABLISHED` masqueraded conntrack entry for `$addr` and inject unsolicited packets past `oifgroup 2 drop` and `qubes-firewall` whenever `/connected-ips` does not cover `$addr` (deterministically true for all `net.fake-ip` qubes via `net.py:548`, when `qubes-firewall` is disabled, or during async `/connected-ips` lag on new DispVMs). **Duplicate status**: new; affects `r44` and `r43`.
3. **LEAD Q44-G-0147-03** (`qubes-core-agent-linux/network/vif-route-qubes:224`) — On overlapping `vif<old> offline` after `vif<new> online` for the same IP (a race anticipated by `metric=$(( max_domid - domid ))` at lines 102-109), `vif<old> offline` unconditionally executes `nft delete element $ipt qubes downstream { $addr }` on a non-refcounted flat set, permanently removing the live VM's IP from `qubes-antispoof` `@downstream` and causing `vif<new>`'s later `offline` atomic `nft` transaction to fail with `ENOENT` (rolling back `allowed` deletion and aborting route/address/`network_hooks` cleanup). **Duplicate status**: new; affects `r44` and `r43`.

### Low confidence (0)
- None.

## Notable Functional / Non-Security Observations (`CHECKLIST.md`)
- `qubesdb_read_bool` (`vif-route-qubes:172-180`): `test -n "$value"` treats explicit service-off value `"0"` (written by `qubes-core-admin/qubes/ext/services.py:106-108,172-174`) as enabled (`return 0`), failing more hardened rather than failing open.
- `harden-network-interfaces` (`vif-route-qubes:185-195`): `--prefix` filters skip `net.ipv6.max_hbh_opts_length` (typo for `max_hbh_length`) and `net.ipv6.max_dst_opts_length` in `81-qubes.conf.optional` (already recorded in tracker `proofs/QubesOS__qubes-core-agent-linux__harden-network-interfaces-ipv6-limits` as `bug:low`, opt-in service off by default).
- `qubes-nat-accel` (`vif-route-qubes:122-144`): already tracked as `VPN-F7` (downgraded to `LOW` for late user-inserted VPN killswitches without `conntrack -F`); also lacks locking across `/proc/sys/net/ipv4/conf/*` enumeration and `nft` flowtable rebuild (fail-closed reliability race).
- `vif-route-qubes:257`: writes `1` to `/proc/sys/net/ipv6/conf/${vif}/proxy_ndp` even during `offline` when `$vif` still exists and `back_ip6` is non-empty.

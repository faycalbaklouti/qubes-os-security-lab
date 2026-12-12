# Opt-in IPv6 firewall rules using `ip6 nexthdr` can be bypassed with an IPv6 `PadN` extension header

> **Corrected 12 Dec 2026:** sending these packets needs root (`CAP_NET_RAW`) inside the qube, not an unprivileged process: as a normal user `setsockopt(IPV6_DSTOPTS)` fails with `EPERM`. A default AppVM gives root through passwordless sudo. The bypass is now shown end to end on bare-metal Qubes OS 4.3.2 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eca0ef865f8d8390b21a586117e534e39307b408/proofs/QubesOS__qubes-core-agent-linux__ipv6-nexthdr-padn/README.md)): with the released `qubes-core-agent-4.3.48`, 4 PadN packets passed `drop proto=udp` / `drop proto=tcp dstports=80`; with the fix, 0. The same mismatch makes `accept proto=udp dstports=N` rules drop PadN UDP packets (also shown live). Upstream PR: [`QubesOS/qubes-core-agent-linux#714`](https://github.com/QubesOS/qubes-core-agent-linux/pull/714), rated `[bug:low]` (opt-in IPv6, blacklist-style rules, root in the qube).

| | |
|---|---|
| **Finding ID** | `H12-03` |
| **Severity** | **MEDIUM (conditional: requires opt-in IPv6 + blacklist-style `drop proto=...` rules ahead of `accept`)** |
| **Why this is outside the default QSB folder** | Confirmed in live `qubes-core-agent-4.3.48-1.fc44` (`/usr/lib/python3.14/site-packages/qubesagent/firewall.py`, md5 `afb7ff8bb317bc5d9b07bda09a6d7b70`, identical to upstream `573c5c057134`) and proven end-to-end in isolated Linux kernel network namespaces. Placed here (`v12-net-fw-whonix`: `CONFIRMED_NON_QSB`) because: **1)** IPv6 is **disabled by default** on Qubes OS 4.3.2 (IPv6 forwarding is disabled and `qubes-antispoof.nft` drops downstream IPv6 — note: [Advisory 49 §3](49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#3-the-ipv6-is-off-firewall-rules-are-never-loaded-inside-qubes-already-known-a-one-line-fix-breaks-vpn-set-ups) showed `qubes-ipv6-disabled.nft` is not actually loaded — and enabling IPv6 requires explicit opt-in `qvm-features sys-net ipv6 1`); and **2)** only **blacklist-style** rulesets (e.g. `drop proto=udp` or `drop proto=tcp dstports=80` ahead of a broader `accept`) fail open — whitelist rulesets (`accept proto=tcp dstports=443` + final `drop`) fail closed. |
| **How it was proven** | `nft --debug=netlink -c -f -` bytecode inspection + real Linux kernel `ip netns` packet-forwarding test loading exact `qubes-antispoof.nft` + `qubes-ipv6.nft` + `NftablesWorker` rules (`reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py::test_c1_ipv6_exthdr`, independently re-run by `v12-net-fw-whonix`): plain IPv6 UDP received `0` packets, whereas `IPV6_DSTOPTS` UDP received `1` packet (63B) and `IPV6_DSTOPTS` TCP:80 received `1` packet (88B); switching `ip6 nexthdr` to `meta l4proto` reduced both to `0` packets. **Honest proof bound:** verified in Linux kernel netns with exact live Qubes nftables rules and verified live package byte-identity; **Corrected 12 Dec 2026:** now also executed live on bare-metal Qubes OS 4.3.2 with an IPv6-enabled firewall qube ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eca0ef865f8d8390b21a586117e534e39307b408/proofs/QubesOS__qubes-core-agent-linux__ipv6-nexthdr-padn/README.md)). |
| **Affected packages** | `qubes-core-agent-linux` (`origin/HEAD` `573c5c057134`, live `qubes-core-agent-4.3.48-1.fc44`) |
| **Adversarial review** | Hunter [`h12-net-fw-whonix`](../../verification/adversarial-review/third-pass/h12-net-fw-whonix-result.json) -> Opposite-family verifier [`v12-net-fw-whonix`](../../verification/adversarial-review/third-pass/v12-net-fw-whonix-verdict.json) (`CONFIRMED_NON_QSB`, `MEDIUM` conditional) |
| **Reproducer** | [`reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py`](../../reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py) |
| **Verified standalone fix (`main` & `release4.3`)** | [`h12-04-qubes-core-agent-linux-ipv6-l4proto-main.patch`](../../patches/verified/core-python/h12-04-qubes-core-agent-linux-ipv6-l4proto-main.patch) / [`r43`](../../patches/verified/core-python/h12-04-qubes-core-agent-linux-ipv6-l4proto-r43.patch) (`meta l4proto` with `icmp` -> `icmpv6` mapping verified in `nft --debug=netlink` + `ip netns`: [index & logs](../../patches/verified/core-python/README.md); replaces [WITHDRAWN combined patch 05](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch)) |

## Plain-English summary

When IPv6 is enabled on Qubes OS (`qvm-features sys-net ipv6 1`), `qubes-firewall` translates `qvm-firewall` protocol rules (`proto=tcp`, `proto=udp`, `proto=icmp`) into nftables rules using `ip6 nexthdr <proto>`. In nftables, `ip6 nexthdr` inspects only byte 6 of the outer IPv6 header — it does **not** walk past IPv6 extension headers. Root inside an IPv6-enabled qube (`CAP_NET_RAW`; passwordless sudo in a default AppVM) can attach an 8-byte `PadN` Destination Options header via `setsockopt(IPPROTO_IPV6, IPV6_DSTOPTS, ...)`, setting byte 6 to `60` (Destination Options) before the real UDP/TCP/ICMPv6 payload. Any IPv6 `drop proto=...` rule fails to match and falls through to a later `accept` rule.

## Technical details

### Root cause

- **Code path:** `qubes-core-agent-linux/qubesagent/firewall.py:546-550` (`NftablesWorker.prepare_rules()`):
  ```python
  if family == 6:
      nft_rule += ' ip6 nexthdr {}'.format(proto)
  ```
- **nftables bytecode proof (`nft --debug=netlink -c -f -`):**
  ```text
  [ payload load 1b @ network header + 6 => reg 1 ]
  [ cmp eq reg 1 0x00000011 ]
  ```
  Even when `tcp dport 80` or `udp dport ...` appears later in the same rule (`firewall.py:594-596`), the expressions are AND-ed together, so when byte 6 is `60` (`NEXTHDR_DEST`) the rule evaluates to `False`.
- **Why sysctls and `nf_conntrack` do not block it:**
  - Per RFC 8200, intermediate forwarding routers (`ip6_forward` in `sys-firewall`) do not inspect Destination Options; therefore `net.ipv6.max_dst_opts_length=0` (in optional `network/81-qubes.conf.optional:3`) is consulted only on local delivery (`ip6_input`), never on forwarded traffic.
  - Linux `nf_conntrack` walks past `NEXTHDR_DEST` via `ipv6_skip_exthdr()`, marking the packet `NEW` (not `invalid`) so `ct state invalid drop` in `qubes-ipv6.nft` lets it pass.
- **Trigger payload (socket opened as root inside an IPv6 AppVM; needs `CAP_NET_RAW`, corrected 12 Dec 2026):**
  ```python
  sock.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, b"\x00\x00\x01\x04\x00\x00\x00\x00")
  ```
- **Whitelist vs. blacklist scope:** Whitelist rulesets (`accept proto=tcp dstports=443` followed by `drop`) are **not** bypassed (failing to match `accept` falls through to `drop`). Only blacklist-style rules (`drop proto=udp` or `drop proto=tcp dstports=80` followed by `accept`) fail open.

## Am I affected? (Safe `dom0` self-check)

```bash
# 1. Check whether IPv6 is enabled on any NetVM or qube:
qvm-ls --raw-list | while read -r vm; do
  v=$(qvm-features "$vm" ipv6 2>/dev/null || true)
  [ -n "$v" ] && echo "$vm: ipv6=$v"
done

# 2. Check whether any qube uses drop-before-accept protocol rules:
qvm-ls --raw-list | while read -r vm; do
  qvm-firewall "$vm" list 2>/dev/null | grep -qE '^\s*[0-9]+\s+drop\s+\S+\s+(tcp|udp|icmp)' && echo "CHECK $vm"
done
```

## Workaround, fix, and verification

- **Immediate workaround:** If you opt in to IPv6, use default-deny **whitelist** rulesets (`accept ...` + final `drop`) rather than `drop proto=...` ahead of `accept`.
- **Permanent fix:** Verified standalone [`h12-04-qubes-core-agent-linux-ipv6-l4proto-main.patch`](../../patches/verified/core-python/h12-04-qubes-core-agent-linux-ipv6-l4proto-main.patch) / [`r43`](../../patches/verified/core-python/h12-04-qubes-core-agent-linux-ipv6-l4proto-r43.patch) (replacing [WITHDRAWN combined patch 05](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch)) replaces `' ip6 nexthdr {}'.format(proto)` with `' meta l4proto {}'.format(proto)` (with `icmp` -> `icmpv6` mapping) in `qubesagent/firewall.py:549` and updates `test_firewall.py`.
- **Verify after patching:** Run `sudo python3 reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py` (confirms `IPV6_DSTOPTS` UDP and TCP:80 packets drop from `1` to `0` under `meta l4proto`) and `python3 -m unittest qubesagent.test_firewall`.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A2 (memory-safe Python 3, fixed-argv scripts, & declarative kernel `nf_tables` virtual registers — structurally `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: firewall, `conntrack`, IPv6 RDNSS, and VPN kill-switch bugs can let unwanted network packets through when unpatched, but they never execute attacker code or control `RIP`. `py_ast_boundary_check.py --assert-clean` on `qubesagent/firewall.py` and `qubes-setup-dnat-to-ns` confirms **`0` `ctypes`/`eval`/`exec` and `0` `shell=True` calls** (`nft` receives rules strictly over `stdin` with `shell=False`, and `conntrack` receives discrete argument arrays). Isolated-namespace `nft --debug=netlink -c` verification against Linux 6.18 `nft_do_chain()` proves all emitted rules write solely to virtual registers `NFT_REG_VERDICT` and `NFT_REG_1..4` with bounded `NF_ACCEPT`/`NF_DROP`/`NFT_JUMP` verdicts (`43/43` tests pass with `0` shell executions and `PC_CONTROLLED = 0`).
- **Proof artifacts & recorded trace:** [`lane-14-firewall-nft-vpn.md`](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md) (JSON verdict: [`lane-14-firewall-nft-vpn.json`](../../verification/pc-control-proofs/verdicts/lane-14-firewall-nft-vpn.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
  ```


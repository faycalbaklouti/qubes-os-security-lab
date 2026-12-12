# Upstream traffic can enter a user-created VPN qube's tunnel: bounded lab observation (#11320)

> **Upstream (checked 12 December 2026):** [`#11320`](https://github.com/QubesOS/qubes-issues/issues/11320) (open, HW42: the behaviour is correct but the reasoning is wrong); [`QubesOS/qubes-core-agent-linux#705`](https://github.com/QubesOS/qubes-core-agent-linux/pull/705) (open).

> **Scope correction (2 December 2026):** The test used a **dummy tunnel**, not a real VPN or a user guide's kill switch. A broad manual `iifgroup != 2` drop reduced the lab's upstream packet counter from three to zero, but it can break legitimate container and hotspot forwarding. The original combined [patch 05 is WITHDRAWN — DO NOT APPLY](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch). This report is **not a default-install QSB and not proof of an IP/DNS leak to the public internet**. The narrow two-line `iifgroup 1` fix (`11320-qubes-core-agent-linux-nft-uplink-forward-{main,r43}.patch`) was subsequently live-verified on Qubes OS 4.3.2 against the same dummy-tunnel setup in [Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt). No end-to-end security impact beyond the observed test forwarding has been demonstrated.

**What a normal user should know:** If you have set up a downstream VPN/ProxyVM yourself, a compromised upstream network qube may be able to send its **own** packets through that VPN qube's tunnel, making them look like traffic from the VPN qube. In this isolated lab, `sys-net` sent three packets through `sys-firewall` to a dummy tunnel; a temporary rule stopped them. The experiment does **not** show that a downstream AppVM leaked its packets, that a real WireGuard/OpenVPN server received them, or that stock Qubes ships an affected `sys-vpn`.

## What was actually observed

- [Verbatim live Trace 13](../../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt) records an upstream `sys-net` route to `10.200.0.2` via `sys-firewall`, a `wg_test0` **dummy** egress interface on `sys-firewall`, three NAT-masqueraded ICMP packets (`packets 3 bytes 252`), then `packets 0 bytes 0` after a **manual** `iifgroup != 2 ct state new drop` rule. That temporary broad rule was never the linked source patch. It was *not* tested for normal containers/hotspots and is **not recommended** for production.
- Qubes `qubes-ipv4.nft` and `qubes-ipv6.nft` intentionally permit forwarding from local non-`vif*` interfaces (including group-0 containers/hotspots); their `oifgroup 2` rule blocks direct upstream-to-downstream-qube forwarding. The `dnat-dns` script's no-resolver DROP rule is intentionally broad. Neither policy can safely be replaced with a blanket `policy drop` or `iifgroup != 2` check.
- The **new** [two-line review-only candidate and complete host-kernel packet-test packet](../../verification/maintainer-triage/candidates/11320/README.md) adds `iifgroup 1 counter drop` in each forward chain, *without changing DNS or group-0 forwarding*. Real source files were loaded into isolated Linux namespaces on the AWS host: upstream IPv4, IPv6, and DNS-to-nonlocal-resolver paths passed to the dummy tunnel before but not after; allowed client/container traffic and DNS were checked. Fedora 41/44 userspace `nft -c` checks also passed. Those archived netns logs used the AWS host kernel; on 3 December 2026 the same standalone `iifgroup 1` patch (`11320`) was also verified live on Qubes OS 4.3.2 against the dummy-tunnel setup ([Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)), while keeping the same scope bounds (dummy tunnel, group-0/IPv6-only nuances, no real WireGuard/OpenVPN production soak). Note also that the separate post-saturation IPv6-off patch in [Advisory 49 §3](../02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md#3-the-ipv6-is-off-firewall-rules-are-never-loaded-inside-qubes-already-known-a-one-line-fix-breaks-vpn-set-ups) preserves the `ip6 qubes custom-forward` chain used by community VPN kill-switch scripts.

## Safe read-only self-check

Inside a **user-created VPN ProxyVM**, these commands show the current forwarding chain and which group the Xen uplink actually has. They **cannot diagnose a real VPN leak**:

```bash
rpm -q qubes-core-agent-networking
sudo nft list chain ip qubes forward
sudo nft list chain ip6 qubes forward
ip -d link show eth0
```

The narrow candidate applies only to an ingress interface assigned **group 1** by Qubes `setup-ip` (normally a Xen uplink with an IPv4 address). Physical NICs in `sys-net` and container/hotspot bridges generally use **group 0** and are not covered; IPv6-only uplinks skipped by `setup-ip` or an uplink brought up early by NetworkManager can also remain group 0. `ct state related,established` responses are accepted ahead of the new drop. Verify these distinctions in your own VM; interface names and user policies vary.

## Workaround and approval gates

**There is no tested, universal zero-rebuild rule for every Qubes VPN, physical NIC, local resolver, and container/hotspot configuration.** Do not paste the old broad manual rule, flush `custom-forward`, or overwrite a user's firewall script. For a site-specific solution, isolate a test VPN qube and capture *both* zero unwanted upstream packets and successful authorized downstream, container, and virtual-DNS traffic. The [workarounds page](../WORKAROUNDS.md) no longer offers the unsafe script.

Before approval: build the narrowly scoped networking package (`qubes-core-agent-networking-4.3.48-1.fc44` parity with `r4.3/current` + `security-testing` was verified in live `sys-net` on 2 December 2026 before AWS host SSH went offline); test it on a throwaway ProxyVM with a real VPN interface, upstream and client traffic, physical/group-0 boundaries, local and remote resolvers, DNS helper idempotence, NM hotplug, and full before/after packet capture (live post-fix `iifgroup 1` verification on Qubes OS 4.3.2 is recorded in [Trace 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt)). A direct Fable review is still incomplete; an earlier hostile review rejected the broad v1 DNS/forwarding change and a later review accepted the two-line source-bound candidate **only at its stated scope**. Do not turn that limited review into an official QSB or a ready-to-merge PR.

**Verified standalone `iifgroup 1` forward-chain patches (`main` & `release4.3`, preserving `group 0` containers/hotspots and virtual-DNS rules):** [`11320-qubes-core-agent-linux-nft-uplink-forward-main.patch`](../../patches/verified/core-python/11320-qubes-core-agent-linux-nft-uplink-forward-main.patch) and [`r43`](../../patches/verified/core-python/11320-qubes-core-agent-linux-nft-uplink-forward-r43.patch) ([index & netns logs](../../patches/verified/core-python/README.md)).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A2 (memory-safe Python 3, fixed-argv scripts, & declarative kernel `nf_tables` virtual registers — structurally `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: firewall, `conntrack`, IPv6 RDNSS, and VPN kill-switch bugs can let unwanted network packets through when unpatched, but they never execute attacker code or control `RIP`. `py_ast_boundary_check.py --assert-clean` on `qubesagent/firewall.py` and `qubes-setup-dnat-to-ns` confirms **`0` `ctypes`/`eval`/`exec` and `0` `shell=True` calls** (`nft` receives rules strictly over `stdin` with `shell=False`, and `conntrack` receives discrete argument arrays). Isolated-namespace `nft --debug=netlink -c` verification against Linux 6.18 `nft_do_chain()` proves all emitted rules write solely to virtual registers `NFT_REG_VERDICT` and `NFT_REG_1..4` with bounded `NF_ACCEPT`/`NF_DROP`/`NFT_JUMP` verdicts (`43/43` tests pass with `0` shell executions and `PC_CONTROLLED = 0`).
- **Proof artifacts & recorded trace:** [`lane-14-firewall-nft-vpn.md`](../../verification/pc-control-proofs/proofs/lane-14-firewall-nft-vpn.md) (JSON verdict: [`lane-14-firewall-nft-vpn.json`](../../verification/pc-control-proofs/verdicts/lane-14-firewall-nft-vpn.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py
  ```


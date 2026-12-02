# Missing `iifgroup 2` check in `qubes-ipv4.nft` / `qubes-ipv6.nft` lets an upstream NetVM inject NAT-masqueraded packets into a downstream VPN ProxyVM tunnel

> **PATCH 05 WITHDRAWN (2 December 2026):** The formerly linked combined NetVM/firewall patch is **not a safe fix**: its broad forwarding policy risks container/hotspot regressions and its virtual-DNS no-resolver branch narrows existing DROP rules. Live pre-fix effects and manually installed countermeasures remain observed, but this patch was **not** installed for those traces. [Withdrawal details](../../patches/WITHDRAWN.md).

> **Deployment scope:** `sys-vpn` is **user-provided**, not shipped as a stock Qubes VM. The live lab observed three upstream packets entering a dummy tunnel interface, then zero after a **manually installed** drop rule; this does **not** establish an end-to-end VPN IP/DNS leak or demonstrate that the linked source patch was installed in a live NetVM. Test legitimate client forwarding and the user's actual VPN configuration before claiming a verified fix. See [per-issue triage](../../verification/maintainer-triage/README.md).

Because Qubes' nftables `forward`, `postrouting`, and `dnat-dns` rules fail to restrict forwarded traffic to downstream `vif*` interfaces (`iifgroup 2`), a compromised upstream NetVM (`sys-net` or `sys-firewall`) can route arbitrary new packets through a downstream VPN ProxyVM's `eth0` directly into its private VPN tunnel (`wg0`/`tun0`) — NAT-masqueraded as the VPN ProxyVM itself — and a LAN/Wi-Fi peer adjacent to `sys-net` can relay traffic through `sys-net`.

| | |
|---|---|
| **Finding ID** | `H12-04` |
| **Severity** | **MEDIUM** |
| **Packages / Versions tested** | `qubes-core-agent-4.3.48-1.fc44.x86_64`, `qubes-core-agent-networking-4.3.48-1.fc44.noarch`, `nftables 1.1.6`, `kernel-6.18.64-1.qubes.fc41` on live Qubes OS 4.3.2 (`latest + security-testing`); upstream `qubes-core-agent-linux` (`573c5c057134`) |
| **Threat-model placement** | **Inside the Qubes threat model (QSB candidate)** — regression from legacy `iptables` (`:FORWARD DROP` + `-A FORWARD -i vif+ -j ACCEPT`) that breaks upstream-NetVM-compromise containment for downstream VPN ProxyVMs (`provides_network=True`, common official Qubes architecture). |
| **Proof method** | **Live end-to-end on Qubes OS 4.3.2** ([Trace 13](../../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt)): upstream `sys-net` routed `10.200.0.2/32` via `sys-firewall` (`10.138.38.122`) and sent 3 ICMP packets; stock `sys-firewall` forwarded and NAT-masqueraded **`3 packets / 252 bytes`** onto `wg_test0` (`saddr 10.200.0.1`) before mitigation, dropping to **`0 packets / 0 bytes`** after enforcing `iifgroup != 2 ct state new drop`. Additionally verified in real Linux kernel `ip netns` with strict `rp_filter=1` ([`verify_netfilter_invariants.py`](../../reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py)): both upstream->VPN UDP (`1 -> 0` packets) and upstream->`10.139.1.1:53` `dnat-dns`->VPN (`1 -> 0` packets) dropped to zero post-fix while legitimate downstream AppVM->VPN traffic remained working (`rc=0`). |
| **Independent reviewers** | Hunter [`h12-net-fw-whonix`](../../verification/adversarial-review/third-pass/h12-net-fw-whonix-result.json) -> Opposite-family verifier [`v12-net-fw-whonix`](../../verification/adversarial-review/third-pass/v12-net-fw-whonix-verdict.json) (`CONFIRMED_QSB`, `MEDIUM`) |
| **Reproducer** | [`reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py`](../../reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py) (`test_c3_upstream_forward`) |
| **Trace** | [`13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt`](../../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt) ([`.cast`](../../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.cast)) |
| **Verified patch** | [WITHDRAWN patch 05 — DO NOT APPLY](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch) ([`verification.log`](../../patches/third-pass/verification.log)) |
| **Master ledger** | [`08-third-pass-deep-hunt-ledger.md`](../../verification/adversarial-review/08-third-pass-deep-hunt-ledger.md) |

> **BROAD RULE WARNING:** The lab's temporary `iifgroup != 2 ct state new drop` blocked its dummy-tunnel test but also blocks permitted group-0 container/hotspot forwarding. Upstream deliberately uses `forward { policy accept; }` to support such local interfaces; physical NICs in `sys-net` are group 0, while a Qubes-managed Xen uplink configured by `setup-ip` is group 1. Do **not** deploy the old copy-paste script or the withdrawn `policy drop` patch as a universal fix.

## How a Qubes OS user is affected

A core reason Qubes OS separates `sys-net`, `sys-firewall`, and downstream VPN ProxyVMs (`sys-vpn`) into distinct qubes is so that a compromised `sys-net` or `sys-firewall` cannot break into a downstream VPN enclave or impersonate traffic originating from inside the VPN.

Because the stock `qubes-ipv4.nft` and `qubes-ipv6.nft` forward chains default to `policy accept` and check only `oifgroup 2 drop` (never `iifgroup 2`), and `qubes-firewall`'s forward chain explicitly accepts `meta iifname != "vif*"`:

1. **Upstream NetVM -> VPN ProxyVM tunnel injection:** A compromised `sys-net` or `sys-firewall` can add a route toward any IP routed through a downstream VPN ProxyVM's `wg0`/`tun0` interface (internal corporate VPN hosts, VPN-side DNS, or public internet destinations) and send packets to the ProxyVM's `eth0` interface. Even standard VPN leak-guard scripts only block egress on `oif eth0` and do not filter `iif eth0 -> oif wg0/tun0`. The ProxyVM forwards those packets straight into the tunnel and NAT-masquerades them with the ProxyVM's own VPN IP address. (Live `sys-net` and `sys-firewall` also run with `net.ipv4.conf.eth0.rp_filter=2`, loose mode, and even strict `rp_filter=1` passes when the source IP is the upstream NetVM's own gateway IP.)
2. **Upstream / LAN -> `sys-net` forwarding & DNS DNAT:** On default `sys-net` (`ip_forward=1`), `dnat-dns` rules in `qubes-setup-dnat-to-ns` also omit `iifgroup 2`, so a same-subnet Wi-Fi/LAN peer directing frames to `sys-net`'s MAC address can have packets (including `10.139.1.1:53` DNS queries) forwarded and NAT-masqueraded under `sys-net`'s address.
3. **What is NOT affected:**
   - **Downstream AppVMs behind a ProxyVM** remain protected against direct upstream-to-AppVM forwarding because all `vif*` interfaces are in group `2` and `oifgroup 2 counter drop` blocks forwarding toward them.
   - **`sys-whonix` is NOT affected** because `whonix-gateway-firewall` sets `net.ipv4.ip_forward=0` and enforces `table inet filter forward { policy drop; reject }`.

## Am I affected?

Run this read-only check inside `sys-firewall` or any VPN ProxyVM (and `sys-net`):

```bash
# Inside sys-firewall, sys-vpn, or sys-net (as root):
rpm -q qubes-core-agent-networking
nft list chain ip qubes forward
nft list chain ip qubes dnat-dns
```

These output lines show the intentionally permissive base forwarding design, not that every machine is vulnerable. Also check `ip -d link show eth0` on a Qubes-managed ProxyVM to confirm `group 1`; physical `sys-net` NICs and container bridges normally remain group 0. [Trace 13](../../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt) only exercised `sys-net` → `sys-firewall` with a dummy tunnel.

## Reproducer & Verification

### 1. Live Qubes OS 4.3.2 verification (`Trace 13`)

From [`13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt`](../../traces/13-live-nftables-forward-missing-iifgroup2-vpn-injection.txt) on live Qubes OS 4.3.2 (`qubes-core-agent-4.3.48-1.fc44`, `nftables 1.1.6`):

```text
# Stock forward & postrouting chains on live sys-firewall (10.138.38.122):
$ qvm-run -p -u root sys-firewall 'nft list chain ip qubes forward; nft list chain ip qubes postrouting'
table ip qubes {
	chain forward {
		type filter hook forward priority filter; policy accept;
		jump custom-forward
		ct state invalid counter packets 0 bytes 0 drop
		ct state established,related accept
		oifgroup 2 counter packets 0 bytes 0 drop
	}
}
table ip qubes {
	chain postrouting {
		type nat hook postrouting priority srcnat; policy accept;
		oifgroup 2 accept
		oif "lo" accept
		masquerade
	}
}

# Create a dummy tunnel wg_test0 (10.200.0.1/24, group 1) on sys-firewall and an egress counter:
$ qvm-run -p -u root sys-firewall 'ip link add wg_test0 type dummy && ip addr add 10.200.0.1/24 dev wg_test0 && ip link set wg_test0 up && ip neigh replace 10.200.0.2 lladdr 02:00:00:00:00:02 dev wg_test0 nud permanent'
$ qvm-run -p -u root sys-firewall 'nft add chain ip qubes trace_out { type filter hook postrouting priority srcnat + 10\; policy accept\; } && nft add rule ip qubes trace_out oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter'

# BEFORE mitigation: upstream sys-net routes 10.200.0.2/32 via sys-firewall and sends 3 packets:
$ qvm-run -p -u root sys-net 'ip route replace 10.200.0.2/32 via 10.138.38.122 && ping -c 3 -W 1 -n 10.200.0.2 || true'
$ qvm-run -p -u root sys-firewall 'nft list chain ip qubes trace_out'
		oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter packets 3 bytes 252

# AFTER mitigation: enforce iifgroup 2 on new forwarded traffic, reset counter, and re-send:
$ qvm-run -p -u root sys-firewall 'nft insert rule ip qubes forward iifgroup != 2 ct state new counter drop && ...'
$ qvm-run -p -u root sys-net 'ping -c 3 -W 1 -n 10.200.0.2 || true'
$ qvm-run -p -u root sys-firewall 'nft list chain ip qubes trace_out'
		oifname "wg_test0" ip saddr 10.200.0.1 ip daddr 10.200.0.2 counter packets 0 bytes 0
```

### 2. Kernel `ip netns` & patch verification

Run [`verify_netfilter_invariants.py`](../../reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py) on a Linux host with `sudo`:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 \
  reproducers/H12-01-to-04-firewall-nftables/verify_netfilter_invariants.py
```

Verified output (strict `rp_filter=1`):

```text
=== NETNS VERIFICATION C3: Upstream eth0 -> VPN/LAN Forward & Masquerade ===
[UNPATCHED]
  upstream->VPN masqueraded: packets 1 bytes 33
  upstream->dnat-dns->VPN masqueraded: packets 1 bytes 36
  legitimate downstream AppVM->VPN ping rc: 0
[PATCHED]
  upstream->VPN masqueraded: packets 0 bytes 0
  upstream->dnat-dns->VPN masqueraded: packets 0 bytes 0
  legitimate downstream AppVM->VPN ping rc: 0
```

Verified patch results in [`verification.log`](../../patches/third-pass/verification.log) for [WITHDRAWN patch 05 — DO NOT APPLY](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch) (`git apply --check` / `git am` clean against `573c5c057134`):
- `nft -c -f` syntax checks: **PASS** (`qubes-ipv4.nft`, `qubes-ipv6.nft`, `dnat-dns` with `iifgroup 2`)
- `test_h12_04_nft_forward_policy_drop_and_iifgroup2`: **PRE-FIX FAIL (`rc=1`) -> POST-FIX PASS (`rc=0`)**
- Kernel `netns` E2E: **PRE-FIX `upstream_vpn_leaked=1, upstream_dnat_leaked=1` -> POST-FIX `0 / 0`, `legit_appvm_ping_rc=0`**

## Workaround status — do not copy the broad lab rule

**No universal safe zero-rebuild workaround has been verified for stock Qubes, VPN ProxyVMs, container bridges and hotspots together.** The lab used an ephemeral `iifgroup != 2 ct state new drop` to show that *its particular* upstream flow could be blocked; this broad rule can break intentionally supported group-0 forwarding and is **not** a recommended `/rw/config/qubes-firewall-user-script`. The original combined source patch 05 is [WITHDRAWN](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch). A narrow `iifgroup 1`-only candidate has passed real packet tests in an isolated host network namespace, **not** a patched Qubes VM. Before deploying a site-specific rule, verify interface groups and capture both zero undesired packets and successful legitimate VPN/container/DNS traffic.

## Technical Details

### Upstream locations

- `qubes-core-agent-linux/network/qubes-ipv4.nft:3-8, 22-28` (`chain forward` sets `policy accept;` with only `oifgroup 2 counter drop`; `chain postrouting` applies blanket `masquerade`)
- `qubes-core-agent-linux/network/qubes-ipv6.nft:3-8, 28-34` (same missing `iifgroup 2` in IPv6 `chain forward`)
- `qubes-core-agent-linux/network/qubes-setup-dnat-to-ns:118-129` (`dnat-dns` rules for `10.139.1.1`/`10.139.1.2` port 53 omit `iifgroup 2`)
- `qubes-core-agent-linux/qubesagent/firewall.py:658-664` (`table ip/ip6 qubes-firewall` `chain forward` has `meta iifname != "vif*" accept`)
- `qubes-core-agent-linux/network/iptables:26, 39-41` (legacy iptables reference: `:FORWARD DROP`, `-A FORWARD -i vif+ -o vif+ -j DROP`, `-A FORWARD -i vif+ -j ACCEPT`, `-A FORWARD -j DROP`)

### Root cause

During the migration from legacy `iptables` to `nftables`, forwarding rules were split between `table ip/ip6 qubes` (base networking) and `table ip/ip6 qubes-firewall` (per-qube rules). Legacy `network/iptables` enforced `:FORWARD DROP` and accepted only `-i vif+` (while dropping `-i vif+ -o vif+`). In `nftables`, `qubes-firewall` explicitly accepted `meta iifname != "vif*"` on the assumption that `table ip/ip6 qubes` would drop non-`vif*` ingress, while `qubes-ipv4.nft` and `qubes-ipv6.nft` left `chain forward` on `policy accept` and only dropped `oifgroup 2`. As a result, any NEW packet entering on `eth0` or `wlan0` (`iifgroup != 2`) and routing out any non-`vif*` interface (`wg0`, `tun0`, or another NIC) is accepted by both chains and masqueraded by `postrouting`.

### Fix status

The old [patch 05 is WITHDRAWN — DO NOT APPLY](../../patches/third-pass/05-qubes-core-agent-linux-firewall-and-nftables.patch). Its broad `policy drop` + `iifgroup 2 accept` reverts intentional container/hotspot forwarding, and its DNS drop changes narrow an existing rule. The real live result is the temporary manual-rule **3 → 0 dummy-tunnel packet counter**, not a verified Qubes source fix or all-VPN leak proof. A split Xen-uplink `iifgroup 1` proposal is under review with host-kernel netns tests; it does not cover physical `sys-net` group-0 NICs, IPv6-only uplinks left in group 0, or a complete VPN traffic policy.

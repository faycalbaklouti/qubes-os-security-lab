# Security Audit Findings: Q44-G-0145

## LEAD Q44-G-0145-01 | qubes-core-agent-linux/network/qubes-ipv4.nft:26 | Unconditional `ct state related` accept before `oifgroup 2` drop lets forged ICMP/ICMPv6 errors bypass inter-qube isolation and `qubes-firewall`

- **Trust boundary & call chain:**
  - `AppVM -> peer AppVM` across `sys-firewall` or `sys-net` (bypassing Qubes inter-qube network isolation and per-qube `qubes-firewall` drop policy).
  - `Firewalled AppVM -> arbitrary blocked external IP` across `sys-firewall` -> `sys-net` (bypassing per-qube `qubes-firewall` allow-list / outbound restrictions).
  - `Compromised upstream NetVM (sys-net) -> firewalled downstream AppVM` across `sys-firewall` (bypassing `oifgroup 2` drop).
  - Call chain:
    - `qubes-core-agent-linux/vm-systemd/qubes-iptables.service:10` -> `qubes-core-agent-linux/network/qubes-iptables:59,46` loads `qubes-core-agent-linux/network/qubes-ipv4.nft:1-34` and `qubes-core-agent-linux/network/qubes-ipv6.nft:1-40` into every Qubes VM before `network-pre.target`.
    - `qubes-core-agent-linux/network/vif-route-qubes:224-233` adds each downstream qube's `vif` to interface group 2 and adds `(vif, addr)` to `qubes-antispoof.nft` `@allowed`.
    - `qubes-core-agent-linux/qubesagent/firewall.py:658-664` (`NftablesWorker.init`, outside this chunk) installs `table ip/ip6 qubes-firewall chain forward` with `ct state established,related accept` ahead of `jump qubes-forward`.
    - On packet ingress in `sys-firewall` / `sys-net`: `qubes-antispoof.nft` (`prerouting`, raw -300) -> Linux `nf_conntrack` (`prerouting`, -200; `icmp_error_message()` / `icmpv6_error_message()`) -> `nf_nat` (`prerouting`, -100) -> routing -> `qubes-ipv4.nft:22-28` / `qubes-ipv6.nft:28-34` (`forward`, 0) & `qubesagent/firewall.py:658-664` (`forward`, 0) -> `qubes-ipv4.nft:3-8` / `qubes-ipv6.nft:3-8` (`postrouting`, 100).

- **Attacker control, vulnerable code, and mechanism:**
  - Vulnerable rules in `qubes-core-agent-linux/network/qubes-ipv4.nft:22-28`:
    ```nft
       chain forward {
          type filter hook forward priority filter; policy accept;
          jump custom-forward
          ct state invalid counter drop
          ct state related,established accept
          oifgroup 2 counter drop
       }
    ```
  - Identical vulnerable rules in `qubes-core-agent-linux/network/qubes-ipv6.nft:28-34`:
    ```nft
       chain forward {
          type filter hook forward priority filter; policy accept;
          jump custom-forward
          ct state invalid counter drop
          ct state related,established accept
          oifgroup 2 counter drop
       }
    ```
  - Companion rule in `qubes-core-agent-linux/network/qubes-ipv4.nft:16` (`iifgroup 2 meta l4proto icmp accept`) and `qubes-core-agent-linux/network/qubes-ipv6.nft:21,10-14` (`iifgroup 2 goto _icmpv6`, accepting ICMPv6 Echo to the NetVM gateway) allow any downstream qube—even one locked down with `qvm-firewall <vm> set policy drop` and zero allowed rules—to create an un-NAT'd (`IPS_NAT_MASK == 0`) conntrack entry with `sys-firewall`.
  - In Linux `net/netfilter/nf_conntrack_proto_icmp.c` (`icmp_error_message()`) and `nf_conntrack_proto_icmpv6.c` (`icmpv6_error_message()`), an incoming ICMP error (types 3, 4, 5, 11, 12) or ICMPv6 error (types 1–4, `< 128`) is matched against the conntrack table using **only** the inverted tuple parsed from the embedded inner IP+L4 header. Neither function checks that the outer IP `saddr` or `daddr` corresponds to the matched conntrack entry. Once matched, the packet receives `IP_CT_RELATED` (if the embedded packet matches the ORIGINAL direction) or `IP_CT_RELATED_REPLY` (if it matches the REPLY direction).
  - Because `qubes-ipv4.nft:26`, `qubes-ipv6.nft:32`, and `qubesagent/firewall.py:661` all accept `ct state related,established` **before** `oifgroup 2 counter drop` and before `jump qubes-forward`, three bypasses arise:
    1. **Inter-qube isolation bypass (`AppVM A -> AppVM B`, zero firewall rules needed):** Compromised AppVM A (`10.137.0.10`) pings `sys-firewall` (`10.137.0.5`), creating an un-NAT'd conntrack entry (`IPS_NAT_MASK == 0`). AppVM A then sends an ICMP Destination Unreachable or Time Exceeded packet with `outer_saddr = 10.137.0.10` (passes `qubes-antispoof.nft` `@allowed`), `outer_daddr = 10.137.0.11` (peer AppVM B), embedding its own ping header (`10.137.0.10 -> 10.137.0.5`) plus up to ~1444 bytes of arbitrary payload. `sys-firewall` marks it `IP_CT_RELATED_REPLY`, skips `nf_nat` rewriting (`IPS_NAT_MASK == 0`), accepts it at `qubes-ipv4.nft:26` and `qubesagent/firewall.py:661` ahead of `oifgroup 2 counter drop` and `jump qubes-forward`, and delivers it straight onto `vifB.0` (AppVM B). Two colluding/compromised qubes (e.g., a strictly firewalled qube exfiltrating data to an internet-connected qube on the same `sys-firewall`) gain a bidirectional high-bandwidth channel via `AF_PACKET` (or via AppVM B's own `input` chain if both share a known tuple). If AppVM A knows or guesses an active flow tuple of an **uncompromised** peer AppVM B, AppVM A can also inject forged ICMP Fragmentation Needed (PMTU downgrade/blackhole) or Destination Unreachable errors directly into AppVM B's kernel network stack. The same bypass holds for IPv6 via `qubes-ipv6.nft:32-33` when `ipv6` is enabled.
    2. **Outbound `qubes-firewall` bypass (`Firewalled AppVM A -> arbitrary blocked internet IP`):** When AppVM A has restrictive `qvm-firewall` rules (`policy drop`) with at least one allowed non-DNS external destination (e.g., `example.com:443`), sending a single packet creates masqueraded conntrack entries in `sys-firewall` and `sys-net` with `IPS_SRC_NAT` set and `IPS_DST_NAT == 0`. AppVM A then sends an ICMP error with `outer_saddr = AppVM A`, `outer_daddr = <any blocked internet IP>`, embedding the inverted ORIGINAL tuple (`inner_src = example.com:443, inner_dst = AppVM A:sport`) plus arbitrary payload. Both `sys-firewall` and `sys-net` classify it as `IP_CT_RELATED` (`dir = ORIGINAL`); PREROUTING NAT checks `IPS_DST_NAT` (false) and leaves `outer_daddr` unchanged; `forward` accepts `ct state related` and skips `jump qubes-forward`; POSTROUTING NAT (`IPS_SRC_NAT` true) masquerades `outer_saddr` to `sys-firewall` and then to `sys-net`'s WAN IP while preserving `outer_daddr = <blocked IP>`. The remote blocked server receives `<sys-net WAN IP>:<wan_sport>` in the embedded inner header and can send `IP_CT_RELATED_REPLY` ICMP errors carrying arbitrary C2 data back through `sys-net` and `sys-firewall` into AppVM A's `input` chain.
    3. **Upstream-to-firewalled-downstream bypass (`Compromised sys-net -> firewalled AppVM B`):** Whenever `sys-firewall` originates any local un-NAT'd outbound flow through `sys-net` (e.g., `qubes-firewall` `resolve_dns()` or `qubes-updates-proxy`), compromised `sys-net` can send ICMP/ICMPv6 errors with `outer_saddr = sys-net` (not in `@downstream`) and `outer_daddr = AppVM B` embedding `sys-firewall`'s local tuple; `sys-firewall` marks them `IP_CT_RELATED_REPLY`, does not rewrite `outer_daddr` (`IPS_NAT_MASK == 0`), and forwards them across `oifgroup 2` to `vifB.0` even if AppVM B has `policy drop`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - **Path 1 (Inter-qube bypass):** Default Qubes OS 4.3/4.4 topology (`AppVM A` and `AppVM B` sharing `sys-firewall` or `sys-net`). No non-default settings required; works even when both qubes have `qvm-firewall policy drop`. (For IPv6, requires the opt-in `ipv6` feature.)
  - **Path 2 (Outbound firewall bypass):** Default Qubes OS 4.3/4.4 with `qubes-firewall` configured to allow at least one non-DNS external IP/port (standard "Limit outgoing connections" usage).
  - **Path 3 (Upstream -> downstream):** Default Qubes OS 4.3/4.4 with compromised `sys-net` and any local outbound connection from `sys-firewall`.
  - **Unverified assumptions (source-only review):** Kernel conntrack/NAT exact behavior on Qubes OS 4.3/4.4 kernels (`6.12`/`6.18`) has been derived from upstream Linux `nf_conntrack_proto_icmp.c`, `nf_conntrack_proto_icmpv6.c`, and `nf_nat_proto.c` logic and has not been executed live in this source-only session; specifically, verification should confirm that no Qubes kernel patch or sysctl restricts `icmp_error_message()` outer address matching or alters `nf_nat_icmp_reply_translation()` when `IPS_DST_NAT == 0` / `IPS_SRC_NAT == 1` (and verify whether `flowtable qubes-accel` offloading affects Path 2 on established flows vs initial un-offloaded packets).

- **Decisive observation for verification test:**
  - In a two-AppVM + `sys-firewall` + `sys-net` testbed (with both AppVMs set to `qvm-firewall policy drop`):
    1. From AppVM A, send one ICMP Echo Request to `sys-firewall` gateway IP, then send an ICMP Type 3 Code 3 packet with `outer_daddr = AppVM B` embedding the `AppVM A -> sys-firewall` Echo Request header and a marker payload. Observe whether the packet counter on `vifB.0` / `tcpdump -i eth0` inside AppVM B receives the marker payload (and zero hits on `oifgroup 2 counter drop`).
    2. With AppVM A allowed only one external IP `E` (and blocked from test receiver `R`), initiate one UDP/TCP packet to `E`, then send an ICMP Type 3 Code 3 packet with `outer_daddr = R` embedding `(src=E, dst=AppVM A)` plus marker payload. Observe whether `R` receives the marker payload from `sys-net`'s WAN IP, and whether a matching reply ICMP error from `R` reaches AppVM A.
    3. Repeat (1) for IPv6 with `ipv6` feature enabled using ICMPv6 Echo + ICMPv6 Type 1 Code 4.

- **Duplicate check:**
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (advisories, audits, proofs, `docs/submissions.md`) for `icmp_error_message`, `ct state related`, `oifgroup 2`, and inter-VM ICMP forwarding. **New** — not previously reported in QSBs or the audit tracker. (Note: `QubesOS/qubes-issues#11321` / `qubes-core-agent-linux#704` covered stale *established* flows surviving runtime firewall tightening, not forged `RELATED` ICMP/ICMPv6 errors bypassing `oifgroup 2` or `qubes-firewall`.)

- **Comparison with `r43`:**
  - `qubes-core-agent-linux/network/qubes-ipv4.nft` and `qubes-core-agent-linux/network/qubes-ipv6.nft` are byte-identical in `r43` and `r44` — **both trees are equally vulnerable**.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-agent-linux/network/qubes-ipv4.nft:<nft-ruleset>` and `qubesidx.py query --tree r44 "ct state related established accept forward oifgroup 2 drop"` checked top hits:
    - `qubes-core-agent-linux/network/qubes-ipv6.nft:<nft-ruleset>:1-40` — **vulnerable sibling** (exact same `ct state related,established accept` before `oifgroup 2 counter drop` at lines 32-33).
    - `qubes-core-agent-linux/qubesagent/firewall.py:NftablesWorker.init:650-680` — **co-vulnerable cross-file component** (line 661 `ct state established,related accept` ahead of `jump qubes-forward`, which allows Path 1, Path 2, and Path 3 to bypass per-VM firewall chains too).
    - `qubes-core-agent-linux/network/qubes-ipv6-disabled.nft:<nft-ruleset>:1-13` — clean (`forward` is `policy drop` with no `related` accept).
    - `qubes-core-agent-linux/network/qubes-antispoof.nft:<nft-ruleset>:1-42` — clean (runs at `raw` before conntrack; enforces source IP ownership only).
    - `qubes-core-agent-linux/network/vif-qubes-nat.sh:<script-main>:5-96` — clean for this pattern (stateless `netdev` ingress NAT, no `ct state related`).
    - `qubes-vmm-xen-stubdom-linux/rootfs/qemu-ifup:<script-main>:3-7` — clean (bridge bringup only).

- **Confidence:** `high` — the nftables rule ordering in `qubes-ipv4.nft:26-27`, `qubes-ipv6.nft:32-33`, and `qubesagent/firewall.py:661` is unambiguous in source, `qubes-ipv4.nft:16` guarantees every downstream qube an un-NAT'd conntrack entry with `sys-firewall` even under `policy drop`, and Linux `nf_conntrack`'s `icmp_error_message()` / `icmpv6_error_message()` omitting outer IP validation is standard upstream kernel behavior (still requiring a live/netns test to confirm on Qubes's shipped kernel).

---

## LEAD Q44-G-0145-02 | qubes-core-agent-linux/network/qubes-iptables:38 | Stale `ip6tables` check prevents `qubes-ipv6-disabled.nft` from ever loading on default IPv6-disabled qubes

- **Trust boundary & call chain:**
  - `Compromised upstream NetVM (sys-net / sys-firewall) -> downstream IPv6-disabled qube (sys-firewall / AppVM)`.
  - Call chain: `qubes-core-agent-linux/vm-systemd/qubes-iptables.service:10` -> `qubes-core-agent-linux/network/qubes-iptables:59` (`start ipv4 && start ipv6`) -> `qubes-core-agent-linux/network/qubes-iptables:29-55` (`start`) -> `nft -f /etc/qubes/qubes-ipv6.nft`.

- **Attacker control, vulnerable code, and mechanism:**
  - Vulnerable code in `qubes-core-agent-linux/network/qubes-iptables:29-46,57-60`:
    ```bash
    start () {
        ipt=$1
        IPTABLES_DATA=$IPTABLES_DATA_DIR/qubes-${ipt}.nft
        ipv6_enabled=
        if qubesdb-read /qubes-ip6 >/dev/null 2>&1 || \
            qubesdb-read /qubes-netvm-gateway6 >/dev/null 2>&1; then
            ipv6_enabled=true
        fi
        # if IPv6 is disabled, load alternative rules file
        if [ "$ipt" = "ip6tables" ] && [ -z "$ipv6_enabled" ]; then
            IPTABLES_DATA=$IPTABLES_DATA_DIR/qubes-${ipt}-disabled.nft
        fi
    ...
    case "$1" in
        start)
    	start ipv4 && start ipv6
    ```
  - Line 59 passes `ipv6` as `$1`, but line 38 compares `$ipt` against the legacy string `"ip6tables"`. That condition is always false, so `/etc/qubes/qubes-ipv6-disabled.nft` (which sets `policy drop` on both IPv6 `input` and `forward` and accepts only `iif lo`) is never loaded.
  - Instead, every default Qubes VM (where the `ipv6` feature is off and neither `/qubes-ip6` nor `/qubes-netvm-gateway6` exists) loads `qubes-ipv6.nft`, which sets `chain forward` to `policy accept` and accepts all upstream `ipv6-icmp` (`qubes-ipv6.nft:24`) and link-local DHCPv6 UDP/546 (`qubes-ipv6.nft:23`) on `eth0`.
  - Because `setup-ip` does not apply `81-qubes.conf.optional` (`accept_ra=0`) to `eth0` and IPv6 forwarding is 0 on IPv6-disabled qubes, a compromised upstream NetVM (e.g. `sys-net`) can send IPv6 Router Advertisements on the link to `sys-firewall` or an AppVM, causing the IPv6-disabled victim to configure a global IPv6 address and IPv6 default route via SLAAC (and accept ICMPv6/DHCPv6 input).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Present on **every** default Qubes OS 4.3/4.4 VM (`ipv6` feature disabled by default).
  - Downstream qubes connected to `sys-firewall` remain protected from IPv6 forwarding by `ip6/conf/all/forwarding = 0` and `qubes-antispoof.nft` (empty IPv6 `@allowed`), so this primarily affects the IPv6-disabled qube's own host network stack (`input` / SLAAC address & route injection from its upstream NetVM).

- **Decisive observation for verification test:**
  - On any default IPv6-disabled qube (`sys-firewall` or AppVM), run `nft list tables` and send an IPv6 Router Advertisement from its upstream NetVM: observe `table ip6 qubes` loaded (no `table ip6 qbs-filter`) and the victim acquiring a global IPv6 address and default IPv6 route from the RA.

- **Duplicate check:**
  - **Already reported and tracked:** `ADV:49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix` (section 3), `QubesOS/qubes-issues#11375`, and open PR `QubesOS/qubes-core-agent-linux#710` (with live proof in `ref/tracker/proofs/QubesOS__qubes-core-agent-linux__710/README.md`).

- **Comparison with `r43`:**
  - `qubes-core-agent-linux/network/qubes-iptables` is byte-identical in `r43` and `r44` — both trees have the defect.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-agent-linux/network/qubes-iptables:start` and `qubesidx.py query --tree r44 "ip6tables disabled ipv6 nft firewall load"` checked top hits (`qubes-iptables:<script-main>`, `vm-init.d/qubes-firewall:start`, `qubesagent/firewall.py:NftablesWorker.init`, `qubes-ipv6-disabled.nft`, `qubes-ipv6.nft`, `qubes-antispoof.nft`). No other file repeats the stale `"ip6tables"` filename comparison.

- **Confidence:** `high` — deterministic dead-branch string mismatch directly visible in `qubes-iptables:38` vs `:59`, and already confirmed live in tracker proof `#710`.

---

## LEAD Q44-G-0145-03 | qubes-core-agent-linux/network/qubes-ipv4.nft:23 | Open `forward` chain (`policy accept`, only `oifgroup 2` dropped) lets compromised upstream NetVM inject traffic into non-`vif` interfaces

- **Trust boundary & call chain:**
  - `Compromised upstream NetVM (sys-net) -> ProxyVM / user-created VPN qube (tun0/wg0, container bridge, or secondary NIC)` (and `qubes-ipv6.nft:29` for IPv6).
  - Call chain: `qubes-iptables.service` -> `qubes-iptables:59,46` -> `nft -f /etc/qubes/qubes-ipv4.nft` (lines 22-28) and `nft -f /etc/qubes/qubes-ipv6.nft` (lines 28-34); `network-proxy-setup.sh:19,23` enables `ip_forward=1` (and IPv6 forwarding when `gateway6` is set).

- **Attacker control, vulnerable code, and mechanism:**
  - Vulnerable code in `qubes-core-agent-linux/network/qubes-ipv4.nft:22-28` (and identically in `qubes-core-agent-linux/network/qubes-ipv6.nft:28-34`):
    ```nft
       chain forward {
          type filter hook forward priority filter; policy accept;
          jump custom-forward
          ct state invalid counter drop
          ct state related,established accept
          oifgroup 2 counter drop
       }
    ```
  - Because `chain forward` defaults to `policy accept` and drops only `oifgroup 2` (downstream `vif*` interfaces), unsolicited new packets arriving from an upstream NetVM (`iifgroup 1`, `eth0`) or external NIC (`group 0`) that route to any non-`vif` interface (such as a VPN tunnel `wg0`/`tun0`, a secondary NIC, or a container bridge) are accepted by `forward` and masqueraded by `postrouting` (`qubes-ipv4.nft:7`, `qubes-ipv6.nft:7`).
  - Furthermore, because `qubes-setup-dnat-to-ns:127-128` omits `iifgroup 2` on `dnat-dns` rules, an upstream NetVM can also send packets addressed to `10.139.1.1:53` / `10.139.1.2:53` and have them DNAT'd and forwarded to the ProxyVM/VPN qube's upstream DNS resolver inside the tunnel.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires a ProxyVM/NetVM (`ip_forward=1`) that has a non-`vif` egress interface (such as a user-created VPN qube with `wg0`/`tun0`, a second NIC, or a container bridge) without a custom `custom-forward` drop rule for `iifgroup 1`. On stock `sys-firewall` with only `eth0` and `vif*` interfaces, there is no inner tunnel interface to target (though packets to external IPs routed back out `eth0` can hairpin/reflect and be masqueraded as `sys-firewall`).

- **Decisive observation for verification test:**
  - On a ProxyVM with `ip_forward=1` and a non-`vif` egress interface (e.g., `wg0` or dummy interface routing `10.200.0.0/24`), send unsolicited IPv4/IPv6 packets from the upstream NetVM to `10.200.0.2`: observe packets forwarded and masqueraded out the inner interface despite not originating from `iifgroup 2`.

- **Duplicate check:**
  - **Already reported and tracked:** `ADV:03-MEDIUM-user-created-vpn-qube-upstream-forwarding`, `QubesOS/qubes-issues#11320`, and open PR `QubesOS/qubes-core-agent-linux#705` (with live proofs in `ref/tracker/proofs/QubesOS__qubes-core-agent-linux__705/`).

- **Comparison with `r43`:**
  - `qubes-ipv4.nft` and `qubes-ipv6.nft` are byte-identical in `r43` and `r44` — both trees have the defect.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-agent-linux/network/qubes-ipv4.nft:<nft-ruleset>` and `qubesidx.py similar r44:qubes-core-agent-linux/network/qubes-ipv6.nft:<nft-ruleset>` checked all nft rulesets (`qubes-ipv4.nft`, `qubes-ipv6.nft`, `qubes-ipv6-disabled.nft`, `qubes-antispoof.nft`, `qubesagent/firewall.py:NftablesWorker.init`, `qubes-setup-dnat-to-ns:install_firewall_rules`). Both `qubes-ipv4.nft:23` and `qubes-ipv6.nft:29` share the defect (`qubesagent/firewall.py:662` explicitly accepts `meta iifname != "vif*"` in `qubes-firewall`, so it does not restrict upstream `eth0` either).

- **Confidence:** `high` — directly visible in `qubes-ipv4.nft:23` and `qubes-ipv6.nft:29`, already confirmed live in tracker proof `#705` and acknowledged upstream on `#11320`.

---

## LEAD Q44-G-0145-04 | qubes-core-agent-linux/network/qubes-setup-dnat-to-ns:112 | Missing conntrack flush on `dnat-dns` update leaves open downstream DNS flows pinned to stale resolver or bypassing `drop` mode

- **Trust boundary & call chain:**
  - `Downstream AppVM -> NetVM/ProxyVM (sys-net / VPN ProxyVM)` (bypassing updated DNS destination or DNS-disabled `drop` policy after a DNS change); also `Upstream NetVM -> ProxyVM` for missing `iifgroup 2` on `dnat-dns`.
  - Call chain: `qubes-nmhook:8` (on NM `up`/`vpn-up`/`vpn-down`/`dhcp4-change`), `setup-ip:183`, `network-proxy-setup.sh:18`, or `/etc/dhclient.d/qubes-setup-dnat-to-ns.sh` -> `qubes-setup-dnat-to-ns:154` -> `install_firewall_rules()` (lines 84-151).

- **Attacker control, vulnerable code, and mechanism:**
  - Vulnerable code in `qubes-core-agent-linux/network/qubes-setup-dnat-to-ns:112-151`:
    ```python
        if not dns_resolved:
            # User has no IPv4 DNS set in sys-net. Maybe IPv6 only environment.
            # Or maybe user wants to enforce DNS-Over-HTTPS.
            # Drop IPv4 DNS requests to qubesdb_dns addresses.
            for vm_nameserver in qubesdb_dns:
                vm_ns_ = str(vm_nameserver)
                rules += [
                    f"ip daddr {vm_ns_} udp dport 53 drop",
                    f"ip daddr {vm_ns_} tcp dport 53 drop",
                ]
        else:
            for vm_nameserver, dest in zip(qubesdb_dns, cycle(dns_resolved)):
                vm_ns_ = str(vm_nameserver)
                dns_ = str(dest)
                rules += [
                    f"ip daddr {vm_ns_} udp dport 53 dnat to {dns_}",
                    f"ip daddr {vm_ns_} tcp dport 53 dnat to {dns_}",
                ]
    ...
        os.execvp("nft", ("nft", "--", "\n".join(preamble + rules)))
    ```
  - `type nat hook prerouting priority dstnat` rules are evaluated by Linux netfilter **only on the first packet (`IP_CT_NEW`) of a connection**. Because `install_firewall_rules()` replaces `chain dnat-dns` via `os.execvp("nft", ...)` without flushing existing `conntrack` entries for UDP/TCP port 53 to `qubesdb_dns` (`10.139.1.1`, `10.139.1.2`):
    1. A downstream AppVM keeping a single UDP/53 socket active (sending queries within the conntrack timeout) or holding an established TCP/53 stream continues to have its packets DNAT'd to the **previous** upstream DNS server after DNS servers change (e.g., when a VPN connects or resolvers switch), and continues bypassing the `drop` rules even after IPv4 DNS is removed to enforce IPv6-only or DoH.
    2. Additionally, lines 127-128 omit `iifgroup 2`, so packets from non-downstream interfaces (`eth0`) addressed to `10.139.1.1/10.139.1.2:53` also match the DNAT rules (contributing to LEAD Q44-G-0145-03).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Triggered whenever upstream DNS changes or is cleared in a NetVM/VPN ProxyVM while a downstream AppVM keeps a UDP/53 socket (same 4-tuple) or TCP/53 connection open. Standard short-lived stub-resolver queries that open a fresh ephemeral source port per query switch immediately; a compromised downstream qube or persistent forwarding stub deliberately reusing one socket stays on the old resolver indefinitely.

- **Decisive observation for verification test:**
  - From a downstream AppVM, send periodic DNS queries over a single reused UDP socket and an open TCP/53 stream to `10.139.1.1:53`. Switch the NetVM's DNS server (and then clear IPv4 DNS so `dnat-dns` switches to `drop`) and invoke `qubes-setup-dnat-to-ns`: observe that queries on the reused UDP socket and open TCP stream continue arriving at the old upstream DNS server rather than moving to the new server or being dropped.

- **Duplicate check:**
  - **Already reported and tracked:** `ADV:49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix` (section 4), `QubesOS/qubes-issues#11376`, and open PR `QubesOS/qubes-core-agent-linux#711` (with live proof in `ref/tracker/proofs/QubesOS__qubes-core-agent-linux__711/README.md`).

- **Comparison with `r43`:**
  - `qubes-core-agent-linux/network/qubes-setup-dnat-to-ns` is byte-identical in `r43` and `r44` — both trees have the defect.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-agent-linux/network/qubes-setup-dnat-to-ns:install_firewall_rules` and `qubesidx.py query --tree r44 "dnat-dns conntrack flush dns server change"` checked top hits (`qubes-ipv4.nft`, `qubes-ipv6.nft`, `qubesagent/firewall.py:NftablesWorker.prepare_rules`, `FirewallWorker.conntrack_drop`, `vif-route-qubes:conntrack_purge`, `setup-ip:configure_qubes_ns`, `qubes-nmhook`). `vif-route-qubes:215` properly purges conntrack entries on vif attach/detach, and `qubesagent/firewall.py:638-642` attempts conntrack drops on firewall rule changes (with its own separate `#11321` bugs); only `qubes-setup-dnat-to-ns:install_firewall_rules` omits conntrack flushing on NAT updates.

- **Confidence:** `high` — directly observable in `qubes-setup-dnat-to-ns:112-151`, guaranteed by Linux netfilter NAT-on-`IP_CT_NEW`-only semantics, and already confirmed live in tracker proof `#711`.

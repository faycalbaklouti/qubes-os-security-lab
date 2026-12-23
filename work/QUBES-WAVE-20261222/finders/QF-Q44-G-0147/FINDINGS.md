# Security Leads: Q44-G-0147

Chunk: `qubes-core-agent-linux/network/vif-route-qubes:1-267` (`r44`; byte-identical to `r43`).

---

## LEAD Q44-G-0147-01 | qubes-core-agent-linux/network/vif-route-qubes:80 | Unvalidated QubesDB visible-ip/visible-gateway injected into root nftables and ip commands via vif-qubes-nat.sh

### Trust boundary and call chain
- **Trust boundary**: `untrusted backup restored via --paranoid-mode (backup-restore-mgmt DispVM) or delegated admin.vm.feature.Set caller -> NetVM/ProxyVM (sys-firewall, root)`
- **Call chain**:
  1. `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:18` allows `@tag:backup-restore-mgmt` to call `admin.vm.feature.Set *` on `@tag:backup-restore-in-progress` restored qubes (or any delegated admin/GUI domain with `admin.vm.feature.Set` on an AppVM).
  2. `qubes-core-admin/qubes/api/admin.py:1535-1560` (`vm_feature_set`) accepts any printable ASCII string matching `\A[\x20-\x7E]*\Z` and assigns `self.dest.features[self.arg] = value`.
  3. `qubes-core-admin/qubes/features.py:70-85` fires `"domain-feature-pre-set:" + key`, so the IPv4 validators in `qubes-core-admin/qubes/vm/mix/net.py:686-700` (registered under dead event names `"feature-pre-set:net.fake-ip"` and `"feature-pre-set:net.fake-gateway"`) never execute.
  4. When the restored/target AppVM spawns or attaches to `sys-firewall`, `qubes-core-admin/qubes/vm/mix/net.py:767,448` calls `set_mapped_ip_info_for_vm()` (`net.py:523-541`), writing unvalidated `vm.visible_ip` and `vm.visible_gateway` into `sys-firewall`'s QubesDB at `/mapped-ip/<vm.ip>/visible-ip` and `/mapped-ip/<vm.ip>/visible-gateway`.
  5. `qubes-core-agent-linux/network/vif-route-qubes:80-81` reads both values into `appvm_gw_ip` and `appvm_ip` without validation, and lines `162-165` source `qubes-core-agent-linux/network/vif-qubes-nat.sh`.
  6. `vif-qubes-nat.sh:73-91` interpolates `$appvm_ip` unquoted and unescaped into an inline `nft` ruleset string (`netns nft "..."`) and passes `$appvm_ip` / `$appvm_gw_ip` without `--` to `ip neighbour add` / `ip addr add`, all running as root in `sys-firewall`'s mount namespace (only the network namespace is switched by `ip netns exec`).

### Attacker-controlled input, vulnerable code, and defect
The attacker controls the printable ASCII contents of `net.fake-ip` and `net.fake-gateway` (and thus `appvm_ip` and `appvm_gw_ip`).

Vulnerable code in `qubes-core-agent-linux/network/vif-route-qubes:80-81` and `162-165`:
```bash
    # IPs as seen by the VM - if other than $netvm_ip
    appvm_gw_ip="$(qubesdb-read "/mapped-ip/$ip4/visible-gateway" 2>/dev/null || :)"
    appvm_ip="$(qubesdb-read "/mapped-ip/$ip4/visible-ip" 2>/dev/null || :)"
```
```bash
if [ -n "$appvm_ip" ] && [ -n "$appvm_gw_ip" ] && [ "$appvm_ip" != "$netvm_ip" ]; then
    # shellcheck source=network/vif-qubes-nat.sh
    . "$dir/vif-qubes-nat.sh"
fi
```
And the immediate sink in `qubes-core-agent-linux/network/vif-qubes-nat.sh:73-86`:
```bash
    netns nft "
table netdev antispoof {
    chain antispoof {
        type filter hook ingress device $netns_appvm_if priority filter; policy drop;
        ip saddr $appvm_ip$more_antispoof ip saddr set $netvm_ip fwd to $netns_netvm_if
        arp htype 1 arp ptype ip arp hlen 6 arp plen 4 arp saddr ether $mac arp saddr ip $appvm_ip accept
        counter
    }
    chain reverse {
        type filter hook ingress device $netns_netvm_if priority filter; policy drop;
        ip daddr $netvm_ip ip daddr set $appvm_ip fwd to $netns_appvm_if
        ether type arp accept
        counter
    }
}"
```
Because `vif-route-qubes` performs no IPv4 syntax check on `appvm_ip` or `appvm_gw_ip` (checking only non-emptiness and inequality with `netvm_ip`), crafted nftables syntax in `net.fake-ip` breaks out of the rule inside `netns nft "..."`. While root-namespace `qubes-antispoof` (`table ip qubes`) still enforces `(iifname, saddr)` on the root-namespace veth peer, `ip netns exec "$netns" nft` runs as root in `sys-firewall`'s root mount namespace, allowing arbitrary `nft` directives such as `include "/dev/zero";` (unbounded read / hotplug hang / OOM DoS in `sys-firewall`) or arbitrary ruleset injection inside `$netns`, as well as option/argument injection into `ip neighbour add` / `ip addr add` via `$appvm_ip` and `$appvm_gw_ip`.

### Preconditions and unverified assumptions
- Under Qubes OS defaults, a normal unprivileged AppVM cannot call `admin.vm.feature.Set`. Reachability requires either restoring an untrusted backup with `qvm-backup-restore --paranoid-mode` (where `85-admin-backup-restore.policy:18` grants the untrusted restore DispVM `admin.vm.feature.Set *` on restored qubes) and starting the restored qube while attached to a NetVM, or a delegated management/GUI domain with `admin.vm.feature.Set` permission on an AppVM.
- Unverified by live execution in this source-only review: exact memory/timeout behavior of `nft` parsing `include "/dev/zero";` on the current Fedora/Debian `nftables` build in `sys-firewall` (inline `nft` `include` support and unbounded read behavior depend on `libnftables` version).

### Decisive verification observation
On a live Qubes OS 4.3/4.4 system (or isolated namespace harness), set `net.fake-ip` on a test qube to a non-IPv4 printable ASCII string containing nftables syntax (for example closing the `antispoof` chain and adding an injected chain or `include` directive) via `admin.vm.feature.Set`, attach the qube to `sys-firewall`, and observe: (1) `admin.vm.feature.Set` succeeds without error, (2) `vif-route-qubes` does not reject the non-IPv4 `appvm_ip`, and (3) `ip netns exec vif<id>.0-nat nft list ruleset` reflects the injected nftables statements (or `nft` attempts to process the injected `include`), whereas a strict IPv4 check in `vif-route-qubes` rejects the bad value and aborts hotplug before sourcing `vif-qubes-nat.sh`.

### Duplicate check
- **Already reported in tracker, unfixed upstream**: Recorded in `/srv/lanes/qubeswave/history.tsv:144` (`ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation`, tracker `advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md`, ID `XSW-02`) with a local patch in `ref/tracker/patches/qubes-core-agent-linux.patch` (Patch 13/13). No upstream issue or PR has been filed per `ADV:02`, and both `r44` and `r43` remain unfixed. Note: `ADV:02` did not analyze the `nft` `include` root-mount-namespace DoS vector or the `qubesagent/firewall.py:478` `/connected-ips` sibling noted below.

### r43 tree comparison
- **Same vulnerable code in `r43`**: `r43/qubes-core-agent-linux/network/vif-route-qubes` and `r43/qubes-core-agent-linux/network/vif-qubes-nat.sh` are byte-for-byte identical to `r44`, and `r43/qubes-core-admin/qubes/vm/mix/net.py:686-700` has the same dead `feature-pre-set:net.fake-*` handlers.

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-agent-linux/network/vif-route-qubes:<script-main>` and `qubesidx.py query "visible_ip net.fake-ip connected-ips nftables rules injection"` returned:
  - `qubes-core-agent-linux/qubesagent/firewall.py:466-499` (`NftablesWorker.update_connected_ips`): **vulnerable sibling** — reads `/connected-ips` (populated from unvalidated `str(vm.visible_ip)` by `qubes-core-admin/qubes/vm/mix/net.py:544-561`) and interpolates the raw space-split tokens into root-namespace `table ip qubes-firewall` `nft` rules (`addr = '{' + ', '.join(ips) + '}'`) without IPv4 validation.
  - `qubes-core-agent-linux/network/vif-qubes-nat.sh:5-96`: direct downstream sink for this lead.
  - `qubes-core-agent-linux/network/qubes-setup-dnat-to-ns:84-151` (`install_firewall_rules`): **safe** — validates every QubesDB DNS entry via `IPv4Address(ns_maybe.decode("ascii", "strict"))` before emitting `nft` syntax.
  - `qubes-core-agent-linux/network/setup-ip:17-179` (`configure_network`, `configure_network_nm`): runs inside the AppVM itself on its own `visible_ip`, not a higher-trust NetVM boundary.

### Confidence
- **medium**: The missing validation and unquoted `nft` interpolation are 100% certain in both `r44` and `r43` and corroborated by `ADV:02`, while the practical exploitability bar is constrained by requiring `admin.vm.feature.Set` (e.g., `--paranoid-mode` backup restore or delegated admin domain) rather than an unprivileged default AppVM.

---

## LEAD Q44-G-0147-02 | qubes-core-agent-linux/network/vif-route-qubes:215 | conntrack_purge runs before adding IP to @downstream on online, allowing upstream NetVM to pre-seed established conntrack entries bypassing oifgroup 2 drop

### Trust boundary and call chain
- **Trust boundary**: `compromised upstream NetVM (sys-net on eth0) -> downstream AppVM` (across `sys-firewall` / ProxyVM)
- **Call chain**:
  1. Dom0 starts or attaches a downstream AppVM to `sys-firewall` (or another NetVM/ProxyVM), attaching `<interface type="ethernet">` (`qubes-core-admin/templates/libvirt/devices/net.xml:1-9`) with `<script path="vif-route-qubes" />`.
  2. Xen `udev` invokes `/etc/xen/scripts/vif-route-qubes online` in `sys-firewall`.
  3. `vif-route-qubes:208-226` loops over `${ip}`:
     - line `215`: runs `conntrack_purge -s "$addr"` and `conntrack_purge -d "$addr"`;
     - line `221`: forks `ip -- neighbour add to "$addr" dev "$vif" lladdr "$peer_mac" nud permanent`;
     - lines `224-225`: forks `nft` to add `"$vif" . $addr` to `allowed` and `$addr` to `downstream`.
  4. Line `233` brings `$vif` up in `group 2`, and line `246` adds `ip route add "$addr" dev "$vif" metric "$metric"`.
  5. Meanwhile, `qubes-core-agent-linux/network/qubes-ipv4.nft:23-28` (`qubes-ipv6.nft:29-34` for IPv6) and `qubesagent/firewall.py:661-664` evaluate `ct state related,established accept` *before* `oifgroup 2 counter drop` and `jump qubes-forward`.

### Attacker-controlled input, vulnerable code, and defect
A compromised upstream NetVM (`sys-net`, connected to `sys-firewall`'s `eth0`) controls all L3/L4 packets arriving on `eth0`.

Vulnerable code in `qubes-core-agent-linux/network/vif-route-qubes:208-226`:
```bash
    for addr in ${ip};
    do
        if [[ "$addr" = *:* ]]; then
            ipt=ip6
        else
            ipt=ip
        fi
        if ! conntrack_purge -s "$addr" || ! conntrack_purge -d "$addr"; then
            printf 'Cannot purge stale conntrack entries for %q\n' "$addr">&2
            exit 1
        fi
        # Add neighbour entries
        if [[ "$command" = 'online' ]]; then
            ip -- neighbour add to "$addr" \
                dev "$vif" lladdr "$peer_mac" nud permanent
        fi
        nft "$nftables_cmd element $ipt qubes allowed { \"$vif\" . $addr }
$nftables_cmd element $ipt qubes downstream { $addr }"
    done
```
`conntrack_purge` is invoked *before* `$addr` is inserted into `table ip/ip6 qubes` set `downstream` (line 225) and *before* the host route `ip route add "$addr" dev "$vif"` (line 246). Between line 215 finishing and line 225 committing (spanning at least two process fork/exec boundaries: `ip` and `nft`), `qubes-antispoof.nft` (`ip saddr @downstream counter drop`) does not yet block `saddr == $addr` arriving on `eth0`.

Whenever `qubes-firewall`'s `/connected-ips` `prerouting` rule does not independently cover `$addr`, an attacker on `eth0` can send a spoofed packet (`src=$addr:S, dst=A:D`) during this window:
1. It passes `qubes-antispoof` (`$addr` is not yet in `@downstream`) and passes even strict `rp_filter=1` (because `$addr` has no `vif` host route yet and matches `default dev eth0`).
2. Linux `nf_conntrack` creates `ORIG: $addr:S -> A:D`, routes `A` hairpin back out `eth0`, `qubes-ipv4.nft` `forward` (`oifgroup 2` false) and `qubes-firewall` `forward` (`iifname != "vif*" accept`) both accept it, and `postrouting` `masquerade` rewrites `src` to `<sys-firewall-eth0-ip>:S` and sends it back to `sys-net`.
3. `sys-net` immediately replies with `src=A:D, dst=<sys-firewall-eth0-ip>:S` (which is never blocked by `@downstream` because `src=A`), promoting the conntrack entry to `ESTABLISHED`/`ASSURED` with `IPS_SRC_NAT` mapping replies to `dst=$addr:S`.
4. After lines 225–246 finish configuring `@downstream`, bringing `$vif` up, and installing `ip route add "$addr" dev "$vif"`, `sys-net` sends unsolicited packets `src=A:D, dst=<sys-firewall-eth0-ip>:S`; `conntrack` rewrites `dst` to `$addr:S`, routes them to `$vif`, and both `qubes-ipv4.nft:26` and `qubes-firewall:661` accept them via `ct state related,established accept` ahead of `oifgroup 2 counter drop`, delivering unsolicited traffic directly into the downstream AppVM (bypassing `oifgroup 2 drop` and any `qvm-firewall` drop-all policy). The exact same ordering applies to IPv6 when IPv6 is enabled.

Running `conntrack_purge` *after* `nft add element ... downstream` (while `$vif` is still `DOWN`) eliminates this window completely.

### Preconditions and unverified assumptions
- Requires a compromised upstream NetVM (`sys-net`) capable of injecting spoofed IP packets into `sys-firewall`'s `eth0` during the multi-millisecond window between `vif-route-qubes:215` and `vif-route-qubes:225`.
- Also requires that `qubes-firewall`'s `/connected-ips` `prerouting` drop rule (`qubesagent/firewall.py:479`) does not already contain `$addr`. This holds:
  1. **Deterministically (always)** for any qube with `net.fake-ip` enabled, because `qubes-core-admin/qubes/vm/mix/net.py:548-552` (`reload_connected_ips`) writes `vm.visible_ip` (the fake IP) instead of `vm.ip` (`$addr`) into `/connected-ips`;
  2. **Deterministically** on any NetVM/ProxyVM where `qubes-firewall` is disabled or stopped (where `qubes-antispoof` + `vif-route-qubes` is the sole anti-spoofing layer);
  3. **Racily** on default `sys-firewall` when a newly created DispVM (`10.138.x.y`) boots or a qube switches `netvm`, if single-threaded `qubes-firewall` has not yet applied the asynchronous `/connected-ips` QubesDB watch (e.g., while blocked on `socket.getaddrinfo()` DNS resolution for another VM) before `vif-route-qubes` runs.
- Unverified by live execution in this source-only review: exact duration of the line 215-to-225 window under real `sys-firewall` load and whether hairpin `eth0 -> eth0` forwarding on Qubes's default `sys-firewall` kernel sysctls (`ip_forward=1`, `eth0.rp_filter=2`) confirms and promotes the conntrack entry within that window.

### Decisive verification observation
In an isolated Linux network namespace matching `sys-firewall` (`qubes-antispoof.nft` + `qubes-ipv4.nft`, `ip_forward=1`, `eth0` in group 1 with default route, `$addr` absent from `/connected-ips`), pause `vif-route-qubes online` immediately after line 215 (`conntrack_purge`) and before line 225 (`nft add element ... downstream`): send one UDP packet `src=$addr:5555 -> dst=198.51.100.1:4444` from `eth0` and reply `198.51.100.1:4444 -> <fw_eth0>:5555`, resume `vif-route-qubes` to completion, and then send a second UDP packet `198.51.100.1:4444 -> <fw_eth0>:5555` from `eth0`. Observe that the unsolicited packet arrives on the downstream `$vif` addressed to `$addr:5555` despite `oifgroup 2 counter drop` (and despite `qubes-firewall` drop-all), whereas moving `conntrack_purge` after line 225 results in zero packets delivered to `$vif`.

### Duplicate check
- **New**: Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `proofs/`, `audit/`); no prior finding reports the `conntrack_purge`-before-`@downstream` ordering race in `vif-route-qubes:215-225` (or its interaction with `net.py:548` omitting `vm.ip` from `/connected-ips` when `net.fake-ip` is set). Related historical context: `QSB-056` introduced `@downstream` and `/connected-ips` to block upstream spoofing; `ADV:07` (`qubes-issues#11321`) covered runtime `qubesagent/firewall.py` conntrack eviction only.

### r43 tree comparison
- **Same vulnerable code in `r43`**: `r43/qubes-core-agent-linux/network/vif-route-qubes` and `r43/qubes-core-agent-linux/network/qubes-antispoof.nft` are byte-for-byte identical to `r44`, and `r43/qubes-core-admin/qubes/vm/mix/net.py:548` likewise writes `vm.visible_ip` to `/connected-ips`.

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-agent-linux/network/vif-route-qubes:conntrack_purge` and `qubesidx.py query "conntrack delete flush before adding firewall drop or antispoof rule"` returned:
  - `qubes-core-agent-linux/qubesagent/firewall.py:619-642` (`NftablesWorker.apply_rules_family`): **safe ordering** — applies the new `nft` drop rules (`self.run_nft(nft)` at line 635) *before* invoking `conntrack_drop` (lines 638-642).
  - `qubes-core-agent-linux/qubesagent/firewall.py:466-499` (`NftablesWorker.update_connected_ips`): updates `prerouting`/`postrouting` sets without purging pre-existing conntrack entries (separate runtime path; relies on `vif-route-qubes` for attach/detach purge).
  - `qubes-core-agent-linux/network/qubes-setup-dnat-to-ns:84-151`: does not flush conntrack (already tracked in `ADV:49` / `PR-711`).

### Confidence
- **medium**: The netfilter hook ordering, hairpin forwarding, masquerade, and missing `@downstream` protection between lines 215 and 225 are verified directly from the source rulesets, while exploitation under default `sys-firewall` without `net.fake-ip` relies on a tight timing window (or disabled `qubes-firewall` / delayed `/connected-ips` watch), and live kernel reproduction has not yet been executed.

---

## LEAD Q44-G-0147-03 | qubes-core-agent-linux/network/vif-route-qubes:224 | Non-refcounted nft delete element downstream on overlapping offline permanently strips active VM from @downstream and breaks later offline cleanup

### Trust boundary and call chain
- **Trust boundary**: `compromised upstream NetVM (sys-net on eth0) -> downstream AppVM` (across `sys-firewall` / ProxyVM, regressing QSB-056 anti-spoofing)
- **Call chain**:
  1. A qube with IP `$addr` detaches/restarts quickly (or its `netvm` is bounced, or a second qube sharing the same manually configured IP starts as the first stops), causing Xen `udev` to invoke `/etc/xen/scripts/vif-route-qubes online` for `vif<new>.0` and `/etc/xen/scripts/vif-route-qubes offline` for `vif<old>.0` concurrently or out of order without any lock.
  2. `vif-route-qubes:102-109` explicitly anticipates overlapping old and new `vif`s for the same IP (`metric=$(( max_domid - domid ))` so the newer domain's route wins).
  3. `vif<new>.0 online` executes lines `224-225`: `nft add element $ipt qubes allowed { "vif<new>.0" . $addr }` and `add element $ipt qubes downstream { $addr }` (idempotent no-op because `$addr` is already present from `vif<old>.0`).
  4. `vif<old>.0 offline` then executes lines `151` (`nftables_cmd=delete`) and `224-225`: `nft delete element $ipt qubes allowed { "vif<old>.0" . $addr }` and `delete element $ipt qubes downstream { $addr }`.
  5. Later, when `vif<new>.0` itself goes `offline`, lines `224-225` execute both `delete element` commands in one atomic `nft` transaction against a `@downstream` set that no longer contains `$addr`.

### Attacker-controlled input, vulnerable code, and defect
Once `@downstream` loses `$addr`, a compromised upstream NetVM (`sys-net` on `eth0`) controls spoofed IPv4/IPv6 packets with `saddr == $addr` arriving on non-`vif` interfaces.

Vulnerable code in `qubes-core-agent-linux/network/vif-route-qubes:102-109, 150-152, 224-225`:
```bash
# metric must be positive, but prefer later interface
#  32752 is max XID aka domid
#  the length check ensures there is no overflow
if (( "${#domid}" > "${#max_domid}" || domid > max_domid )); then
    printf %s\\n "domid $domid too large"
    exit 1
fi
metric=$(( max_domid - domid ))
```
```bash
        ipcmd='del'
        nftables_cmd=delete
        cmdprefix='do_without_error'
```
```bash
        nft "$nftables_cmd element $ipt qubes allowed { \"$vif\" . $addr }
$nftables_cmd element $ipt qubes downstream { $addr }"
```
With `qubes-core-agent-linux/network/qubes-antispoof.nft:3-15, 25-41`:
```nft
   set downstream {
      type ipv4_addr
   }
   set allowed {
      type ifname . ipv4_addr
   }
   chain prerouting {
      type filter hook prerouting priority raw; policy accept;
      iifgroup 2 goto antispoof
      ip saddr @downstream counter drop
   }
```
Two defects result directly from treating the flat, non-refcounted `@downstream` set as owned by a single `vif` without locking or checking remaining `@allowed` entries:
1. **Permanent removal of a live qube's IP from `@downstream`**: When `vif<old>.0 offline` runs after `vif<new>.0 online`, line `225` unconditionally deletes `$addr` from `table ip/ip6 qubes` set `downstream` while `vif<new>.0` is still active. For the entire remaining uptime of `vif<new>.0`, `qubes-antispoof`'s upstream anti-spoofing rule (`ip saddr @downstream counter drop`, added for QSB-056) no longer protects `$addr`. On any NetVM/ProxyVM without `qubes-firewall` or for any qube using `net.fake-ip` (where `qubes-firewall`'s `/connected-ips` lists `visible_ip`, not `$addr`), compromised upstream `sys-net` permanently regains the ability to spoof `saddr == $addr` on `eth0` (e.g., QSB-056 injection into inter-VM or VPN flows, or seeding conntrack entries when combined with other paths).
2. **Broken `offline` cleanup via atomic `nft` transaction rollback**: When `vif<new>.0` eventually shuts down, lines `224-225` submit `delete element ... allowed` and `delete element ... downstream` in a single atomic `nft` call. Because `$addr` was already deleted from `downstream`, `nft` fails with `ENOENT`, rolling back the whole transaction so `"vif<new>.0" . $addr` remains stuck in `allowed`, and `set -e` + `trap sigerr ERR` aborts `vif-route-qubes offline` before lines `245-261` (`ip route del`, `ip addr del`, and `network_hooks offline`).

Both IPv4 and IPv6 are affected symmetrically.

### Preconditions and unverified assumptions
- Triggering the overlap requires `vif<old>.0 offline` to execute lines `224-225` after `vif<new>.0 online` executes lines `224-225` for the same `$addr` (possible during rapid qube restart, `qvm-prefs <vm> netvm` bounce, or switching between two qubes sharing a manually assigned IP, as `vif-route-qubes` holds no lock across concurrent udev events).
- Full bypass of upstream source-IP anti-spoofing requires that `qubes-firewall`'s secondary `/connected-ips` `prerouting` rule does not also drop `$addr` (which holds deterministically for any `net.fake-ip` VM because `net.py:548` writes `vm.visible_ip`, or on any NetVM/ProxyVM where `qubes-firewall` is not running). Even with `qubes-firewall` running, consequence (2) (failed `offline` transaction, leaked `allowed` entry, skipped route/addr/`network_hooks` cleanup) still occurs unconditionally.
- Unverified by live execution in this source-only review: exact udev concurrency frequency during rapid qube restart in live Qubes 4.3/4.4 `sys-firewall`, and exact `nft` `ENOENT` error behavior when deleting a missing element alongside a present element in a single `nft` invocation (confirmed by nftables transactional commit semantics, not yet live-run).

### Decisive verification observation
In an isolated namespace loaded with `qubes-antispoof.nft`: run `vif-route-qubes online` for `vif10.0` (`10.137.0.50`), run `vif-route-qubes online` for `vif11.0` (`10.137.0.50`), and then run `vif-route-qubes offline` for `vif10.0` (`10.137.0.50`). Observe: (1) `nft list set ip qubes downstream` no longer contains `10.137.0.50` even though `vif11.0` is up and present in `allowed`, (2) spoofed packets with `saddr=10.137.0.50` arriving on non-`group 2` interface `eth0` pass `qubes-antispoof` with zero drops, and (3) subsequently running `vif-route-qubes offline` for `vif11.0` exits non-zero (`ENOENT`), leaving `"vif11.0" . 10.137.0.50` in `allowed` and skipping route/address cleanup and `network_hooks offline`.

### Duplicate check
- **New**: Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `proofs/`, `audit/`); no prior finding reports non-refcounted `@downstream` deletion on overlapping `online`/`offline` or the resulting atomic `nft` rollback on subsequent `offline`. (Related: `qubes-issues#11365` / `core-admin#1011` addressed two simultaneously running qubes with duplicate manual IPs in `qubesd`, not overlapping `online`/`offline` of the same qube or non-refcounted `@downstream` cleanup in `vif-route-qubes`.)

### r43 tree comparison
- **Same vulnerable code in `r43`**: `r43/qubes-core-agent-linux/network/vif-route-qubes` and `r43/qubes-core-agent-linux/network/qubes-antispoof.nft` are byte-for-byte identical to `r44`.

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-agent-linux/network/vif-route-qubes:<script-main>` and `qubesidx.py query "delete element nftables set anti-spoofing downstream interface offline"` returned:
  - `qubes-core-agent-linux/network/qubes-antispoof.nft:1-42`: companion ruleset defining flat `set downstream` (directly part of this bug).
  - `qubes-core-agent-linux/qubesagent/firewall.py:466-499` (`NftablesWorker.update_connected_ips`): **safe against this variant** — flushes and rewrites the entire `prerouting`/`postrouting` chains from dom0's authoritative `/connected-ips` list rather than doing per-vif incremental element deletion.
  - `qubes-vmm-xen-stubdom-linux/rootfs/qemu-ifup:3-7` and `qemu-ifdown:3-6`: stubdom bridge/unbind helpers; do not manage nftables sets.

### Confidence
- **medium**: The logic flaw in `vif-route-qubes:224-225` and flat `set downstream` in `qubes-antispoof.nft` is unambiguous from source reading, while real-world security impact (upstream spoofing past all layers) requires both overlapping `online`/`offline` timing and either `net.fake-ip` or absent `qubes-firewall`, and has not yet been live-tested.

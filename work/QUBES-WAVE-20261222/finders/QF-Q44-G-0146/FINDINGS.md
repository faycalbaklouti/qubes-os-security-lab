# Security Audit Findings: Q44-G-0146

## LEAD Q44-G-0146-01 | qubes-core-agent-linux/network/vif-qubes-nat.sh:78 | Hidden real Qubes IP (`$netvm_ip`) leaked to `net.fake-ip` AppVM via unrestricted ARP in `$netns`

### Trust boundary and call chain
- **Trust boundary**: `AppVM -> NetVM/ProxyVM` (compromised AppVM configured with `net.fake-ip` recovering its hidden real Qubes IP from its NetVM/ProxyVM's per-vif NAT namespace).
- **Call chain**:
  1. dom0 `qubes-core-admin/qubes/vm/mix/net.py:523-542` (`NetVMMixin.set_mapped_ip_info_for_vm`) writes `/mapped-ip/<vm.ip>/visible-ip` and `/mapped-ip/<vm.ip>/visible-gateway` into the NetVM/ProxyVM's QubesDB.
  2. NetVM/ProxyVM Xen hotplug runs `qubes-core-agent-linux/network/vif-route-qubes:73-74,162-164`, which reads `appvm_ip` and `appvm_gw_ip` and sources `qubes-core-agent-linux/network/vif-qubes-nat.sh` whenever `$appvm_ip != $netvm_ip`.
  3. `qubes-core-agent-linux/network/vif-qubes-nat.sh:52-95` creates network namespace `$netns` (`${vif}-nat`), moves the AppVM's `vif` (`$netns_appvm_if`) and veth peer `$netns_netvm_if` into `$netns`, installs `table netdev antispoof` (lines 73-87), and assigns `$netvm_ip` to `$netns_netvm_if` (line 91) and `$appvm_gw_ip` to `$netns_appvm_if` (line 92).
  4. When the AppVM sends an ARP Request frame on its `eth0`, it arrives on `$netns_appvm_if` inside `$netns`, matches `chain antispoof` line 78, and is delivered to `$netns`'s Linux ARP stack (`arp_process()`).

### Attacker control, vulnerable code, and failure mode
- **What the attacker controls**: Root or `CAP_NET_RAW` inside the compromised AppVM controls arbitrary Ethernet and ARP frames transmitted on `eth0`, including the ARP target protocol address (`arp daddr ip` / `tpa`) while setting `arp saddr ether` to `$mac` (`00:16:3e:5e:6c:00`) and `arp saddr ip` to `$appvm_ip`.
- **Vulnerable code (`qubes-core-agent-linux/network/vif-qubes-nat.sh:73-92`)**:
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

    netns ip neighbour add to "$appvm_ip" dev "$netns_appvm_if" lladdr "$mac" nud permanent
    netns ip neighbour add to "$netvm_gw_ip" dev "$netns_netvm_if" lladdr "$netvm_mac" nud permanent
    netns ip addr add "$netvm_ip" dev "$netns_netvm_if"
    netns ip addr add "$appvm_gw_ip" dev "$netns_appvm_if"
```
- **What goes wrong**:
  1. Line 78 accepts ARP requests from the AppVM without constraining `arp daddr ip` to `$appvm_gw_ip`.
  2. Line 91 configures the AppVM's hidden real Qubes IP (`$netvm_ip`, e.g. `10.137.0.x`) on `$netns_netvm_if` inside the same network namespace `$netns`.
  3. Because `$netns` is a newly created Linux network namespace (`ip netns add "$netns"`), kernel compile-time defaults apply inside `$netns`: `net.ipv4.conf.all.arp_ignore = 0`, `net.ipv4.conf.$netns_appvm_if.arp_ignore = 0`, `arp_filter = 0`, and `rp_filter = 0`.
  4. Under Linux's weak-host ARP model (`arp_ignore = 0`), when an ARP Request arrives on `$netns_appvm_if` with `tip = $netvm_ip` and `sip = $appvm_ip`, `ip_route_input_noref()` resolves `tip` to `RTN_LOCAL` (via `$netns_netvm_if`), `fib_validate_source()` succeeds with `rp_filter = 0`, `arp_ignore()` returns `0`, and `$netns` transmits an ARP Reply directly back out `$netns_appvm_if` to the AppVM (`chain reverse` only filters ingress on `$netns_netvm_if`, not egress on `$netns_appvm_if`).
  5. By probing `10.137.0.0/16` (typically `10.137.0.0/24`) with ARP Requests, the AppVM immediately identifies its exact hidden `$netvm_ip` (which receives an ARP Reply while all other `10.137.x.y` addresses receive none). This directly defeats the `net.fake-ip` IP-hiding feature (`qubes/vm/mix/net.py:525`, `qubes/tests/integ/network.py:1109`), even when the AppVM has a drop-all `qvm-firewall` policy and even if `undetectable_netvm_ips` were enabled.
  6. **Remediation direction**: Constrain `vif-qubes-nat.sh:78` to `arp daddr ip $appvm_gw_ip` (and optionally `arp operation request`) and set `net.ipv4.conf.all.arp_ignore = 1` inside `$netns`.

### Preconditions and unverified assumptions
- **Preconditions**: The opt-in `net.fake-ip` feature must be enabled on the victim VM in dom0 (not enabled by default on stock Qubes VMs). The attacker needs `CAP_NET_RAW` (root) inside that AppVM to send custom ARP requests.
- **Assumptions not yet verified live**: Confirmed from source and Linux kernel `devinet_init_net()` / `arp_process()` semantics that a fresh `ip netns` inherits compile-time `arp_ignore = 0` and `rp_filter = 0`; live confirmation on Qubes OS 4.3.2/4.4 kernel is still required.

### Decisive verification observation
- On a Qubes VM with `net.fake-ip` (e.g. `192.168.1.128`) and `net.fake-gateway` (e.g. `192.168.1.1`) enabled and a drop-all `qvm-firewall` rule, observe inside the VM whether sending ARP requests targeting the VM's real dom0-assigned IP (`vm.ip`) versus an adjacent unused `10.137.0.x` address yields an ARP Reply from `fe:ff:ff:ff:ff:ff` exclusively for `vm.ip` before the fix and zero ARP Replies for `vm.ip` after adding `arp daddr ip $appvm_gw_ip` (while ARP for `$appvm_gw_ip` continues to succeed).

### Duplicate check
- **New**: Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.

### Other tree (`r43`) status
- **Same vulnerable code**: `r43/qubes-core-agent-linux/network/vif-qubes-nat.sh` is byte-for-byte identical to `r44`.

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-agent-linux/network/vif-qubes-nat.sh:<script-main>` and `qubesidx.py query --tree r44 'mapped-ip visible-ip visible-gateway arp netns antispoof'` checked:
  - `qubes-core-agent-linux/network/vif-route-qubes` (`<script-main>`, lines 23-267): caller of `vif-qubes-nat.sh`, no separate `netns` ARP rule.
  - `qubes-core-agent-linux/network/qubes-antispoof.nft` (`<nft-ruleset>`, lines 1-42): operates in host netns without IP remapping namespace.
  - `qubes-core-admin/qubes/vm/mix/net.py` (`set_mapped_ip_info_for_vm`, `visible_ip`, `visible_ip6`, `visible_gateway6`, `on_feature_set_net_fake_ip`): dom0 writer side only.
  - No other script creates a per-vif NAT namespace with `arp ... accept`.

### Confidence
- **high**: The missing `arp daddr ip` filter (line 78), the assignment of `$netvm_ip` inside `$netns` (line 91), and the absence of any `arp_ignore` configuration in `$netns` are unambiguous directly from the 96-line script and standard Linux weak-host ARP behavior.

---

## LEAD Q44-G-0146-02 | qubes-core-agent-linux/network/vif-qubes-nat.sh:73 | Unvalidated `$appvm_ip` interpolated unquoted into `netns nft` ruleset in NetVM/ProxyVM (`ADV:02-MEDIUM` duplicate, unpatched upstream)

### Trust boundary and call chain
- **Trust boundary**: `untrusted backup (--paranoid-mode) / delegated admin.vm.feature.Set caller -> NetVM/ProxyVM (sys-firewall)`.
- **Call chain**:
  1. A `--paranoid-mode` backup restore disposable (which holds `admin.vm.feature.Set *` under `85-admin-backup-restore.policy:15`) or another delegated `admin.vm.feature.Set` caller sets `net.fake-ip` on a VM to a string containing nftables syntax.
  2. `qubes-core-admin/qubes/features.py:70-83` fires `"domain-feature-pre-set:net.fake-ip"` (with `feature=`, `value=`), NOT `"feature-pre-set:net.fake-ip"`.
  3. `qubes-core-admin/qubes/vm/mix/net.py:686-711` registers `@qubes.events.handler("feature-pre-set:net.fake-ip")`, `"feature-pre-set:net.fake-gateway"`, and `"feature-pre-set:net.fake-netmask"` — all dead code that never executes, so arbitrary strings are stored without IPv4 validation.
  4. When the VM is connected to a NetVM/ProxyVM (such as `sys-firewall`) and started, `qubes-core-admin/qubes/vm/mix/net.py:523-542` copies `str(vm.visible_ip)` and `str(vm.visible_gateway)` into the NetVM's QubesDB under `/mapped-ip/<vm.ip>/visible-ip` and `/mapped-ip/<vm.ip>/visible-gateway`.
  5. In the NetVM/ProxyVM, `qubes-core-agent-linux/network/vif-route-qubes:73-74,162-164` reads `appvm_gw_ip` and `appvm_ip` from QubesDB with no format validation and sources `qubes-core-agent-linux/network/vif-qubes-nat.sh`.
  6. `qubes-core-agent-linux/network/vif-qubes-nat.sh:73-87` interpolates `$appvm_ip` unquoted directly into an `nft` ruleset string executed as `root` via `ip netns exec "$netns" nft "..."`.

### Attacker control, vulnerable code, and failure mode
- **What the attacker controls**: Arbitrary string content in `net.fake-ip` (and `net.fake-gateway`), restricted only by Admin API feature-value syntax (newlines/semicolons/braces/nft keywords are accepted by dom0 `qubesd`).
- **Vulnerable code (`qubes-core-agent-linux/network/vif-qubes-nat.sh:66-87`)**:
```bash
    if [[ -n "$undetectable_netvm_ips" ]]; then
        # prevent an AppVM connecting to its own ProxyVM IP because that makes the internal IPs detectable even with no firewall rules
        more_antispoof=" ip daddr != { $netvm_ip, $netvm_gw_ip, $netvm_dns1_ip, $netvm_dns2_ip }"
    else
        more_antispoof=
    fi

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
- **What goes wrong**:
  1. `$appvm_ip` is expanded verbatim inside the double-quoted `nft` script at lines 77, 78, and 83 without validating that `$appvm_ip` and `$appvm_gw_ip` are strict IPv4 literals.
  2. An attacker-supplied `net.fake-ip` value can terminate the `antispoof` rule/chain/table and inject arbitrary `nftables` directives executed as `root` inside `$netns` (which shares `sys-firewall`'s mount namespace and root privileges, e.g., altering the `$netns` ingress/reverse rules, issuing `include` directives against host paths, or breaking `vif` setup under `set -e` leaving an orphaned namespace and veth pair). Note that host-namespace `qubes-antispoof.nft` on `$netvm_if` still constrains traffic entering the host namespace to `$netvm_ip`, limiting network-forwarding blast radius to that VM's `$netns`.
  3. **Remediation direction**: Validate both `appvm_ip` and `appvm_gw_ip` against a strict IPv4 address check in `vif-route-qubes` / `vif-qubes-nat.sh` before using them, and fix the five dead `"feature-pre-set:*"` / `"feature-set:*"` handlers in `qubes-core-admin/qubes/vm/mix/net.py:686-733` to `"domain-feature-*"`.

### Preconditions and unverified assumptions
- **Preconditions**: Requires either (a) a user restoring an untrusted backup in `--paranoid-mode` and subsequently attaching the restored VM to a NetVM/ProxyVM, or (b) a compromised domain holding `admin.vm.feature.Set` permission on a networked VM. A regular AppVM cannot call `admin.vm.feature.Set` under Qubes OS defaults.
- **Assumptions**: Confirmed directly in `r44/qubes-core-admin/qubes/features.py:71,79` and `r44/qubes-core-admin/qubes/vm/mix/net.py:686-711` that the handlers remain dead in `r44`.

### Decisive verification observation
- In dom0, check whether setting `net.fake-ip` on a test qube to a non-IPv4 string containing `nft` tokens succeeds without error and is written verbatim to the NetVM's `/mapped-ip/<ip>/visible-ip`, and observe whether `vif-qubes-nat.sh` executes the injected `nft` syntax in `${vif}-nat` before the fix versus rejecting non-IPv4 values cleanly in both `qubes-core-admin` and `vif-route-qubes`/`vif-qubes-nat.sh` after the fix.

### Duplicate check
- **Already reported in tracker, unpatched upstream**: Matches `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation` (`XSW-02`) in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md`. That advisory notes no upstream issue or PR was filed for the `net.fake-ip` validation omission, and both `r43` and `r44` remain unpatched.

### Other tree (`r43`) status
- **Same vulnerable code**: Both `r43/qubes-core-agent-linux/network/vif-qubes-nat.sh` and `r43/qubes-core-admin/qubes/vm/mix/net.py:690-715` have the identical defect.

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-agent-linux/network/vif-qubes-nat.sh:<script-main>` and `qubesidx.py query --tree r44 'nft netdev antispoof ip saddr arp netns unvalidated variable interpolation'` checked:
  - `qubes-core-agent-linux/network/vif-route-qubes:217-218`: interpolates `$addr` into `nft`, but `$addr` comes from XenStore `${ip}` written by dom0 `libxl` (not `net.fake-ip`).
  - `qubes-core-agent-linux/network/setup-ip:100-165` (`configure_network_nm`): interpolates `$ip` and `$gateway` (from `/qubes-ip`, `/qubes-gateway`, which also read `vm.visible_ip` / `vm.visible_gateway`!) into an INI keyfile; only crosses a boundary if a trusted downstream VM uses a compromised/restored VM with `provides_network=True` as its `netvm`, and NetworkManager keyfiles do not execute commands.
  - `qubes-core-agent-linux/network/qubes-setup-dnat-to-ns:97-105`: validates every QubesDB DNS entry with `ipaddress.IPv4Address` before inserting into `nft` (clean).

### Confidence
- **high**: Both the dead validation handlers in `qubes-core-admin` and the unquoted `nft` string interpolation in `vif-qubes-nat.sh` are directly verified in `r44` source (and previously confirmed live on Qubes OS 4.3.2 in `ADV:02-MEDIUM`).

---

## LEAD Q44-G-0146-03 | qubes-core-agent-linux/network/setup-ip:42 | Uplink `eth0` leaves IPv6 RA/SLAAC/redirects enabled (`accept_ra=1`, NM `[ipv6] method=ignore`), allowing upstream NetVM to inject IPv6 routes and bypass `disable-default-route` or IPv4 VPNs

### Trust boundary and call chain
- **Trust boundary**: `Upstream NetVM (e.g. sys-net or compromised ProxyVM) -> Downstream VM (VPN ProxyVM, AppVM with disable-default-route or VPN client, or sys-firewall)`.
- **Call chain**:
  1. When a Xen `vif` uplink (`eth0`) attaches to a downstream VM, `qubes-core-agent-linux/network/udev-qubes-network.rules:2-6` starts `<redacted-email>` (`vm-systemd/qubes-network-uplink@.service:11`), which executes `/usr/lib/qubes/setup-ip add eth0` as `root`.
  2. `qubes-core-agent-linux/network/setup-ip:242-250` runs `/lib/systemd/systemd-sysctl` on `$INTERFACE` (`eth0`), loading only `/etc/sysctl.d/*.conf` (`80-qubes.conf` contains solely `net.ipv6.conf.*.drop_unsolicited_na = 1`; `81-qubes.conf.optional` is skipped even when `harden-network-interfaces` is enabled).
  3. `setup-ip:254-258` calls either `configure_network` (lines 17-78) or `configure_network_nm` (lines 80-179).
     - `configure_network:42` runs `ip link set dev "$INTERFACE" group 1 up` without disabling `net.ipv6.conf.$INTERFACE.accept_ra`, `autoconf`, `accept_redirects`, or `disable_ipv6` (even when `$ip6` is empty or `qsvc disable-default-route` is active at line 49).
     - `configure_network_nm:152-165` writes `[ipv6]\nmethod=ignore` (line 162) whenever `$ip6` is empty, explicitly instructing NetworkManager to leave kernel IPv6 SLAAC (`accept_ra=1`, `autoconf=1`) enabled on `eth0`.
  4. On the nftables layer, `qubes-core-agent-linux/network/qubes-ipv6.nft:25,29` drops `nd-router-advert` and `nd-redirect` only for `iifgroup 2` (downstream `vif+`), falling through to `meta l4proto ipv6-icmp accept` for `iifgroup 1` (`eth0`).
  5. On ProxyVMs without dom0 `gateway6` (`vm-systemd/network-proxy-setup.sh:20-23`) and on all AppVMs/DispVMs, `net.ipv6.conf.all.forwarding` remains `0`, so Linux's default `net.ipv6.conf.eth0.accept_ra = 1` actively processes unsolicited ICMPv6 Router Advertisements from the upstream NetVM.

### Attacker control, vulnerable code, and failure mode
- **What the attacker controls**: A compromised upstream NetVM (`sys-net` or an intermediate ProxyVM) has raw L2/L3 transmit access on the `vif` facing the victim VM's `eth0` and can emit arbitrary ICMPv6 Router Advertisements (`nd-router-advert`, type 134) with Prefix Information Options (PIO), default router lifetimes (`::/0`), Route Information Options, and ICMPv6 Redirects (`nd-redirect`, type 137).
- **Vulnerable code (`qubes-core-agent-linux/network/setup-ip:42-55`, `152-165`, `242-258`)**:
```bash
    ip link set dev "$INTERFACE" group 1 up

    if [ -n "$gateway" ]; then
        add_link_route "$gateway" "$INTERFACE"
        if [ -n "$gateway6" ] && ! echo "$gateway6" | grep -q "^fe80:"; then
            add_link_route "$gateway6/$netmask6" "$INTERFACE"
        fi
        if ! qsvc disable-default-route ; then
            add_default_route "$gateway" "$INTERFACE"
            if [ -n "$gateway6" ]; then
                add_default_route "$gateway6" "$INTERFACE"
            fi
        fi
    fi
```
```bash
    if [ -n "$ip6_nm_config" ]; then
        cat >> "$nm_config" <<__EOF__
[ipv6]
method=manual
may-fail=false
$ip6_nm_config
__EOF__
    else
        cat >> "$nm_config" <<__EOF__
[ipv6]
method=ignore
__EOF__
    fi
```
```bash
        /lib/systemd/systemd-sysctl \
            "--prefix=/net/ipv4/conf/all" \
            "--prefix=/net/ipv4/neigh/all" \
            "--prefix=/net/ipv6/conf/all" \
            "--prefix=/net/ipv6/neigh/all" \
            "--prefix=/net/ipv4/conf/$INTERFACE" \
            "--prefix=/net/ipv4/neigh/$INTERFACE" \
            "--prefix=/net/ipv6/conf/$INTERFACE" \
            "--prefix=/net/ipv6/neigh/$INTERFACE"
```
- **What goes wrong**:
  1. Because `setup-ip` configures `eth0` with static dom0-assigned addresses and never relies on Router Advertisements on a Xen uplink, leaving `accept_ra = 1`, `autoconf = 1`, and `accept_redirects = 1` (and NetworkManager `[ipv6] method=ignore` when `$ip6` is empty) exposes every downstream VM's routing table and IPv6 addresses to manipulation by a compromised upstream NetVM whenever `qubes-ipv6.nft` is loaded and IPv6 forwarding is off.
  2. **Bypass of `qsvc disable-default-route`**: A VM with `disable-default-route` enabled (which `setup-ip:49,123` explicitly honors by withholding default routes on `eth0`) still accepts an upstream ICMPv6 RA and installs a global IPv6 address plus a `::/0` default route via the upstream NetVM.
  3. **IPv6 leak outside IPv4-only VPNs**: In an AppVM running a VPN client or a NetworkManager-based VPN ProxyVM (where `configure_network_nm` sets `ipv6.method=ignore` when `$ip6` is empty, and `network-proxy-setup.sh` leaves `net.ipv6.conf.all.forwarding=0`), the compromised upstream NetVM (`sys-net`) can advertise a global IPv6 prefix and `::/0` default route on `eth0`, causing dual-stack processes in the victim VM to send plaintext IPv6 traffic directly to `sys-net` outside the IPv4 VPN tunnel.
  4. **Composition with stock `qubes-iptables` (`r43` and `r44`)**: In unpatched `r43` and `r44`, `network/qubes-iptables:37` checks `[ "$ipt" = "ip6tables" ]` while `$ipt` is `ipv6` (open PR `QubesOS/qubes-core-agent-linux#710`), so `qubes-ipv6.nft` is loaded by default even when IPv6 is disabled in dom0. Even after PR #710 merges, this `setup-ip` defect remains reachable on every VM with the `ipv6` feature enabled (e.g. IPv6-enabled AppVM with `disable-default-route` or in-VM VPN, where `configure_network` leaves `accept_ra=1` and `accept_redirects=1` active on `eth0`).
  5. **Remediation direction**: In `setup-ip`, explicitly set `net.ipv6.conf.$INTERFACE.accept_ra=0`, `autoconf=0`, `accept_redirects=0` (and `disable_ipv6=1` when `$ip6` is empty, or apply `81-qubes.conf.optional` on `eth0`), change `configure_network_nm:162` from `method=ignore` to `method=disabled` when `$ip6` is empty, and in `qubes-ipv6.nft` drop `nd-router-advert` and `nd-redirect` on `iifgroup 1` (`eth0`) as well as `iifgroup 2`.

### Preconditions and unverified assumptions
- **Preconditions**:
  - Attacker has compromised the victim VM's immediate upstream NetVM (`sys-net` or an intermediate ProxyVM).
  - For security impact beyond `sys-net`'s normal gateway position, the victim VM relies on `qsvc disable-default-route`, runs an IPv4-only VPN/tunnel whose plaintext traffic must not reach `sys-net`, or enforces strict IPv6-off/routing isolation.
  - Victim VM has `qubes-ipv6.nft` loaded (currently **default** on stock `r43`/`r44` due to `qubes-iptables:37`, and after PR #710 applies to any VM with `qvm-features <vm> ipv6 1`) and `net.ipv6.conf.all.forwarding == 0` (default on all AppVMs/DispVMs, and on ProxyVMs without dom0 `gateway6`).
- **Assumptions not yet verified live**: Default Fedora/Debian Qubes template sysctl files do not globally override `net.ipv6.conf.default.accept_ra` to `0` (only Whonix `security-misc` does); verify `sysctl net.ipv6.conf.eth0.accept_ra net.ipv6.conf.eth0.autoconf` on a live Fedora/Debian Qubes 4.3.2/4.4 VM.

### Decisive verification observation
- On a Fedora/Debian Qubes VM with `qsvc disable-default-route` (or NetworkManager enabled with IPv6 off, or `qvm-features <vm> ipv6 1`), inspect `sysctl net.ipv6.conf.eth0.{accept_ra,autoconf,accept_redirects}` and `ip -6 addr show dev eth0; ip -6 route show` before and after the upstream NetVM emits an ICMPv6 Router Advertisement with a global prefix and router lifetime > 0: observe a newly assigned global IPv6 address and `default via fe80::... dev eth0` route appearing before the fix, and neither appearing after `setup-ip` sets `accept_ra=0`/`autoconf=0`/`accept_redirects=0` and `method=disabled`.

### Duplicate check
- **New**: Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. Distinct from `PR #710` (`qubes-iptables` loading `qubes-ipv6-disabled.nft` when IPv6 is off) and `ADV:49-MEDIUM` (which checked `accept_ra` on Whonix `sys-whonix`'s internal `vif` interface, not `setup-ip` on uplink `eth0`).

### Other tree (`r43`) status
- **Same vulnerable code**: `r43/qubes-core-agent-linux/network/setup-ip` is byte-for-byte identical to `r44`.

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-agent-linux/network/setup-ip:configure_network`, `similar ...:configure_network_nm`, and `qubesidx.py query --tree r44 'systemd-sysctl ipv6 accept_ra autoconf method=ignore uplink interface route'` checked:
  - `qubes-core-agent-linux/network/vif-route-qubes:183-196`: applies `81-qubes.conf.optional` (`accept_ra=0`, `autoconf=0`, `accept_redirects=0`) on downstream `vif+` only when opt-in `/qubes-service/harden-network-interfaces` is set (and `qubes-ipv6.nft:12,25` already drops `nd-router-advert`/`nd-redirect` on `iifgroup 2`).
  - `qubes-core-agent-linux/network/qubes-ipv6.nft:10-30`: sibling root cause — `_icmpv6` drops `nd-router-advert` and `nd-redirect` only for `iifgroup 2`, allowing them on `iifgroup 1` (`eth0`) via line 29 (`meta l4proto ipv6-icmp accept`).
  - `qubes-vmm-xen-stubdom-linux/rootfs/qemu-ifup:1-7`: bridges stubdom tap onto `br0` inside stubdom without IPv6 routing (not a variant).

### Confidence
- **medium**: The missing sysctl hardening (`accept_ra`/`autoconf`/`accept_redirects`), NM `[ipv6] method=ignore`, and `qubes-ipv6.nft` `iifgroup 1` pass-through are directly verified in source, but real-world security impact beyond `sys-net`'s normal gateway trust depends on either (a) unpatched `qubes-iptables` (PR #710) or IPv6 being enabled on the VM, combined with `disable-default-route` or an IPv4-only VPN/tunnel in the downstream VM, plus confirmation that template sysctls keep Linux default `accept_ra=1`.

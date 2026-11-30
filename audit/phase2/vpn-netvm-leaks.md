> **Archived first-pass audit notes.** Written before the hostile reviews. Some claims and severity labels below were later lowered or refuted. Reviewed version: [Firewall](../../advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md) and [Four VPN guides](../../advisories/03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md).

# Phase 2 - VPN ProxyVM (sys-vpn) / NetVM leak audit - Qubes R4.3

Scope: `qubes-core-agent-linux` @ `1dc2f83` (upstream base `a580132`) and `/srv/qubes-lab/reports/vpn-forum-guides/`. These findings come from reading the source and have not been reproduced live yet; each one ends with a deterministic check for the 4.3.2 lab (dom0: `qvm-run -u root -p <vm> '...'`).

## Summary

| # | Sev | Layer | Class | One-line |
|---|-----|-------|-------|----------|
| F1 | HIGH | R4.3 | fail-open | Stopping or restarting `qubes-firewall` deletes the enforcement tables. That includes the dom0 killswitch for sys-vpn, which sys-firewall enforces |
| F2 | HIGH | R4.3 | fail-open / boot race | Failures in the user firewall script are ignored. READY is still sent and forwarding starts |
| F3 | HIGH | R4.3 + guides | IPv6 leak | An IPv6-enabled ProxyVM forwards and masquerades IPv6 out of the uplink, outside an IPv4-only tunnel |
| F4 | HIGH | Guide 19141 | DNS leak / fail-open | The GUI "Limit outgoing" killswitch keeps DNS and ICMP open, so AppVM DNS reaches the ISP resolver when the tunnel is down |
| F5 | HIGH | Guide 35168 | IPv4 leak / rule clobbering | Re-attaching the uplink creates a new eth0 in the init netns. setup-ip then replaces the wg0 default route |
| F6 | MEDIUM | R4.3 | DNS leak / rule clobbering | `qubes-nmhook` ignores `down` and `dns-change`; `dnat-dns` is rebuilt on every uplink event |
| F7 | MEDIUM | R4.3 | conntrack bypass | The `qubes-nat-accel` flowtable offloads vif->uplink flows past killswitch rules inserted later |
| F8 | MEDIUM | Guide 38632 | boot-time race | The unit says `type=oneshot` (wrong case), so it runs as Type=simple and the script's `sleep 2s` opens a forwarding window |
| F9 | LOW | R4.3 | IPv6 fail-open (defense-in-depth) | `qubes-iptables` never loads `qubes-ipv6-disabled.nft` |
| F10 | LOW | Guide 19061 | rule clobbering / DNS | Legacy iptables recipe: PR-QBS no longer exists on R4.3 and the `set -e` handler aborts |

---

## F1 - qubes-firewall stop/restart removes all per-VM enforcement (HIGH, R4.3, fail-open)
**Evidence.** `qubesagent/firewall.py:405` calls `self.cleanup()` at the end of `main()`. `firewall.py:682-687`:
```
'delete table ip qubes-firewall\n'
'delete table ip6 qubes-firewall\n'
```
The base table that remains has an open forward policy (`network/qubes-ipv4.nft:22-27`, the same in `qubes-ipv6.nft:28-34`): `type filter hook forward priority filter; policy accept; ... oifgroup 2 counter drop`.
**Mechanism.** On SIGTERM (`systemctl stop|restart qubes-firewall`, package-upgrade try-restart, admin debugging) both `qubes-firewall` tables are deleted. The only remaining forward hook is `ip qubes forward`, and it accepts everything except traffic leaving toward vifs. dom0 `qvm-firewall sys-vpn ...` rules are enforced in sys-vpn's *upstream* (sys-firewall) as `ip saddr <sys-vpn-ip> jump qbs-...`. The killswitch that guides 19141:64-80 and 38632:312-335 call "safe outside sys-vpn" therefore disappears for the whole restart window, or indefinitely after `stop`. `setup-ip:271-273` admits this class ("prevent leaks when firewall will get stopped") but covers only the uplink-removal path.
**Impact.** While the window is open, a downstream VM, or a compromised sys-vpn, sends cleartext to any destination through sys-net. The ISP and the destinations see the user's real IP. Every qvm-firewall policy on that netvm stops applying, not just the VPN case.
**Fix (patch).** Keep enforcement in place on shutdown and make `init()` an atomic replace:
```diff
@@ def init(self):
-        nft_init = (
-            'table {family} qubes-firewall {{\n'
+        nft_init = (
+            'table {family} qubes-firewall {{}}\n'
+            'delete table {family} qubes-firewall\n'
+            'table {family} qubes-firewall {{\n'
@@ def cleanup(self):
-        nft_cleanup = (
-            'delete table ip qubes-firewall\n'
-            'delete table ip6 qubes-firewall\n'
-        )
+        # fail closed: drop per-VM jumps, keep "policy drop" forward chain
+        nft_cleanup = (
+            'flush chain ip qubes-firewall qubes-forward\n'
+            'flush chain ip6 qubes-firewall qubes-forward\n'
+        )
```
Operationally, avoid `systemctl restart qubes-firewall` on live netvms.
**Verify.** In sys-firewall, run `systemctl stop qubes-firewall; nft list chain ip qubes-firewall forward`. Fixed code shows the chain with `policy drop`; current code returns "No such file". With the VPN down, run `curl -m5 -so/dev/null -w '%{http_code}' http://1.1.1.1` in an AppVM behind sys-vpn: it must fail. Afterwards run `systemctl start qubes-firewall`.

## F2 - Killswitch script failures are silently ignored (HIGH, R4.3, fail-open / boot race)
**Evidence.** `firewall.py:106` runs `subprocess.call([d_script_path])` and `:113` runs `subprocess.call([user_script_path])`; neither checks the return code. `:350-354` then runs the user script and calls `self.sd_notify('READY=1')`. `vm-systemd/qubes-firewall.service:4-5` (`After=qubes-iptables.service`, `Before=qubes-network.service`) and `network-proxy-setup.sh:19` (`echo "1" > /proc/sys/net/ipv4/ip_forward`) complete the chain. The unit also has `ConditionPathExists=/var/run/qubes-service/qubes-firewall`.
**Mechanism.** The killswitches in 19141:135-141, the 35168:99-103 netns setup, and 19061:258-283 all live in `/rw/config/qubes-firewall-user-script`. If that script exits non-zero (an nft syntax error, a missing `nft add table`, `set -e` tripping, a guide written for iptables), qubes-firewall still reports READY. `qubes-network.service` then enables `ip_forward`, and downstream traffic follows the uplink default route. If the `qubes-firewall` service is not enabled in sys-vpn (35168:25-26 requires it), the script never runs at all.
**Impact.** The VPN qube looks configured but forwards cleartext from boot onward. AppVM traffic exits with the real ISP IP. There is no notification.
**Fix (patch).**
```diff
-                    subprocess.call([d_script_path])
+                    rc = subprocess.call([d_script_path])
+                    if rc != 0:
+                        self.log_error('{} failed ({}), blocking forwarding'.format(d_script_path, rc))
+                        self.run_nft('add rule ip qubes custom-forward iifgroup 2 drop\n'
+                                     'add rule ip6 qubes custom-forward iifgroup 2 drop\n')
```
Apply the same change to `run_user_script()`. Hardening: load killswitches with `nft -f file` so a bad file loads nothing (atomic), and verify the services with `qvm-service sys-vpn qubes-firewall on`.
**Verify.** In a clone of sys-vpn, make the user script `exit 1`, reboot, then run `systemctl is-active qubes-network; cat /proc/sys/net/ipv4/ip_forward`. Current behavior prints `active` and `1`. After the fix, `nft list chain ip qubes custom-forward` shows `iifgroup 2 drop`.

## F3 - IPv6 bypasses IPv4-only tunnels (HIGH, R4.3 default + guides, IPv6 leak)
**Evidence.** `qubes-ipv6.nft:4-7` (`masquerade`) and `:28-34` (forward `policy accept`, `oifgroup 2` drop only). `setup-ip:51-53` adds `add_default_route "$gateway6" "$INTERFACE"`. `network-proxy-setup.sh:21-24` writes `echo 1 > /proc/sys/net/ipv6/conf/all/forwarding`. Guide 38632:86-89 says only `redirect-gateway def1`, which is IPv4-only. The 19141 killswitch is marked "optional" (19141:129-141).
**Mechanism.** When IPv6 is enabled (`qvm-features sys-net ipv6 1` propagates downstream), sys-vpn gets a native IPv6 default route via eth0, IPv6 forwarding, and masquerade. An IPv4-only tunnel, or one without `::/0` in AllowedIPs, leaves AppVM IPv6 routed out of eth0, NATed to sys-vpn's real IPv6 address. Happy-eyeballs prefers IPv6, so dual-stack destinations leak first.
**Impact.** Websites and the ISP see the user's ISP IPv6 prefix. The ISP sees every IPv6 destination. A VPN qube that "works" for IPv4 leaks identity on IPv6.
**Fix.** dom0: `qvm-features sys-vpn ipv6 ''` unless the tunnel carries IPv6. In-VM, use family- and name-independent rules: `nft add rule inet user-vpn forward-filter meta oifgroup 1 drop` (the uplink is `group 1`, `setup-ip:42/99`). Upstream: add a service (e.g. `vpn-gateway`) that loads `oifgroup 1 drop` in `ip6 qubes forward`.
**Verify.** In sys-vpn, run `ip -6 route get 2001:4860:4860::8888`. It must not show `dev eth0` (or must be dropped). In an AppVM, `curl -6 -m5 https://ipv6.icanhazip.com` must fail or return the VPN IPv6.

## F4 - 19141 GUI killswitch allows DNS and ICMP; sys-vpn's own lookups go out in cleartext (HIGH, Guide 19141, DNS leak)
**Evidence.** 19141:49 says "This lets pass DNS requests to internal Qubes OS DNS servers and also ICMP". 19141:122-127 connects a random VPN from `rc.local`, so the tunnel comes up late. `qubes-setup-dnat-to-ns:33-48,123-129` DNATs `10.139.1.x` to the nameservers in sys-vpn's resolv.conf. `firewall.py:146,556` resolves `dsthost=` with `socket.getaddrinfo` inside the enforcing VM.
**Mechanism.** Until the tunnel is up, and whenever it drops, sys-vpn's resolv.conf points at the Qubes upstream (10.139.1.1). AppVM DNS is DNATed there, masqueraded to sys-vpn's IP, and leaves eth0. In sys-firewall it matches sys-vpn's `specialtarget=dns accept` and continues to sys-net and the ISP resolver. ICMP is accepted the same way. The in-VM `oifname eth0 drop` is optional. qubes-firewall in sys-vpn also resolves downstream AppVMs' `dsthost=` rules through this path at boot.
**Impact.** The ISP resolver and on-path observers see every hostname each AppVM queries, while the user believes the killswitch is on. ICMP reveals destination IPs. `dsthost` rules reveal configured hostnames, such as banks.
**Fix.** Use only the CLI variant, tightened to the tunnel tuple: `qvm-firewall sys-vpn reset; qvm-firewall sys-vpn add accept dst4=<EP>/32 proto=udp dstports=<PORT>; qvm-firewall sys-vpn add drop; qvm-firewall sys-vpn del --rule-no 0`. Make the in-VM `inet` `oifgroup 1 drop` mandatory, plus `iifgroup 2 udp/tcp dport 53 drop` unless the packet was DNATed to the VPN resolver (the 38632:144-153,220-221 pattern).
**Verify.** `qvm-firewall sys-vpn list` contains no `dns` or `icmp` rows. With the VPN down, an AppVM's `dig +time=2 +tries=1 example.com @10.139.1.1` times out. Concurrently, in sys-vpn, `timeout 20 tcpdump -ni eth0 -c1 port 53` captures 0 packets.

## F5 - 35168 netns killswitch clobbered by uplink re-attach (HIGH, Guide 35168, IPv4 leak / rule clobbering)
**Evidence.** 35168:76-92 runs `ip link set eth0 netns physical ... ip route add default dev wg0` with a hard-coded `PHYSICAL_IP` and `PHYSICAL_ROUTE`, only once, from the firewall user script (35168:99-103). `udev-qubes-network.rules:2` handles `ACTION=="add"` by running `systemctl restart ... qubes-network-uplink@%k.service`. `setup-ip:12-14` runs `ip -- route replace to unicast default via "$1" dev "$2" onlink`, called at `:49-53`.
**Mechanism.** A change of sys-vpn's netvm, a restart of the upstream sys-firewall, or any vif re-attach creates a fresh xen-netfront `eth0` in the *init* netns. udev starts `setup-ip add`, which *replaces* the default route (wg0 -> eth0) and DNS. The netns script does not re-run, and the init netns has no forward drop for eth0, so `ip qubes forward` accepts and masquerades. It also fails open if F2 applies (`qubes-firewall` not enabled).
**Impact.** All downstream IPv4 leaves in cleartext with the real IP until sys-vpn is rebooted. The netns design appears "rock solid", so the user has no reason to suspect a leak.
**Fix.** In sys-vpn, run `qvm-service sys-vpn disable-default-route on` (honored at `setup-ip:49`) so Qubes never installs a default route in the init netns. Add belt-and-braces `nft add rule inet user-vpn forward-filter oifgroup 1 drop` and `oifname eth0 drop`. Derive `PHYSICAL_*` from `qubesdb-read /qubes-ip` and `/qubes-gateway` instead of hard-coding them.
**Verify.** In dom0, run `qvm-prefs sys-vpn netvm ''; qvm-prefs sys-vpn netvm sys-firewall`. Then `qvm-run -u root -p sys-vpn 'ip route show default'` must print only `dev wg0`, and an AppVM `curl -m5 https://ifconfig.me` must return the VPN IP or fail.

## F6 - DNS DNAT not updated on tunnel down; `dnat-dns` rebuilt under user rules (MEDIUM, R4.3, DNS leak / rule clobbering)
**Evidence.** `qubes-nmhook:7` reacts only to `up`, `vpn-up`, `vpn-down` and `dhcp4-change`. `qubes-setup-dnat-to-ns:95-110` recreates the chain with `delete chain ip qubes dnat-dns`, then `type nat hook prerouting priority dstnat`. `setup-ip:181-185,264` calls it on every uplink add. Guide 35168:122 uses `flush chain qubes dnat-dns`; guide 19141:156 adds a second chain at the *same* `priority dstnat`.
**Mechanism.** NetworkManager WireGuard (19141) is a device connection, so its teardown emits `down`, not `vpn-down`, and that event is ignored. `dnat-dns` keeps pointing at the VPN resolver, so without a forward killswitch, queries go out eth0 in cleartext. In the other direction, every `up` or uplink add re-creates `dnat-dns`, which undoes the 35168 flush. Which of two equal-priority NAT chains binds first depends on hook registration order, not on configuration.
**Impact.** The ISP sees cleartext DNS (names) when a tunnel drops, or queries go to a resolver the user meant to replace (privacy-policy bypass).
**Fix (patch).**
```diff
-if [ "$2" = "up" ] || [ "$2" = "vpn-up" ] || [ "$2" = "vpn-down" ] || [ "$2" = "dhcp4-change" ]; then
+case "$2" in up|down|vpn-up|vpn-down|dhcp4-change|dhcp6-change|dns-change)
```
Close the `case` with `esac` in place of the final `fi`. Hardening: put user DNAT at `priority dstnat - 1` in a separate `inet` table and drop un-DNATed port-53 traffic in forward (38632 pattern).
**Verify.** In sys-vpn, run `nmcli con down <wg>; nft list chain ip qubes dnat-dns`. It must not list the VPN resolver.

## F7 - Flowtable offload bypasses killswitches inserted after the flow is established (MEDIUM, R4.3, conntrack bypass)
**Evidence.** `vif-route-qubes:129-143` creates `flowtable qubes-accel { hook ingress ... }` and `meta l4proto { tcp, udp } iifgroup 2 oifgroup 1 flow add @qubes-accel`. Guides never flush conntrack (19141:139-140, 38632:209-210).
**Mechanism.** Once a vif->eth0 flow is offloaded, its packets are NATed and transmitted from the ingress fast path, skipping the forward and postrouting hooks. A drop rule added later (from rc.local, at runtime, or after noticing a leak) never sees these flows; they continue until timeout or until the route is invalidated.
**Impact.** Long-lived TCP and UDP sessions started in a leak window (IM, SSH, WebSocket, QUIC) keep exposing the real IP after the user "enables" the killswitch.
**Fix.** After any killswitch load, run `conntrack -F` in sys-vpn, or `conntrack -D -s <appvm-ip>` per downstream VM. Upstream: skip `flow add` when a `vpn-gateway` or `disable-flow-offload` qubes-service is set.
**Verify.** `conntrack -L -o extended 2>/dev/null | grep -c OFFLOAD` in sys-vpn before and after `nft insert rule ip qubes custom-forward oifgroup 1 drop`. Offloaded flows still pass, and the rule's counter stays at 0 for them.

## F8 - 38632 ordering unit runs as Type=simple; `sleep 2s` opens a window (MEDIUM, Guide 38632, boot race)
**Evidence.** 38632:286 has `type=oneshot` (systemd keys are case-sensitive: unknown key, so the default `Type=simple`). 38632:283-284 has `Before=qubes-network.service` and `RequiredBy=`. 38632:201 runs `groupadd -rf qvpn; sync; sleep 2s` before the first `nft` call.
**Mechanism.** With Type=simple, `Before=` waits only for the fork, so `qubes-network.service` (ip_forward=1) and `qubes-network-uplink` (default via eth0) proceed while the script sleeps. Script failures also do not block anything.
**Impact.** For at least 2 s per boot, already-attached downstream VMs (sys-vpn restart, netvm swap) forward cleartext via eth0. The dom0 rule mitigates this only while F1 does not apply.
**Fix.** Unit: `Type=oneshot`, `RemainAfterExit=yes`, `DefaultDependencies=no`, `After=qubes-iptables.service`, `Before=network-pre.target qubes-network.service qubes-network-uplink.service`, `Wants=network-pre.target`, `RequiredBy=qubes-network.service`. Create the `qvpn` group in the template and load rules with a single `nft -f`.
**Verify.** `systemd-analyze verify /lib/systemd/system/qubes-vpn-firewall.service` (warns about `type`). `systemctl show -p Type qubes-vpn-firewall` prints `simple`. `journalctl -b -o short-monotonic -u qubes-vpn-firewall -u qubes-network` shows the ordering.

## F9 - `qubes-ipv6-disabled.nft` is never loaded (LOW, R4.3, IPv6 fail-open, defense-in-depth)
**Evidence.** `qubes-iptables:59` calls `start ipv4 && start ipv6`, but `:38` tests `if [ "$ipt" = "ip6tables" ] && [ -z "$ipv6_enabled" ]`. That is always false, and `:39` would point to `qubes-ip6tables-disabled.nft`, which is not installed (`Makefile:254-257` installs `qubes-ipv6-disabled.nft`). This is unmodified upstream code (`git blame`: a580132).
**Mechanism.** IPv6-disabled qubes get `qubes-ipv6.nft` (forward `policy accept`, input accepts ICMPv6 and DHCPv6 from the uplink) instead of the drop-all `qbs-filter`. Antispoof (`qubes-antispoof.nft:37-41`, no IPv6 `allowed` entries) still drops IPv6 that comes from vifs, so this is a lost layer, not a direct leak. It becomes exploitable if a VPN client or user enables IPv6 in the ProxyVM.
**Fix (patch).** `-    if [ "$ipt" = "ip6tables" ] && ...` becomes `+    if [ "$ipt" = "ipv6" ] && ...`.
**Verify.** In an IPv6-disabled qube, `nft list table ip6 qbs-filter` currently errors. After the fix it shows `policy drop` in both chains.

## F10 - Deprecated 19061 recipe on R4.3 (LOW, Guide 19061, rule clobbering / DNS)
**Evidence.** 19061:205 runs `iptables -t nat -F PR-QBS` under `set -e` (19061:188). R4.3 does not install `network/iptables`, the file that defines PR-QBS (`Makefile:254-257`: `.nft` only). 19061:56-58 polls `ping 1.1.1.1` before the VPN is up.
**Impact.** The up-handler aborts, so the VPN DNAT is never installed: the user gets either no tunnel (OpenVPN treats a failed `up` script as fatal) or DNS via the Qubes path. The ping probes go out in cleartext. **Fix:** use 38632. **Verify:** `iptables -t nat -L PR-QBS` returns "No chain".

## Note on 21125
The 10-line excerpt does not identify a root cause. Candidates are F1, F4, and rules applied to the wrong qube (38632:67 uses a disposable template, so the rules must go on `sys-vpn-inuse`). Triage with the F1 and F4 checks.

## Lab leak oracle (generic, deterministic)
In sys-vpn, with the tunnel deliberately down (`nmcli con down` / `pkill openvpn`), run `timeout 30 tcpdump -ni eth0 -c1 'not (host <EP> and udp port <PORT>)'` while an AppVM runs `curl -m5 http://1.1.1.1; curl -6 -m5 https://ipv6.icanhazip.com; dig +time=2 +tries=1 example.com`. Pass condition: tcpdump exits 124 having captured 0 packets.

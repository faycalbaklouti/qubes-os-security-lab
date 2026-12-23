# Bug-Class Sweep Checklist: Q44-G-0145

Chunk: `Q44-G-0145` | Tree: `r44` | Class: `G` | 11 files, 485 lines, 16 functions (all 11 files byte-identical to `r43`).

## a. C memory & integer safety
- **Checked:** All 11 files in this chunk (`30-qubes-external-ip`, `network-manager-prepare-conf-dir`, `qubes-antispoof.nft`, `qubes-fix-nm-conf.sh`, `qubes-iptables`, `qubes-ipv4.nft`, `qubes-ipv6-disabled.nft`, `qubes-ipv6.nft`, `qubes-nmhook`, `qubes-setup-dnat-to-ns`, `qvm-connect-tcp`).
- **Findings:** No C/C++ source code exists in this chunk (all files are POSIX `sh`, `bash`, `python3`, or `nft` rulesets). The only integer range check is Bash arithmetic in `qvm-connect-tcp:16-18` (`[[ "$1" -ge 1 ]] && [[ "$1" -le 65535 ]]`), which runs strictly client-side inside the untrusted source VM and does not cross a Qubes trust boundary (target VMs enforce strict C `validate_port()` in `qubes-core-qrexec/libqrexec/exec.c`; see item `e`).

## b. Shared memory & double-fetch
- **Checked:** QubesDB reads/writes and file/D-Bus reads across `30-qubes-external-ip:4,7`, `qubes-iptables:33-34`, and `qubes-setup-dnat-to-ns:36,52-63,87-94,111,135-142,154`.
- **Findings:** No Xen grant/vchan/X11 shared-memory code exists in this chunk. Minor TOCTOU/redundancy observations with no cross-boundary security impact:
  - `qubes-setup-dnat-to-ns:84,111,154` calls `get_dns_resolved()` twice (passing the first result as an unused parameter `dns` to `install_firewall_rules(dns)` and re-calling `get_dns_resolved()` at line 111).
  - `qubes-setup-dnat-to-ns:135-151` compares `nft list chain ip qubes dnat-dns` against the newly built rules before atomically replacing the chain (`add table`/`add chain`/`delete chain`/recreate in one `nft` transaction).
  - `qubes-iptables:33-34` reads dom0-controlled QubesDB keys `/qubes-ip6` and `/qubes-netvm-gateway6` once at boot before `network-pre.target`.

## c. Path, filename & filesystem safety
- **Checked:** `network-manager-prepare-conf-dir:8-38`, `qubes-fix-nm-conf.sh:2-21`, `qubes-iptables:22-46`, `qubes-setup-dnat-to-ns:36,144`.
- **Findings:**
  - `network-manager-prepare-conf-dir:8-14` migrates root-owned `/etc/NetworkManager/system-connections` to `/rw/config/NM-system-connections` and symlinks it; lines 17-29 iterate `"$NM_CONFIG_DIR"/*.nmconnection` (quoted) and check `/sys/class/net/$intf` before running `sed -i`. No untrusted cross-boundary input reaches `interface-name=` (it comes from local PCI/USB netdev names, not Wi-Fi SSIDs), and in Qubes VMs local root is not a cross-qube boundary.
  - `qubes-fix-nm-conf.sh:2-21` edits `/etc/NetworkManager/NetworkManager.conf` only during package post-install in TemplateVM/StandaloneVM.
  - `qubes-iptables:31,39,42` constructs paths strictly from fixed literal `IPTABLES_DATA_DIR=/etc/qubes` and caller-fixed `ipv4`/`ipv6`.
  - `qubes-setup-dnat-to-ns:36,144` reads fixed paths `/etc/resolv.conf` and `/run/qubes-service/qubes-firewall`.

## d. Protocol framing & escaping
- **Checked:** nftables rule generation in `qubes-setup-dnat-to-ns:87-130`, `sed` patterns in `network-manager-prepare-conf-dir:18,26,28,37-38` and `qubes-fix-nm-conf.sh:5,8,14,17,20`, and `socat` address formatting in `qvm-connect-tcp:39`.
- **Findings:**
  - `qubes-setup-dnat-to-ns:45,82,92` passes every DNS IP from `/etc/resolv.conf`, `systemd-resolved` D-Bus byte tuples, and QubesDB through `ipaddress.IPv4Address(...)` before interpolating into nftables rules (`lines 119-120, 127-128`), and executes `nft` directly via `os.execvp("nft", ("nft", "--", ...))` with no shell. No nftables syntax injection is possible.
  - `qvm-connect-tcp:39` interpolates `$DOMAIN` and `$PORT` into `socat` `EXEC:"qrexec-client-vm \'$DOMAIN\' qubes.ConnectTCP+$PORT"` without escaping single quotes, backslashes, or commas, and `qvm-connect-tcp:17` evaluates Bash arithmetic on `$1`. Because `qvm-connect-tcp` is only a local client-side CLI helper inside the untrusted source VM (never invoked by dom0 or across qrexec), this is purely intra-VM and not a cross-boundary defect (previously assessed and retracted as `XSW-11`).
  - `network-manager-prepare-conf-dir:28` interpolates `$intf` and `$new_intf` unescaped into `sed -i "s/^interface-name=$intf/interface-name=$new_intf/"`; intra-VM only, no untrusted network input.

## e. Command & option injection (Shell/C/Python)
- **Checked:** All shell scripts (`30-qubes-external-ip`, `network-manager-prepare-conf-dir`, `qubes-fix-nm-conf.sh`, `qubes-iptables`, `qubes-nmhook`, `qvm-connect-tcp`) and Python subprocess calls (`qubes-setup-dnat-to-ns:135-136,145-151`).
- **Findings:**
  - `30-qubes-external-ip:3-4,7`: `$1` follows `dev` in `/sbin/ip addr show dev "$1"` and is quoted; `qubesdb-write /qubes-netvm-external-ip "$INET"` lacks `--` before `"$INET"`, but `ip addr show` lines matching `inet` begin with leading whitespace, `$1` comes from local root NetworkManager, and no dom0 or cross-qube consumer reads `/qubes-netvm-external-ip`.
  - `qubes-nmhook:7-19`: `$2` is quoted in all `[ "$2" = ... ]` tests; `$1` is unused; fixed command paths invoked.
  - `qubes-iptables:24-68`: `$1` is matched against a fixed `case` (`start`); `start` receives hardcoded `ipv4` and `ipv6`.
  - `qubes-setup-dnat-to-ns:135-151`: all external commands (`nft`, `systemctl`) use argv lists with no shell.
  - `qvm-connect-tcp:17,39`: Bash arithmetic evaluation and `socat` `EXEC:` interpolation exist locally on user-supplied `$1`, but run strictly inside the untrusted client VM with no cross-boundary exposure.

## f. Policy, authorization & state machine
- **Checked:** Service ordering and rule selection across `qubes-antispoof.nft` (`qubes-antispoof.service`), `qubes-iptables` (`qubes-iptables.service`), `qubes-ipv4.nft`, `qubes-ipv6.nft`, `qubes-ipv6-disabled.nft`, `qubes-nmhook`, and `qubes-setup-dnat-to-ns`, plus interactions with `qubesagent/firewall.py` and `network/vif-route-qubes`.
- **Findings:**
  - **LEAD Q44-G-0145-02 (`qubes-iptables:38`):** `start()` checks `[ "$ipt" = "ip6tables" ] && [ -z "$ipv6_enabled" ]` while line 59 invokes `start ipv4 && start ipv6`. Consequently `qubes-ipv6-disabled.nft` is never loaded; default IPv6-disabled qubes always load `qubes-ipv6.nft` (known duplicate of `QubesOS/qubes-issues#11375` / `QubesOS/qubes-core-agent-linux#710`).
  - **LEAD Q44-G-0145-04 (`qubes-setup-dnat-to-ns:112-151`):** `install_firewall_rules()` atomically replaces `table ip qubes chain dnat-dns` on DNS changes or transition to `drop` mode without purging existing port-53 `conntrack` entries, leaving open UDP/53 sockets and TCP/53 streams pinned to the old upstream resolver (known duplicate of `QubesOS/qubes-issues#11376` / `QubesOS/qubes-core-agent-linux#711`).
  - `qubes-setup-dnat-to-ns:80-81` (`get_dns_resolved`) prefers global `ifindex == 0` entries from `/etc/resolv.conf` (`ResolvConfMode=foreign` due to `nm-30-qubes.conf` `rc-manager=file`) over per-interface VPN DNS entries; known functional/VPN-configuration bug (`QubesOS/qubes-issues#9582`), not triggered by an untrusted qube under defaults.
  - `qubes-antispoof.service` and `qubes-iptables.service` both order `Before=network-pre.target` with `qubes-iptables` requiring `qubes-antispoof`, preventing pre-firewall network bringup on boot.

## g. Network & firewall (bidirectional check)
- **Checked:** Every hook, priority, policy, interface group (`iifgroup 2`, `oifgroup 2`, `iifgroup 1`, group 0), set (`@downstream`, `@allowed`), protocol rule (IPv4, IPv6, ICMP, ICMPv6, UDP 68, UDP 546, DNS 53), conntrack state rule, and NAT rule across `qubes-antispoof.nft`, `qubes-ipv4.nft`, `qubes-ipv6.nft`, `qubes-ipv6-disabled.nft`, and `qubes-setup-dnat-to-ns`, verified with `nft --debug=netlink -c`.
- **Findings:**
  - **Downstream `iifgroup 2` -> `oifgroup 2` (peer qube) and `iifgroup 2` -> `oifgroup 1` (external internet), and `iifgroup 1` (upstream) -> `oifgroup 2` (downstream) via `ct state related` (NEW — LEAD Q44-G-0145-01):**
    - `qubes-ipv4.nft:26-27` and `qubes-ipv6.nft:32-33` place `ct state related,established accept` **ahead of** `oifgroup 2 counter drop` (and `qubesagent/firewall.py:661` similarly places `ct state established,related accept` ahead of `jump qubes-forward`).
    - Linux `nf_conntrack` (`icmp_error_message()` / `icmpv6_error_message()`) classifies an ICMP/ICMPv6 error packet as `IP_CT_RELATED` / `IP_CT_RELATED_REPLY` by matching ONLY the embedded inner IP+L4 header against the conntrack table, **without validating the outer IP `saddr` or `daddr`**.
    - Three concrete cross-boundary bypasses result on default Qubes OS installations:
      1. **Inter-qube isolation bypass (`AppVM A -> AppVM B`, zero firewall exceptions needed):** AppVM A pings `sys-firewall` (`qubes-ipv4.nft:16` / `qubes-ipv6.nft:21` allows ICMP/ICMPv6 unconditionally even under `qvm-firewall policy drop`), creating an un-NAT'd conntrack entry, then sends ICMP/ICMPv6 error packets with `outer_daddr = AppVM B` embedding its own ping tuple plus arbitrary payload bytes. `sys-firewall` marks them `IP_CT_RELATED_REPLY`, skips `oifgroup 2 counter drop` and `jump qubes-forward`, does not rewrite `outer_daddr` (`IPS_NAT_MASK == 0`), and delivers them directly to `vifB.0` (AppVM B). Also lets AppVM A inject forged ICMP errors (PMTU blackhole / Dest Unreachable) into an uncompromised peer AppVM B if A knows an active tuple of B.
      2. **Outbound `qubes-firewall` bypass (`Firewalled AppVM A -> arbitrary blocked internet IP`):** If AppVM A has even one allowed non-DNS external destination (standard "Limit outgoing connections" setup), AppVM A embeds the inverted ORIGINAL tuple of that masqueraded (`IPS_SRC_NAT`, `!IPS_DST_NAT`) flow in ICMP/ICMPv6 errors addressed to any blocked external IP. Both `sys-firewall` and `sys-net` classify the packet as `IP_CT_RELATED` (`dir = ORIGINAL`), bypass `jump qubes-forward`, leave `outer_daddr` untouched (`IPS_DST_NAT == 0`), masquerade `outer_saddr`, and forward it to the blocked external IP (and allow a matching `IP_CT_RELATED_REPLY` return channel back into AppVM A).
      3. **Upstream-to-firewalled-downstream bypass (`Compromised sys-net -> firewalled AppVM B`):** Using any un-NAT'd local outbound flow originated by `sys-firewall` itself (e.g., `qubes-firewall` DNS resolution or `qubes-updates-proxy`), compromised `sys-net` sends ICMP/ICMPv6 errors with `outer_daddr = AppVM B`, matching `IP_CT_RELATED_REPLY` in `sys-firewall` and bypassing `oifgroup 2 counter drop` into `vifB.0`.
  - **Upstream non-vif (`iifgroup 1` / group 0) -> non-vif forwarding (Known — LEAD Q44-G-0145-03):**
    - `qubes-ipv4.nft:23` and `qubes-ipv6.nft:29` set `chain forward` to `policy accept` and only drop `oifgroup 2`, allowing a compromised upstream NetVM to forward unsolicited IPv4/IPv6 packets into non-vif interfaces (VPN tunnels, secondary NICs, bridges). Coupled with `qubes-setup-dnat-to-ns:127-128` lacking `iifgroup 2`, upstream packets to `10.139.1.1/10.139.1.2:53` are also DNAT'd and forwarded. Known duplicate of `QubesOS/qubes-issues#11320` / `QubesOS/qubes-core-agent-linux#705`.
  - **IPv4/IPv6 anti-spoofing symmetry (`qubes-antispoof.nft:1-42`):** Verified clean in both directions: `iifgroup 2` checks `iifname . saddr @allowed` with default drop; non-`iifgroup 2` drops `saddr @downstream` at `priority raw` (-300, before conntrack -200). IPv6 link-local spoofing from `iifgroup 2` is blocked because `@allowed` contains only assigned global/ULA addresses.
  - **IPv6 `icmpv6 type` extension header check (`qubes-ipv6.nft:11-12`):** Verified via `nft --debug=netlink -c` that `qubes-ipv6.nft:11-12` compiles to `meta load l4proto` (NOT `ip6 nexthdr`), so IPv6 extension-header smuggling (like the `qubesagent/firewall.py` `ip6 nexthdr` bug in PR#714) does NOT bypass `_icmpv6`.
  - **IPv4/IPv6 `input` chain symmetry (`qubes-ipv4.nft:10-20`, `qubes-ipv6.nft:16-26`):** `qubes-ipv4.nft` drops downstream UDP/68 (DHCP) before `ct state related,established`; `qubes-ipv6.nft` routes `iifgroup 2` to `_icmpv6` before allowing link-local DHCPv6 UDP/546 and drops `nd-router-advert`/`nd-redirect`, and `qubes-antispoof.nft` already drops downstream `fe80::/64`. However, when IPv6 is disabled by default, `qubes-iptables:38` wrongly loads `qubes-ipv6.nft` instead of `qubes-ipv6-disabled.nft`, exposing `eth0` to upstream RAs and DHCPv6 (LEAD Q44-G-0145-02).
  - **`qvm-connect-tcp:39` wildcard bind:** `socat TCP-LISTEN:"$LOCALPORT"` binds `0.0.0.0` rather than `127.0.0.1`, but `qubes-ipv4.nft:10-20` (`input` `policy drop`, `iifgroup 2` reject) blocks non-loopback ingress under default rules.

## h. Error paths & resource exhaustion
- **Checked:** Failure paths in `qubes-iptables:24-66`, `qubes-setup-dnat-to-ns:35-74,88-94,134-151`, `qubes-nmhook:7-19`, `30-qubes-external-ip:2-8`, `network-manager-prepare-conf-dir:9-39`, `qvm-connect-tcp:19-44`.
- **Findings:**
  - `qubes-iptables:42,46-52` returns non-zero if a ruleset file is missing or `nft -f` fails; note that `qubes-iptables.service` fails cleanly rather than continuing silently.
  - `qubes-setup-dnat-to-ns:53-74` catches specific `DBusException` errors (`NoReply`, `ServiceUnknown`, `NameHasNoOwner`, `NoSuchUnit`, `org.freedesktop.systemd1.*`) and falls back to `/etc/resolv.conf`; other unexpected D-Bus errors raise and abort before modifying `dnat-dns` (existing chain remains intact).
  - `qubes-setup-dnat-to-ns:95-105,151` executes `add`/`delete`/recreate of `dnat-dns` in a single atomic `nft` call, avoiding any transient fail-open window.
  - No untrusted-qube-triggered unbounded memory/CPU/FD exhaustion found in these scripts; in `sys-net`, a rogue DHCP server cycling DNS servers rapidly could trigger repeated `try-restart qubes-updates-proxy.service` via `qubes-nmhook:15`, though `qubes-updates-proxy` is normally disabled in `sys-net` (runs in `sys-firewall`/`sys-whonix`) unless user-enabled.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (advisories, proofs, `docs/submissions.md`, `verification/adversarial-review/`).
- **Results:**
  - `QSB-004` (IPv6 default allow) and `QSB-056` / `CVE-2019-14899` (anti-spoofing): `qubes-antispoof.nft` correctly implements bidirectional anti-spoofing (`@allowed` + `@downstream`), and `qubes-ipv6.nft` has `input policy drop`. However, `qubes-iptables:38` re-introduced loading `qubes-ipv6.nft` when IPv6 is disabled, and `qubes-ipv4.nft:26`/`qubes-ipv6.nft:32` still accept `ct state related` ahead of `oifgroup 2 counter drop`.
  - **LEAD Q44-G-0145-01 (`qubes-ipv4.nft:26`, `qubes-ipv6.nft:32` — ICMP/ICMPv6 `ct state related` bypass of inter-qube isolation and `qubes-firewall`):** **NEW** — zero matches in `history.tsv` or `ref/tracker/`.
  - **LEAD Q44-G-0145-02 (`qubes-iptables:38` — `ip6tables` typo never loads `qubes-ipv6-disabled.nft`):** **Duplicate** of `ADV:49` section 3, `QubesOS/qubes-issues#11375`, and open PR `QubesOS/qubes-core-agent-linux#710`.
  - **LEAD Q44-G-0145-03 (`qubes-ipv4.nft:23`, `qubes-ipv6.nft:29` — `forward policy accept` allowing upstream-to-non-vif forwarding):** **Duplicate** of `ADV:03-MEDIUM-user-created-vpn-qube-upstream-forwarding`, `QubesOS/qubes-issues#11320`, and open PR `QubesOS/qubes-core-agent-linux#705`.
  - **LEAD Q44-G-0145-04 (`qubes-setup-dnat-to-ns:112-151` — stale port-53 conntrack flows surviving DNS changes / drop mode; missing `iifgroup 2` on `dnat-dns`):** **Duplicate** of `ADV:49` section 4, `QubesOS/qubes-issues#11376`, and open PR `QubesOS/qubes-core-agent-linux#711` (and `iifgroup 2` interaction noted in `ADV:03` / `#11320`).
  - `qvm-connect-tcp` (`XSW-11`): previously reviewed and retracted in `verification/adversarial-review/07-second-pass-hostile-review.md` as client-side intra-VM only.

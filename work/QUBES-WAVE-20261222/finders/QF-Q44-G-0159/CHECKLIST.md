# Bug-Class Sweep Checklist - Chunk Q44-G-0159

Target: `qubes-core-agent-linux/qubesagent/firewall.py:1-702` (tree `r44`; identical in `r43`).
All 36 functions plus module-level imports/exceptions (`1-45`), class constants (`413-416`), and entrypoint guard (`690-702`) were inspected in source order.

## a. C memory & integer safety
- **Checked:** Full file (`firewall.py:1-702`), imports (`firewall.py:24-37`). Pure Python 3; no `ctypes`, C extensions, `struct` packing, or manual memory buffers.
- **Numeric / type comparison checks:**
  - `FirewallWorker.is_blocked` (`firewall.py:250-252`): compares `dstports` range bounds (`rule_port_range[0] <= con_dport <= rule_port_range[1]`) as **strings** instead of integers (lexicographical bug, e.g., `'80'` is not `<= '443'` and `'18080'` is not between `'2000'` and `'20000'`). Recorded in **LEAD Q44-G-0159-03**.
  - `FirewallWorker.is_blocked` (`firewall.py:271`): calls `int(con_dport) != 53` without handling `None` (masked today only because `conntrack_get_connections:230` drops portless entries).
  - `FirewallWorker.update_handled` (`firewall.py:190-195`): safely catches `(TypeError, ValueError)` on `int(cnt)`.
  - `FirewallWorker.update_dns_info` (`firewall.py:175`): off-by-one integer boundary `len(path) > 64` vs `qubes-core-qubesdb/client/qdb-client.c:368` (`strlen(path) >= QDB_MAX_PATH` where `QDB_MAX_PATH = 64`), plus no check for `QDB_MAX_DATA` (`3072` in `daemon/db-cmds.c:127`). Recorded in **LEAD Q44-G-0159-02**.

## b. Shared memory & double-fetch / TOCTOU
- **Checked:** All QubesDB reads/writes (`get_connected_ips:84-88`, `read_rules:115-135`, `update_dns_info:157-182`, `update_handled:184-195`, `list_targets:197-198`, `log_error:286`, `main:355-402`), DNS resolution (`resolve_dns:137-154`, `prepare_rules:556-561`), and `/etc/resolv.conf` reads (`dns_addresses:333-342`, `prepare_rules:600`, `is_blocked:241`).
- **Findings:**
  - QubesDB rule publication protocol (`qubes-core-admin/qubes/vm/mix/net.py:511-521` writes all `/qubes-firewall/<ip>/*` entries and then writes `/qubes-firewall/<ip> = ""`, which `main:400` watches) avoids partial-rule reads during normal dom0 updates, though an initial `list_targets()` scan at boot (`main:359`) could observe a concurrent dom0 update if racing with `reload_firewall_for_vm` (mitigated because the final watch event triggers a re-read).
  - `NftablesWorker.prepare_rules` (`firewall.py:556-561`) calls `resolve_dns(rule['dsthost'], family)` separately for every rule referencing the same hostname and overwrites `ret_dns[rule['dsthost']] = dsthosts`. Round-robin or attacker-controlled DNS can return different IPs across rules, desynchronizing `is_blocked()` (`firewall.py:266`) and `/dns/<source>/<host>` from the earlier nftables rule. Recorded in **LEAD Q44-G-0159-03**.
  - `FirewallWorker.dns_addresses` is read once in `prepare_rules:600` (for `@dns-addr`) and re-read from `/etc/resolv.conf` inside `is_blocked:241` for every conntrack connection; minor TOCTOU window if `/etc/resolv.conf` changes mid-eviction.
  - `apply_rules_family` (`firewall.py:630-635`) resolves `dsthost` DNS before flushing an existing `qbs-<ip>` chain, leaving stale permissive rules active throughout slow DNS resolution. Recorded in **LEAD Q44-G-0159-07**.

## c. Path, filename & filesystem safety
- **Checked:** `is_custom_persist_enabled:90-92`, `run_firewall_dir:94-106`, `run_user_script:108-113`, `dns_addresses:335`, `sd_notify:60-68`, `update_dns_info:168-182`.
- **Findings:**
  - Filesystem paths (`/var/run/qubes-service/custom-persist`, `/etc/qubes/qubes-firewall.d`, `/rw/config/qubes-firewall.d`, `/rw/config/qubes-firewall-user-script`, `/etc/resolv.conf`) are root/admin-owned inside the ProxyVM/NetVM itself; no untrusted guest controls filenames or symlinks there.
  - QubesDB key path `/dns/{source}/{host}` (`firewall.py:171-182`): `len(path) > 64` misses the exact 64-byte boundary (`strlen(path) >= 64` in `qdb-client.c:368`), crashing `update_dns_info` and `qubes-firewall`. Recorded in **LEAD Q44-G-0159-02**.

## d. Protocol framing & escaping
- **Checked:** `read_rules:115-135`, `conntrack_get_connections:206-235`, `dns_addresses:333-342`, `chain_for_addr:424-427`, `create_chain:439-464`, `update_connected_ips:466-499`, `prepare_rules:501-617`, `init:650-680`.
- **Findings:**
  - `dns_addresses` (`firewall.py:333-342`) parses `/etc/resolv.conf` with `line.split(' ')[1]` and only checks `line.count('.') == 3` or `line.count(':')`, without `ipaddress.ip_address()` validation. Link-local IPv6 RDNSS entries (`fe80::1%eth0`) or multi-space lines (`nameserver  <redacted-ip>`) produce invalid nftables syntax in `prepare_rules:606` (verified via `nft -c`), and tab-delimited `nameserver\t<redacted-ip>` raises uncaught `IndexError`. Recorded in **LEAD Q44-G-0159-05**.
  - `conntrack_get_connections` (`firewall.py:218-233`) parses `conntrack -L` with `line.decode().split(' ')`, skips any entry lacking `dport=` (all ICMP/ICMPv6/GRE/ESP flows), never extracts `type=` for ICMP/ICMPv6, and ignores reply-tuple post-DNAT destination addresses. Recorded in **LEAD Q44-G-0159-03**.
  - `prepare_rules` (`firewall.py:595-597`) emits invalid nftables syntax `icmp dport 53` when `proto=icmp` is combined with `specialtarget=dns` (verified via `nft -c`). Recorded in **LEAD Q44-G-0159-06**.
  - `read_rules:130` (`dict(elem.split('=') for elem in rule.split(' '))`): dom0 (`qubes-core-admin/qubes/firewall.py:41`) restricts rule values to safe ASCII characters without spaces, newlines, or `=`. Not guest-controllable.

## e. Command & option injection (Shell/C/Python)
- **Checked:** Every `subprocess` call in the chunk:
  - `run_firewall_dir` (`firewall.py:106`): `subprocess.call([d_script_path])` (argv list, no shell).
  - `run_user_script` (`firewall.py:113`): `subprocess.call([user_script_path])` (argv list, no shell).
  - `conntrack_drop` (`firewall.py:201-204`): `subprocess.run(['conntrack', '-D', '--src', src, '--dst', con[1], '--proto', con[0], '--dport', con[2]], ...)` (argv list, no shell; values from dom0 QubesDB and kernel `conntrack -L` output).
  - `conntrack_get_connections` (`firewall.py:209-212`): `subprocess.Popen(['conntrack', '-L', '--family', f'ipv{family}', '--src', source], ...)` (argv list, no shell).
  - `log_error` (`firewall.py:293-301`): `subprocess.check_output(['runuser', '-u', user, '--', 'notify-send', '-t', '8000', '--icon=network-error', msg], env=...)`. Missing `--` before `msg`, but all callers (`handle_addr:314, 320, 328`) pass strings starting with `'Failed to ...'`, so `msg` cannot start with `-`. Fixed `PATH`, `DISPLAY`, `DBUS_SESSION_BUS_ADDRESS`.
  - `run_nft` (`firewall.py:431-435`): `subprocess.Popen(['nft', '-f', '/dev/stdin'], ...)` (argv list, no shell; nftables syntax validation gaps are in callers `dns_addresses`/`prepare_rules`).
- **Findings:** No shell/command/option injection across trust boundaries.

## f. Policy, authorization & state machine
- **Checked:** `handle_addr:309-331`, `main:344-405`, `prepare_rules:501-617`, `apply_rules_family:619-642`, `create_chain:439-464`, `cleanup:682-687`.
- **Findings:**
  - `prepare_rules` (`firewall.py:569-574`): `if rule.get('specialtarget', None) == 'dns': if dstports not in ('53', None): continue` silently drops any rule combining `specialtarget=dns` with a port range containing 53 (such as `1-1024` or `53-54`), failing open on `drop` rules ahead of `accept`. Recorded in **LEAD Q44-G-0159-06**.
  - `main` (`firewall.py:354-362`): sends `sd_notify('READY=1')` (allowing `qubes-network.service` to enable IP forwarding) before running initial `handle_addr()` and `update_connected_ips(4)`/`update_connected_ips(6)`. Recorded in **LEAD Q44-G-0159-07**.
  - `main` (`firewall.py:364-371`): `SIGHUP` reload refreshes per-VM chains via `handle_addr()` but does not refresh `update_connected_ips(4)`/`update_connected_ips(6)`.
  - `main:405` -> `cleanup:682-687`: clean `SIGTERM` deletes `table ip/ip6 qubes-firewall` while base `qubes-ipv4.nft`/`qubes-ipv6.nft` forward policy is `accept`, failing open during service stop/restart. Recorded in **LEAD Q44-G-0159-08**.
  - Stale chains and duplicate jump rules: `qubes-firewall` never deletes a `qbs-<ip>` chain or its `qubes-forward` jump when a qube disconnects/stops, and after an unclean crash restart (`self.chains` reset to empty while kernel table persists), `init()` and `create_chain()` append duplicate rules to `forward` and `qubes-forward` (previously noted in `ADV:78` and `exp-11352-order-2026-12-14.md`).

## g. Network & firewall (both directions, IPv4/IPv6 symmetry, conntrack, fail-open)
- **Downstream guest (`vif*`) -> `sys-firewall` / peer qube / Internet:**
  - **CRITICAL NEW DEFECT (`firewall.py:661` + `network/qubes-ipv4.nft:26` / `network/qubes-ipv6.nft:32`):** Unconditional `ct state established,related accept` placed before `jump qubes-forward` (and before `oifgroup 2 counter drop` in `qubes-ipv4.nft`/`qubes-ipv6.nft`) lets a downstream qube forge ICMP/ICMPv6 error packets referencing a peer qube's conntrack entry (Linux `nf_conntrack_inet_error()` verifies `outer_daddr == ct->tuplehash[dir].tuple.dst` but never checks `outer_saddr` or `iif`). Matching the peer's `REPLY` tuple (`outer_daddr = sys-firewall gateway IP`) causes `nf_nat_icmp_reply_translation` in `PRE_ROUTING` to rewrite `outer_daddr` to the peer qube's IP and forward the attacker's packet directly across `vifA -> vifB` (breaking inter-qube isolation and bypassing `qubes-firewall`). Matching the peer's `ORIGINAL` tuple (`outer_daddr = remote R`) lets even a 100%-firewalled `policy=drop` qube bypass `qubes-firewall` and send arbitrary ICMP-error payloads to `R` on the Internet (SNAT'd to `sys-firewall`'s IP). Recorded in **LEAD Q44-G-0159-01**.
  - **IPv4/IPv6 asymmetry (`firewall.py:544-550`):** IPv4 uses `ip protocol <proto>`, while IPv6 uses `ip6 nexthdr <proto>` instead of `meta l4proto`, allowing IPv6 extension headers (e.g. PadN Destination Options) to bypass IPv6 `drop proto=...` rules. Recorded in **LEAD Q44-G-0159-04**.
  - **IPv4/IPv6 asymmetry (`firewall.py:244-246`, `266`, `271`, `577-581`):** `is_blocked()` does not map IPv6 `proto='icmp'` to `con_proto='icmpv6'`, does not canonicalize IPv6 strings from `/etc/resolv.conf` before set membership checks, and ignores `icmptype`. `qubes-core-admin` writes numeric `icmptype` to both IPv4 and IPv6 without translating ICMPv4 vs ICMPv6 type numbers.
  - **Conntrack revocation gaps (`firewall.py:200-277`):** String port-range compare, dropped portless protocols (ICMP/ICMPv6/GRE/ESP), unconditional `--dport` in `conntrack_drop`, pre-DNAT vs post-DNAT mismatch on `specialtarget=dns` and `dst4=<upstream_dns>` in `sys-net`/VPN ProxyVMs, missing `con_proto in ('tcp', 'udp')` check on `specialtarget=dns`, and `ret_dns` overwrite on duplicate `dsthost` rules. Recorded in **LEAD Q44-G-0159-03**.
  - **DNS / `systemd-resolved` desync (`firewall.py:333-342` vs `network/qubes-setup-dnat-to-ns:50-82`):** `qubes-setup-dnat-to-ns` reads upstream DNS from `systemd-resolved` DBus, while `dns_addresses()` only reads `/etc/resolv.conf` (e.g. `127.0.0.53`), breaking `@dns-addr` alignment when `systemd-resolved` is enabled. Recorded in **LEAD Q44-G-0159-05**.
  - **Anti-spoofing (`firewall.py:466-499` + `network/qubes-antispoof.nft`):** `qubes-antispoof.nft` enforces per-interface `iifname . ip saddr @allowed` on `iifgroup 2` at `prerouting` priority `-300`; `update_connected_ips` adds `iifname != "vif*" saddr {ips} drop` in `prerouting` and `oifname != "vif*" daddr {ips} drop` in `postrouting` (priority `-300`). Verified that `nft` accepts duplicate elements in sets (`nft -c` rc=0). Noted that `qubes-core-admin/qubes/vm/mix/net.py:549-558` populates `/connected-ips` from `vm.visible_ip` rather than `vm.ip`, leaving `vm.ip` uncovered in `postrouting` when `net.fake-ip` is enabled (outside this chunk, in `qubes-core-admin`).
- **Upstream NetVM / non-`vif*` -> `sys-firewall` / downstream qubes:**
  - `update_connected_ips` (`firewall.py:478-481`) blocks upstream NetVMs from spoofing downstream IPs (`iifname != "vif*" saddr @connected_ips drop`), matching QSB-056, except during the boot window between `sd_notify('READY=1')` (`firewall.py:354`) and `update_connected_ips()` (`firewall.py:361-362`), or indefinitely if `handle_addr()` crashes during startup (`LEAD 02`, `LEAD 07`).
  - `NftablesWorker.init` (`firewall.py:662`): `meta iifname != "vif*" accept` accepts all non-`vif*` forwarded traffic; in user-created VPN ProxyVMs (`eth0 -> tun0`/`wg0`) combined with `qubes-ipv4.nft`'s `forward { policy accept; }`, a compromised upstream NetVM can forward packets into the VPN tunnel (already tracked as `ADV:03` / `qubes-issues#11320` / `PR #705`, retracted as non-default in `RETRACTED-06`).
  - Upstream NetVM / authoritative DNS attacks on `qubes-firewall` control plane: `update_dns_info` QubesDB crash (`LEAD 02`), RDNSS link-local `%iface` fail-open (`LEAD 05`), blocking `resolve_dns` DoS (`LEAD 07`).

## h. Error paths & resource exhaustion
- **Checked:** `handle_addr:309-331`, `update_dns_info:157-182`, `apply_rules_family:619-642`, `main:344-405`, `sd_notify:57-71`, `resolve_dns:137-154`.
- **Findings:**
  - `update_dns_info:173-182` + `apply_rules_family:636` + `handle_addr:313-330`: uncaught `qubesdb.Error` on `>=3072`-byte DNS RRset or `==64`-byte path skips `conntrack_drop` and crashes `qubes-firewall`; systemd restarts it (`Restart=on-failure`, `RestartSec=5s`) into a crash loop on `list_targets()` until `StartLimitBurst` permanently kills `qubes-firewall` for ALL qubes (**LEAD Q44-G-0159-02**).
  - `handle_addr:318`: `RuleParseError` fallback `self.apply_rules(addr, [{'action': 'drop'}])` is not wrapped in `try/except RuleApplyError` (unlike line 326), crashing `qubes-firewall` if `/etc/resolv.conf` causes `RuleApplyError` simultaneously (**LEAD Q44-G-0159-05**).
  - `main:361, 362, 393, 396`: calls to `update_connected_ips()` are not wrapped in `try/except RuleApplyError`.
  - `resolve_dns:146-147`: synchronous `socket.getaddrinfo()` with no timeout or concurrency lets a single stalling `dsthost` DNS server block all firewall updates across all qubes on `sys-firewall` (**LEAD Q44-G-0159-07**).
  - `sd_notify:66-68`: creates a `socket.socket` without closing it (`with` block missing); bounded to systemd reload/ready events (not guest-triggerable).

## i. Historical QSB & duplicate check
Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
- **QSB-004 (2012):** IPv6 default ALLOW in service VMs; `qubes-firewall` now initializes `table ip6 qubes-firewall` `forward` with `policy drop;` (separate `qubes-iptables` IPv6-disabled script bug is outside this chunk, tracked in `ADV:49` / `#710`).
- **QSB-047 (2019):** DisposableVM firewall inheritance (`qubes-core-admin`, outside chunk).
- **QSB-056 (2019 / CVE-2019-14899):** Insufficient upstream anti-spoofing; fixed by `update_connected_ips()` (`firewall.py:466-499`) and `qubes-antispoof.nft`. Remaining boot-window gap (`READY=1` before `update_connected_ips`) noted in **LEAD Q44-G-0159-07**; new orthogonal cross-qube `ct state related` bypass via `vifA -> vifB` noted in **LEAD Q44-G-0159-01** (not covered by QSB-056).
- **Prior tracker advisories / open PRs touching `qubesagent/firewall.py`:**
  - `ADV:07` / `QubesOS/qubes-issues#11321` / open `PR #704`: port-range string comparison + portless/ICMP conntrack eviction (`LEAD Q44-G-0159-03`, where we also identified residual gaps not covered by `#704`).
  - `ADV:24` / open `PR #714`: `ip6 nexthdr` vs `meta l4proto` (`LEAD Q44-G-0159-04`).
  - `ADV:41`: IPv6 RDNSS `%iface` fail-open (`LEAD Q44-G-0159-05`, plus new uncaught crash at `handle_addr:318` and `systemd-resolved` mismatch).
  - `ADV:05` / `QubesOS/qubes-issues#11352`: `cleanup()` fail-open on clean stop/restart (`LEAD Q44-G-0159-08`).
  - `ADV:78` / `QubesOS/qubes-core-admin#1042`: stale chains on reconnect during slow DNS (related to `LEAD Q44-G-0159-07`).
  - `ADV:03` / `RETRACTED-06` / `QubesOS/qubes-issues#11320` / `PR #705`: upstream NetVM forwarding into user-created VPN qubes via `meta iifname != "vif*" accept` (`firewall.py:662`).
  - `ref/tracker/reproducers/H12-01-to-04-firewall-nftables/test_firewall_bugs.py` ("TEST C"): unit test for `update_dns_info` 3072B/64B crash (`LEAD Q44-G-0159-02`), never filed as an advisory, issue, or PR upstream.
- **Brand-new findings (absent from both `history.tsv` and `ref/tracker/`):**
  - **LEAD Q44-G-0159-01** (`ct state established,related accept` ICMP/ICMPv6 `RELATED` cross-qube isolation and per-qube firewall bypass).
  - **LEAD Q44-G-0159-06** (`specialtarget=dns` silent drop of port-range rules containing 53 and invalid `icmp dport 53` syntax).
  - Plus the **new upstream / residual items** in **LEAD Q44-G-0159-02**, **03**, **05**, and **07**.

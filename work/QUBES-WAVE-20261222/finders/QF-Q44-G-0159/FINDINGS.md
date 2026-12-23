# Security Findings - Chunk Q44-G-0159 (`qubes-core-agent-linux/qubesagent/firewall.py`)

Audited tree: `r44` (`qubes-core-agent-linux/qubesagent/firewall.py:1-702`, 36 functions).
Comparison tree `r43`: `qubes-core-agent-linux/qubesagent/firewall.py` is byte-for-byte identical between `r43` and `r44`, so every lead below applies equally to `r43` and `r44`.

---

## LEAD Q44-G-0159-01 | qubes-core-agent-linux/qubesagent/firewall.py:661 | Unconditional `ct state established,related accept` lets a downstream qube forge ICMP/ICMPv6 `RELATED` errors to bypass both its own firewall and inter-qube isolation

- **Trust boundary & call chain:**
  1. `AppVM A -> AppVM B` via shared `sys-firewall` (cross-qube network isolation bypass)
  2. `Firewalled AppVM A (policy=drop) -> Internet host R` via peer `AppVM B`'s active conntrack entry in `sys-firewall` (per-qube firewall bypass)
  - Call chain: `main` (`qubes-core-agent-linux/qubesagent/firewall.py:698`) -> `FirewallWorker.main` (`firewall.py:350`) -> `NftablesWorker.init` (`firewall.py:650-680`, specifically line `661`) -> `NftablesWorker.run_nft` (`firewall.py:429-437`). Interacts directly in the kernel `NF_INET_FORWARD` hook with `qubes-core-agent-linux/network/qubes-ipv4.nft:22-28` (line `26`), `qubes-core-agent-linux/network/qubes-ipv6.nft:28-34` (line `32`), and `qubes-core-agent-linux/network/qubes-antispoof.nft:11-20, 32-41`.

- **Attacker-controlled input, vulnerable code, and mechanism:**
  - The attacker controls arbitrary IPv4/IPv6 raw packets sent from a compromised downstream qube `AppVM A` (`vifA`, e.g. `10.137.0.5`) using `AppVM A`'s own source IP (passing `qubes-antispoof.nft` `iifname . ip saddr @allowed accept`). Default Qubes AppVMs grant root via passwordless `sudo`, giving `CAP_NET_RAW`.
  - Vulnerable code verbatim (`qubes-core-agent-linux/qubesagent/firewall.py:659-665`):
    ```python
            '  chain forward {\n'
            '    type filter hook forward priority 0;\n'
            '    policy drop;\n'
            '    ct state established,related accept\n'
            '    meta iifname != "vif*" accept\n'
            '    jump qubes-forward\n'
            '  }\n'
    ```
    Paired with `qubes-core-agent-linux/network/qubes-ipv4.nft:22-28` (and `qubes-ipv6.nft:28-34`):
    ```nft
       chain forward {
          type filter hook forward priority filter; policy accept;
          jump custom-forward
          ct state invalid counter drop
          ct state related,established accept
          oifgroup 2 counter drop
       }
    ```
  - **What goes wrong:** In the Linux kernel (`net/netfilter/nf_conntrack_proto_icmp.c:nf_conntrack_inet_error` and `nf_conntrack_proto_icmpv6.c:nf_conntrack_icmpv6_error`), an ICMP error packet (`type` 3 Dest Unreachable, 11 Time Exceeded, 12 Parameter Problem) or ICMPv6 error packet (`type < 128`) is matched against the conntrack table by inverting the embedded inner IP+L4 header (`origtuple -> innertuple`). The kernel validates `outer_daddr == ct->tuplehash[dir].tuple.dst`, **but intentionally never validates `outer_saddr` or the ingress interface `iif`** (because intermediate routers originate ICMP errors from arbitrary IPs). Consequently, any downstream qube `AppVM A` on `vifA` can piggyback on another qube `AppVM B`'s (`10.137.0.6`, on `vifB`) masqueraded conntrack entry in `sys-firewall` (`10.137.0.2`, which `AppVM A` knows as its own default gateway):
    1. **Direct cross-qube delivery (`AppVM A -> AppVM B`, bypassing both `oifgroup 2 counter drop` and `AppVM A`'s `policy=drop` firewall):** Suppose `AppVM B` has an active masqueraded flow in `sys-firewall` (`ORIGINAL: 10.137.0.6:S -> R:D`, `REPLY: R:D -> 10.137.0.2:S'`, with `IPS_SRC_NAT`). `AppVM A` sends an ICMP error packet with `outer.saddr = 10.137.0.5`, `outer.daddr = 10.137.0.2`, and inner header `10.137.0.2:S' -> R:D` plus arbitrary attacker payload (up to MTU minus headers). `qubes-antispoof.nft` accepts `(vifA, 10.137.0.5)`. `nf_conntrack_inet_error` matches `AppVM B`'s `REPLY` tuple (`outer_daddr == 10.137.0.2`) and tags the skb `IP_CT_RELATED_REPLY`. In `PRE_ROUTING` NAT (`nf_nat_icmp_reply_translation`, registered automatically by `qubes-ipv4.nft` / `qubes-setup-dnat-to-ns`), `IPS_SRC_NAT` triggers translation of inner `src` to `10.137.0.6:S` and **`outer.daddr` from `10.137.0.2` to `10.137.0.6` (`AppVM B`)**, dropping the cached route so the packet is forwarded out `vifB` (`oifgroup 2`). In `NF_INET_FORWARD`, `qubes-ipv4.nft:26` (`ct state related,established accept`) accepts it **before** `oifgroup 2 counter drop`, and `firewall.py:661` (`ct state established,related accept`) accepts it **before** `jump qubes-forward`. `AppVM B` receives the forged packet from `10.137.0.5` — and `AppVM B`'s own `qubes-ipv4.nft:15` (`ct state related,established accept`) even admits it into `AppVM B`'s `input` chain. This enables a direct inter-qube covert channel (even when `AppVM A` has `policy=drop`!) and allows a non-cooperating `AppVM A` to inject forged ICMP PMTU/Unreachable errors into `AppVM B`'s stack when `AppVM B`'s 4-tuple is known or guessable (e.g., fixed-port UDP protocols such as NTP/WireGuard/IKE).
    2. **Per-qube firewall bypass to the Internet (`policy=drop` `AppVM A -> R`):** `AppVM A` sends an ICMP error with `outer.saddr = 10.137.0.5`, `outer.daddr = R`, and inner header `R:D -> 10.137.0.6:S` plus arbitrary exfiltration payload. `nf_conntrack_inet_error` matches `AppVM B`'s `ORIGINAL` tuple (`outer_daddr == R`) and tags the skb `IP_CT_RELATED`. `firewall.py:661` (`ct state established,related accept`) accepts it before `jump qubes-forward`, bypassing `AppVM A`'s `policy=drop` chain completely. In `POST_ROUTING` NAT, `nf_nat_icmp_reply_translation` translates inner `dst` to `10.137.0.2:S'` and `outer.saddr` to `10.137.0.2`, so `sys-net` treats it as `RELATED` to `sys-firewall`'s flow and forwards the attacker's payload to `R` on the Internet.
    - The identical mechanism applies to IPv6 (`table ip6 qubes-firewall` at `firewall.py:661`, `qubes-ipv6.nft:32`, `nf_conntrack_icmpv6_error`, `nf_nat_icmpv6_reply_translation`).
    - Note also line `662` (`meta iifname != "vif*" accept`) separately permits an upstream NetVM to forward unsolicited packets into a user-created VPN tunnel interface (`tun0`/`wg0`) when paired with `qubes-ipv4.nft`'s `forward` policy `accept` (already tracked in `ADV:03` / `QubesOS/qubes-issues#11320` / `PR #705`, retracted from QSB folder in `RETRACTED-06` as non-default).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - **Default Qubes OS configuration:** `AppVM A` and `AppVM B` both use `sys-firewall` (the default `netvm` for `work`, `personal`, `untrusted`, disposables), `AppVM A` has `CAP_NET_RAW` (default passwordless `sudo`), and `AppVM B` has at least one active conntrack entry in `sys-firewall` whose 4-tuple (`R, D, S'` or `10.137.0.6, S, R, D`) `AppVM A` knows (trivial for cooperating/colluding qubes or fixed-port services; harder for arbitrary ephemeral TCP ports without an external observer).
  - **Unverified assumption:** Kernel `nf_conntrack_inet_error` and `nf_nat_icmp_reply_translation` logic was verified directly from upstream Linux kernel source (`net/netfilter/nf_conntrack_proto_icmp.c`, `nf_conntrack_proto_icmpv6.c`, `nf_nat_proto.c`), not executed live in a Qubes lab per source-review-only constraint. Specifically, confirm on a live Qubes 4.3.2 kernel that `qubes-ipv4.nft`'s `postrouting` NAT hook triggers `nf_nat_ipv4_pre_routing` translation for `IP_CT_RELATED_REPLY` (it registers all four `nf_nat_ipv4_ops` hooks via `nf_nat_ipv4_register_fn`, and `qubes-setup-dnat-to-ns` also registers an explicit `prerouting` NAT chain).

- **Decisive verification observation:**
  - Set `AppVM A`'s firewall to `policy=drop` (no accept rules) and attach both `AppVM A` and `AppVM B` to `sys-firewall`. While `AppVM B` holds an active UDP or TCP connection to host `R` (recording its 4-tuple), have `AppVM A` emit: (1) an ICMP Destination Unreachable packet addressed to `sys-firewall`'s IP embedding `AppVM B`'s post-SNAT `(sys-firewall_ip:S' -> R:D)` tuple and a marker payload, observing via `tcpdump` on `AppVM B`'s `eth0` that the packet with marker payload arrives at `AppVM B` despite `oifgroup 2 counter drop` and `AppVM A`'s `policy=drop`; and (2) an ICMP Destination Unreachable packet addressed to `R` embedding `(R:D -> AppVM_B_ip:S)` and a marker payload, observing via `tcpdump` on `R` (or `sys-net`'s uplink) that the packet with marker payload leaves `sys-firewall` toward `R` despite `AppVM A`'s `policy=drop`. After fixing (`iifgroup 2 oifgroup 2 counter drop` before `ct state related,established accept` in `qubes-ipv4.nft`/`qubes-ipv6.nft`, and not accepting `vif*`-originated `ct state related` packets without verifying the packet's source IP owns the conntrack entry in `firewall.py:661`), observe 0 packets delivered in both tests.

- **Duplicate check:** **NEW.** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `related`, `IP_CT_RELATED`, `icmp_error`, `oifgroup`, and `QSB-056`; zero matches for this `ct state related` cross-qube/firewall bypass.
- **`r43` status:** Identical vulnerable code in `/srv/lanes/qubeswave/trees/r43/qubes-core-agent-linux/qubesagent/firewall.py:661`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 5 r44:qubes-core-agent-linux/qubesagent/firewall.py:NftablesWorker.init`: hits were `firewall.py:NftablesWorker.{init, __init__, prepare_rules, create_chain, apply_rules_family}` (no other Python nftables init elsewhere in `r44`).
  - `qubesidx.py query --tree r44 -k 5 "nftables ct state related established accept forward chain oifgroup"`: returned `qubes-core-agent-linux/network/qubes-ipv4.nft` (`<nft-ruleset>:1-34`, line `26` **has the exact sibling `ct state related,established accept` before `oifgroup 2 counter drop`**), `qubes-core-agent-linux/network/qubes-ipv6.nft` (`<nft-ruleset>:1-40`, line `32` **has the exact IPv6 sibling**), and `firewall.py:NftablesWorker.{create_chain, chain_for_addr, init}`. Both `qubes-ipv4.nft` and `qubes-ipv6.nft` must be hardened alongside `firewall.py:661`.
- **Confidence:** **high** — verified line-by-line against both Qubes's nftables rules (`firewall.py:661`, `qubes-ipv4.nft:26`, `qubes-ipv6.nft:32`, `qubes-antispoof.nft`) and Linux kernel `nf_conntrack_inet_error()` / `nf_nat_icmp_reply_translation()` source.

---

## LEAD Q44-G-0159-02 | qubes-core-agent-linux/qubesagent/firewall.py:173 | Uncaught `qubesdb.Error` in `update_dns_info` on `>=3072`-byte DNS RRsets or `==64`-byte paths skips `conntrack_drop` and persistently crashes `qubes-firewall`

- **Trust boundary & call chain:**
  - `upstream NetVM or remote authoritative DNS server (for any dsthost= firewall rule) -> sys-firewall` (persistent DoS of `qubes-firewall` across all qubes, and firewall-tightening bypass by skipping `conntrack_drop` for the affected qube).
  - Call chain: `FirewallWorker.main` (`firewall.py:360, 369, 402`) -> `FirewallWorker.handle_addr` (`firewall.py:312`) -> `NftablesWorker.apply_rules` (`firewall.py:646, 648`) -> `NftablesWorker.apply_rules_family` (`firewall.py:634-642`) -> `NftablesWorker.prepare_rules` (`firewall.py:556-561`) -> `FirewallWorker.resolve_dns` (`firewall.py:146-147`) -> `FirewallWorker.update_dns_info` (`firewall.py:157-182`, specifically lines `171-182`).

- **Attacker-controlled input, vulnerable code, and mechanism:**
  - An upstream NetVM (or the authoritative DNS server of any hostname configured in a qube's `dsthost=` rule) controls the DNS RRset returned by `socket.getaddrinfo()`. A single DNS-over-TCP response can easily return 160–220 IPv4 A records or 70–100 IPv6 AAAA records.
  - Vulnerable code verbatim (`qubes-core-agent-linux/qubesagent/firewall.py:170-182` and `634-642`):
    ```python
        for host, hostaddrs in dns.items():
            path = '/dns/{}/{}'.format(source, host)
            try:
                self.qdb.write(path, str(hostaddrs))
            except Exception as err:
                if len(path) > 64 and err.args == (0, 'Error'):
                    self.log.error(('Unable to add DNS information for {} ({})'
                        ' due to qubesdb path length limit').format(
                            host, source))
                    self.log.error('See https://github.com/QubesOS/'
                        'qubes-issues/issues/9084')
                else:
                    raise
    ```
    ```python
        (nft, dns) = self.prepare_rules(chain, rules, family)
        self.run_nft(nft)
        self.update_dns_info(source, dns)

        connections = self.conntrack_get_connections(family, source)
        for con in connections:
            is_blocked = self.is_blocked(rules, con, dns)
            if is_blocked:
                self.conntrack_drop(source, con)
    ```
  - **What goes wrong:**
    1. In `qubes-core-qubesdb/include/qubesdb.h:93-94`, `QDB_MAX_DATA` is `3072` and `QDB_MAX_PATH` is `64`. `daemon/db-cmds.c:127` rejects `data_len >= QDB_MAX_DATA` (3072), and `client/qdb-client.c:368` rejects `strlen(path) >= QDB_MAX_PATH` (64). Both cause `python/qubesdb.c:141-144` to raise `qubesdb.Error(0, 'Error')`.
    2. `update_dns_info()` catches only `len(path) > 64 and err.args == (0, 'Error')` — missing **both** `len(str(hostaddrs)) >= 3072` (triggered by ~155–210 IPv4 records or ~68–90 IPv6 records, while `nft` itself accepts hundreds of IPs without issue) **and** the off-by-one exact `len(path) == 64` (e.g., `/dns/10.137.0.10/` (17 bytes) + a 47-byte hostname = 64 bytes).
    3. Because `apply_rules_family()` calls `self.update_dns_info(source, dns)` at line `636` **before** `conntrack_get_connections()` / `conntrack_drop()` at lines `638-642`, and `handle_addr()` (`firewall.py:313-330`) catches only `RuleParseError` and `RuleApplyError`, the uncaught `qubesdb.Error`:
       - skips `conntrack_drop()`, leaving any newly blocked active connections for that qube open indefinitely;
       - skips `update_handled()`;
       - terminates the entire `qubes-firewall` daemon.
    4. `qubes-firewall.service` restarts the daemon (`Restart=on-failure`, `RestartSec=5s`). On restart, `FirewallWorker.main()` (`firewall.py:359-362`) iterates `self.list_targets()` and crashes again on the same qube before applying rules for any remaining targets and before running `update_connected_ips(4)`/`update_connected_ips(6)` — hitting systemd's `StartLimitBurst` (5 restarts in 25s) and leaving `qubes-firewall` **permanently dead** for all qubes on `sys-firewall`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Any qube attached to `sys-firewall` has at least one `dsthost=` firewall rule whose DNS response either returns `>=3072` bytes when formatted as `str(set_of_cidrs)` (controllable by an upstream NetVM or the remote domain's authoritative nameserver) or whose `/dns/<ip>/<host>` path is exactly 64 bytes long.
  - Note that glibc `getaddrinfo()` over TCP DNS can return >160 A records (or >70 AAAA records) if the resolver/upstream NetVM serves a large RRset; exact glibc/resolver truncation limits on Fedora/Debian templates should be confirmed in live verification.

- **Decisive verification observation:**
  - Configure a running qube on `sys-firewall` with a `dsthost=` rule pointing to a test domain returning 180 IPv4 A records (producing `len(str(hostaddrs)) > 3072`) or a 47-character hostname for a 10-character IP (`len('/dns/10.137.0.10/' + host) == 64`), while the qube holds an active TCP connection to another IP that the rule change should block. Observe that `qubes-firewall` exits with uncaught `qubesdb.Error`, `conntrack_drop` never runs (active blocked connection stays alive), and systemd crash-loops `qubes-firewall` until it enters `failed` state while other qubes' rule updates cease to apply. After fixing (guarding `qubesdb.Error` in `update_dns_info`, fixing `len(path) >= 64` and `QDB_MAX_DATA`, and running conntrack eviction independently of `/dns/` metadata writes), observe `qubes-firewall` stays alive and evicts the blocked connection.

- **Duplicate check:** **NEW upstream (prior internal reproducer only).** Absent from `/srv/lanes/qubeswave/history.tsv`, absent from `advisories/`, and absent from `docs/submissions.md` (no upstream GitHub issue or PR). Previously tested only in `/srv/lanes/qubeswave/ref/tracker/reproducers/H12-01-to-04-firewall-nftables/test_firewall_bugs.py` ("TEST C") with a stubbed `FakeQubesDB`.
- **`r43` status:** Identical vulnerable code in `/srv/lanes/qubeswave/trees/r43/qubes-core-agent-linux/qubesagent/firewall.py:170-182, 636`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 5 r44:qubes-core-agent-linux/qubesagent/firewall.py:FirewallWorker.update_dns_info`: checked `qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.update_qdb_netvm_entries` (writes fixed short IP/MAC strings only), `qubes-core-agent-linux/network/qubes-setup-dnat-to-ns:install_firewall_rules` (reads QubesDB only), `qubes-core-admin/qubes/vm/mix/net.py:NetVMMixin.on_domain_qdb_create` (writes `/connected-ips` via `reload_connected_ips` — note `reload_connected_ips` concatenates all connected VMs' IPs into one value, which could only hit 3072 bytes at >250 simultaneously connected VMs).
  - `qubesidx.py query --tree r44 -k 5 "qubesdb write path length limit QDB_MAX_DATA dns error"`: returned `qubes-core-qubesdb/client/qdb-client.c:qdb_write` (`667-700`, checks `verify_path` `>= 64` and `value_len > 3072`), `qubes-core-qubesdb/python/qubesdb.c:qdbpy_write` (`126-145`), `qubes-core-qubesdb/daemon/db-core.c:qubesdb_write` (`132-155`), and headers (`QDB_MAX_DATA=3072`, `QDB_MAX_PATH=64`), confirming the exact mismatch (`daemon/db-cmds.c:127` uses `>= QDB_MAX_DATA`).
- **Confidence:** **high** — verified directly against `qubes-core-qubesdb` C client/daemon/Python sources and `firewall.py`.

---

## LEAD Q44-G-0159-03 | qubes-core-agent-linux/qubesagent/firewall.py:200 | Active connections survive firewall tightening due to string port-range comparison, skipped portless/ICMP flows, ignored `icmptype`/IPv6 `icmpv6`, pre-DNAT destination mismatch, missing `tcp/udp` check on `specialtarget=dns`, and duplicate-`dsthost` overwrite

- **Trust boundary & call chain:**
  - `AppVM -> NetVM/ProxyVM` (a compromised downstream qube retains existing connections indefinitely after dom0 tightens its `qvm-firewall` rules or a temporary `expire=` rule lapses).
  - Call chain: `FirewallWorker.main` (`firewall.py:360, 369, 402`) -> `FirewallWorker.handle_addr` (`firewall.py:312`) -> `NftablesWorker.apply_rules` (`firewall.py:646, 648`) -> `NftablesWorker.apply_rules_family` (`firewall.py:634-642`) -> `FirewallWorker.conntrack_get_connections` (`firewall.py:206-235`) -> `FirewallWorker.is_blocked` (`firewall.py:237-277`) -> `FirewallWorker.conntrack_drop` (`firewall.py:200-204`).

- **Attacker-controlled input, vulnerable code, and mechanism:**
  - The attacker controls outbound flows opened from the AppVM before firewall tightening (destination port, protocol such as ICMP/ICMPv6/GRE/ESP/SCTP, destination IP, and keeping the flow alive via `ct state established,related accept`).
  - Vulnerable code verbatim (`qubes-core-agent-linux/qubesagent/firewall.py:200-204, 218-234, 244-274, 556-561`):
    ```python
    def conntrack_drop(self, src, con):
        subprocess.run(['conntrack', '-D', '--src', src, '--dst', con[1],
                        '--proto', con[0], '--dport', con[2]],
                       stdout=subprocess.DEVNULL,
                       stderr=subprocess.DEVNULL)
    ```
    ```python
                proto = line_split[0]
                dst = None
                dport = None
                for i in line_split:
                    if i.startswith('dst='):
                        dst = i[len('dst='):]
                    elif i.startswith('dport='):
                        dport = i[len('dport='):]
                        break

                if not dst or not dport:
                    continue

                connections.add((proto, dst, dport))
    ```
    ```python
        for rule in rules:
            if rule.get('proto') and rule['proto'] != con_proto:
                continue

            if rule.get('dstports'):
                if '-' in rule['dstports']:
                    rule_port_range = rule['dstports'].split('-')
                    if not (rule_port_range[0] <= con_dport and \
                            con_dport <= rule_port_range[1]):
                        continue
                else:
                    if con_dport != rule['dstports']:
                        continue
            ...
            elif rule.get('dsthost'):
                if not f'{con_dst}{fullmask}' in dns[rule['dsthost']]:
                    continue

            if rule.get('specialtarget') == 'dns':
                if int(con_dport) != 53 or not con_dst in dns_servers:
                    continue

            return rule['action'] == 'drop'
    ```
  - **What goes wrong (6 concrete sub-defects):**
    1. **String port-range comparison (`firewall.py:251-252`):** `rule_port_range[0] <= con_dport <= rule_port_range[1]` compares ASCII strings instead of integers (`'80' <= '443'` is `False`; `'2222'` falls between `'22'` and `'443'`; `'18080'` falls outside `'2000'-'20000'`). Newly blocked TCP/UDP connections survive tightening.
    2. **Portless protocols skipped & `--dport` hardcoded (`firewall.py:201-202, 230-231`):** `if not dst or not dport: continue` drops all ICMP, ICMPv6, GRE, ESP, and other portless flows from eviction; `conntrack_drop()` unconditionally passes `--dport con[2]`.
    3. **Ignored `icmptype` and IPv6 `icmpv6` mismatch (`firewall.py:244-246`):** `is_blocked()` never inspects `rule.get('icmptype')` and compares `rule['proto'] == 'icmp'` against `con_proto == 'icmpv6'` on IPv6.
    4. **Pre-DNAT vs post-DNAT destination mismatch (`firewall.py:224-228, 261-263, 270-272`):** In `sys-net` or a VPN ProxyVM where `/etc/resolv.conf` differs from `/qubes-netvm-primary-dns` (`10.139.1.1`/`10.139.1.2`), `conntrack -L` records `con_dst = '10.139.1.1'` (the pre-DNAT original destination), while `dns_servers` contains the post-DNAT upstream resolver IP (e.g. `192.168.1.1`). Consequently:
       - `action=drop specialtarget=dns` ahead of `action=accept` fails to match `con_dst in dns_servers` and leaves active DNS-over-TCP/UDP flows open;
       - **residual gap not fixed even in `PR #704`**: `action=drop dst4=<upstream_dns_ip>` ahead of `action=accept` also fails to match the DNAT'd connection because `conntrack_get_connections` inspects only the pre-DNAT original `dst=` and never checks the reply tuple's post-DNAT `src=`.
    5. **Missing `tcp/udp` check on `specialtarget=dns` (`firewall.py:270-272`):** `prepare_rules()` allows only `tcp` and `udp` on port 53 when `proto` is omitted, but `is_blocked()` does not check `con_proto in ('tcp', 'udp')`, allowing active SCTP/DCCP/UDPLite flows to `<dns_server>:53` to survive tightening to `accept specialtarget=dns` + `policy=drop`.
    6. **Residual gap — duplicate `dsthost` rules overwrite `ret_dns[host]` (`firewall.py:556-561, 265-267`) and raw IPv6 string matching (`firewall.py:266, 271`):** When two rules share the same `dsthost`, `prepare_rules` resolves the hostname twice and overwrites `ret_dns[host]` with the second result; `is_blocked()` then checks earlier rules against the wrong IP set. Additionally, `con_dst in dns_servers` compares raw strings rather than `ipaddress.ip_address` objects, failing if `/etc/resolv.conf` uses non-canonical/uppercase IPv6 notation.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Default Qubes OS configuration for sub-defects 1–3 (any qube behind `sys-firewall` whose rules are tightened or whose temporary `expire=` rule lapses while a flow is open). Sub-defect 4 applies when the enforcing NetVM/ProxyVM DNATs DNS to a different upstream IP (`sys-net`, VPN ProxyVM). Sub-defect 6 requires multiple rules for the same round-robin `dsthost` or non-canonical IPv6 in `/etc/resolv.conf`.

- **Decisive verification observation:**
  - Open an active TCP flow on port `18080` and an active ICMP echo flow from an AppVM, then tighten `qvm-firewall` to drop ports `2000-20000` and ICMP; observe both flows keep passing replies after the rule update. For the new residual post-DNAT `dst4` gap: attach an AppVM directly to a NetVM/ProxyVM whose `/etc/resolv.conf` uses `192.168.x.y`, open a persistent TCP DNS flow to `10.139.1.1:53` (DNAT'd to `192.168.x.y:53`), then add `action=drop dst4=192.168.x.y` before `action=accept`; observe `conntrack_get_connections` yields `dst=10.139.1.1` so `is_blocked` returns `False` and the TCP flow to `192.168.x.y:53` stays open.

- **Duplicate check:** **Partially KNOWN + new residual gaps.** Sub-defects 1, 2, 3, 4a (`specialtarget=dns` virtual DNS), and 5 are already documented in `ADV:07-MEDIUM-firewall-runtime-tightening-port-and-icmp`, open `QubesOS/qubes-issues#11321`, and open `QubesOS/qubes-core-agent-linux#704` (still unmerged in `r44` and `r43`). Sub-defect 4b (post-DNAT `dst4=<upstream_dns>` mismatch against pre-DNAT original `dst`) and sub-defect 6 (`ret_dns` overwrite across duplicate `dsthost` rules) are **new** gaps not addressed by `PR #704`.
- **`r43` status:** Identical vulnerable code in `/srv/lanes/qubeswave/trees/r43/qubes-core-agent-linux/qubesagent/firewall.py:200-277, 556-561`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 5 r44:qubes-core-agent-linux/qubesagent/firewall.py:FirewallWorker.is_blocked`: all hits are inside `firewall.py` (`is_blocked`, `handle_addr`, `apply_rules`, `apply_rules_family`, `conntrack_drop`).
  - `qubesidx.py query --tree r44 -k 5 "conntrack delete drop existing connections firewall port range icmp"`: returned `firewall.py:conntrack_drop`, `firewall.py:conntrack_get_connections`, and `qubes-core-agent-linux/network/vif-route-qubes:conntrack_purge` (`51-57`, which purges all entries for an IP using `conntrack -D -s`/`-d` without `--dport` and does not share the port-range bug).
- **Confidence:** **high** — verified directly in `firewall.py` and cross-checked against `PR #704` diff.

---

## LEAD Q44-G-0159-04 | qubes-core-agent-linux/qubesagent/firewall.py:549 | IPv6 protocol rules use `ip6 nexthdr` instead of `meta l4proto`, allowing extension-header bypass of IPv6 `drop proto=...` rules

- **Trust boundary & call chain:**
  - `AppVM -> NetVM/ProxyVM` (compromised downstream qube with IPv6 enabled bypasses IPv6 `drop proto=tcp|udp|icmp` rules that precede an `accept` rule).
  - Call chain: `FirewallWorker.main` (`firewall.py:360, 369, 402`) -> `FirewallWorker.handle_addr` (`firewall.py:312`) -> `NftablesWorker.apply_rules` (`firewall.py:646`) -> `NftablesWorker.apply_rules_family` (`firewall.py:634`) -> `NftablesWorker.prepare_rules` (`firewall.py:544-550`).

- **Attacker-controlled input, vulnerable code, and mechanism:**
  - Root in an IPv6-enabled AppVM (`CAP_NET_RAW` via default passwordless `sudo`, or `setsockopt(IPV6_DSTOPTS)`) inserts an IPv6 extension header (such as an 8-byte Destination Options header containing `PadN`, Next Header value `60`, or an atomic Fragment Header `44`) before the TCP/UDP/ICMPv6 payload.
  - Vulnerable code verbatim (`qubes-core-agent-linux/qubesagent/firewall.py:544-550`):
    ```python
            if 'proto' in rule:
                if family == 4:
                    nft_rule += ' ip protocol {}'.format(rule['proto'])
                elif family == 6:
                    proto = 'icmpv6' if rule['proto'] == 'icmp' \
                        else rule['proto']
                    nft_rule += ' ip6 nexthdr {}'.format(proto)
    ```
  - **What goes wrong:** `ip6 nexthdr` matches only byte 6 (the first Next Header field) of the fixed IPv6 header rather than walking extension headers to the transport protocol (`meta l4proto`). A packet carrying a Destination Options header (`nexthdr == 60`) fails to match `ip6 nexthdr tcp` / `ip6 nexthdr udp` / `ip6 nexthdr icmpv6`, skipping any IPv6 `drop proto=...` rule and falling through to a subsequent `accept` rule.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Opt-in `ipv6` feature enabled on the net qube (`qvm-features <netvm> ipv6 1`), plus a denylist-style rule ordering where a `drop proto=...` rule precedes an `accept` rule. Allowlists (`accept ...` followed by `policy=drop`) fail closed.

- **Decisive verification observation:**
  - With IPv6 enabled and a qube firewall configured as `action=drop proto=udp` followed by `action=accept`, send IPv6 UDP packets carrying an 8-byte PadN Destination Options header from the qube; observe the packets bypass the `drop` rule and arrive at the destination. After changing `ip6 nexthdr` to `meta l4proto`, observe all such packets are rejected.

- **Duplicate check:** **Already reported (unmerged).** Documented in `ADV:24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass` and open PR `QubesOS/qubes-core-agent-linux#714` (not yet merged in `r44` or `r43`).
- **`r43` status:** Identical vulnerable code in `/srv/lanes/qubeswave/trees/r43/qubes-core-agent-linux/qubesagent/firewall.py:549`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 5 r44:qubes-core-agent-linux/qubesagent/firewall.py:NftablesWorker.prepare_rules`: all hits are inside `firewall.py`.
  - `qubesidx.py query --tree r44 -k 5 "ipv6 nexthdr meta l4proto nftables extension header"`: checked `qubes-core-agent-linux/network/qubes-ipv6.nft` (`1-40`, already uses `meta l4proto`), `qubes-ipv6-disabled.nft` (`1-13`, policy drop), `qubes-antispoof.nft` (`1-42`, L3 only), and `qubes-ipv4.nft` (`1-34`). Only `firewall.py:549` uses `ip6 nexthdr`.
- **Confidence:** **high** — deterministic nftables expression semantics, previously confirmed live in `ADV:24`.

---

## LEAD Q44-G-0159-05 | qubes-core-agent-linux/qubesagent/firewall.py:333 | Unvalidated `/etc/resolv.conf` parsing in `dns_addresses()` breaks `nft` rule loading (including `drop` fallback) and crashes `handle_addr:318`

- **Trust boundary & call chain:**
  - `upstream NetVM / local network router (IPv6 RDNSS or DHCP) -> sys-net/ProxyVM` (prevents tightening downstream qube IPv6 firewall rules by failing open, or crashes `qubes-firewall` on combined `RuleParseError` / tab-delimited line).
  - Call chain: `FirewallWorker.main` (`firewall.py:360, 369, 402`) -> `FirewallWorker.handle_addr` (`firewall.py:312, 318, 326`) -> `NftablesWorker.apply_rules` (`firewall.py:646, 648`) -> `NftablesWorker.apply_rules_family` (`firewall.py:634-635`) -> `NftablesWorker.prepare_rules` (`firewall.py:600-616`) -> `FirewallWorker.dns_addresses` (`firewall.py:333-342`) -> `NftablesWorker.run_nft` (`firewall.py:429-437`).

- **Attacker-controlled input, vulnerable code, and mechanism:**
  - On `sys-net` (or a ProxyVM receiving router advertisements / DHCP / VPN DNS updates), an upstream router or NetVM can advertise a link-local IPv6 RDNSS server (`fe80::...`), which NetworkManager writes to `/etc/resolv.conf` with a zone suffix (`nameserver fe80::1%eth0`).
  - Vulnerable code verbatim (`qubes-core-agent-linux/qubesagent/firewall.py:313-330, 333-342, 600-616`):
    ```python
        except RuleParseError as e:
            self.log_error(
                'Failed to parse rules for {} ({}), blocking traffic'.format(
                    addr, str(e)
                ))
            self.apply_rules(addr, [{'action': 'drop'}])
        except RuleApplyError as e:
            ...
            try:
                self.apply_rules(addr, [{'action': 'drop'}])
            except RuleApplyError:
                self.log_error(
                    'Failed to block traffic for {}'.format(addr))
    ```
    ```python
    @staticmethod
    def dns_addresses(family=None):
        with open('/etc/resolv.conf') as resolv:
            for line in resolv.readlines():
                line = line.strip()
                if line.startswith('nameserver'):
                    if line.count('.') == 3 and (family or 4) == 4:
                        yield line.split(' ')[1]
                    elif line.count(':') and (family or 6) == 6:
                        yield line.split(' ')[1]
    ```
    ```python
        dns = list(self.dns_addresses(family))

        return (
            'flush set {family} {table} dns-addr\n'
            '{add_dns_c}add element {family} {table} dns-addr {{ {add_dns_addrs} }}\n'
            ...
    ```
  - **What goes wrong:**
    1. `dns_addresses()` performs no `ipaddress.ip_address()` validation and splits strictly on single space `' '`. When `/etc/resolv.conf` contains `nameserver fe80::1%eth0` (RDNSS) or multiple spaces (`nameserver  <redacted-ip>`), `prepare_rules()` interpolates `fe80::1%eth0` or `""` into `add element ... dns-addr { ... }`, causing `nft` to fail with a syntax error (`RuleApplyError`, verified via `nft -c`). Because `handle_addr()`'s fallback `self.apply_rules(addr, [{'action': 'drop'}])` **also** invokes `prepare_rules()` and re-emits the broken `dns-addr` element, the drop fallback also fails, leaving the qube's previous permissive nftables chain active (fail-open).
    2. **New gap (`firewall.py:318`):** In the `except RuleParseError` branch of `handle_addr()`, line `318` calls `self.apply_rules(addr, [{'action': 'drop'}])` **without** `try/except RuleApplyError` (unlike line `325-327`). If a `dsthost` DNS lookup fails (`RuleParseError`) while `/etc/resolv.conf` has a broken entry, `handle_addr()` raises an uncaught `RuleApplyError` and crashes `qubes-firewall`. Similarly, a tab-separated `nameserver\t<redacted-ip>` raises an uncaught `IndexError` in `line.split(' ')[1]`.
    3. **New gap (`systemd-resolved` divergence):** `qubes-core-agent-linux/network/qubes-setup-dnat-to-ns:50-82` queries `systemd-resolved` DBus (`org.freedesktop.resolve1.Manager.DNS`) and DNATs downstream DNS to those upstream IPs, whereas `dns_addresses()` reads only `/etc/resolv.conf` (which contains `127.0.0.53` when stub mode is active). That mismatch causes `@dns-addr` to hold `127.0.0.53` instead of the real post-DNAT DNS servers, breaking `accept specialtarget=dns` and failing open on `drop specialtarget=dns` ahead of `accept`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Link-local RDNSS fail-open requires opt-in IPv6 on `sys-net` and a router/upstream advertising a link-local RDNSS address (or a qube connected directly to `sys-net`). `systemd-resolved` divergence applies only on templates/ProxyVMs where `systemd-resolved` manages `/etc/resolv.conf` as `127.0.0.53` (`setup-ip` overwrites `/etc/resolv.conf` by default in non-NM Qubes VMs, while NM/resolved-enabled `sys-net` or custom ProxyVMs can hit it). Note that DHCPv4 option 6 is binary 4-byte IPs, so arbitrary nftables command injection via DHCPv4 is not realistically reachable.

- **Decisive verification observation:**
  - Place `nameserver fe80::1%eth0` in `/etc/resolv.conf` on an IPv6-enabled NetVM and tighten a running qube's IPv6 rules from `accept` to `drop`; observe both the main `apply_rules` and the `drop` fallback fail with `RuleApplyError` so IPv6 traffic keeps passing. Repeat while triggering a `RuleParseError` (unresolvable `dsthost`) and observe line `318` terminates `qubes-firewall` with uncaught `RuleApplyError`.

- **Duplicate check:** **Partially KNOWN + new gaps.** The IPv6 link-local RDNSS `%iface` fail-open is already documented in `ADV:41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-...` (not merged in `r44`/`r43`, and not yet in `docs/submissions.md` as an upstream PR). The unguarded `RuleApplyError` crash at `handle_addr:318`, `IndexError` on tab-delimited `/etc/resolv.conf`, and `systemd-resolved` divergence from `qubes-setup-dnat-to-ns` are **new**.
- **`r43` status:** Identical vulnerable code in `/srv/lanes/qubeswave/trees/r43/qubes-core-agent-linux/qubesagent/firewall.py:318, 333-342, 600-616`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 5 r44:qubes-core-agent-linux/qubesagent/firewall.py:FirewallWorker.dns_addresses`: hit `qubes-core-agent-linux/network/qubes-setup-dnat-to-ns:get_dns_resolv_conf` (`33-48`, uses `line.split(None, 2)` and validates via `IPv4Address(tokens[1])` — already safe!) and `get_dns_resolved` (`50-82`, queries `systemd-resolved` DBus), confirming `firewall.py:dns_addresses` is the stale parser.
  - `qubesidx.py query --tree r44 -k 5 "resolv.conf nameserver parse ipv6 link local nftables set"`: returned `qubes-setup-dnat-to-ns:get_dns_resolv_conf`, `qubes-ipv6.nft`, `firewall.py:dns_addresses`, and `network/setup-ip`.
- **Confidence:** **medium** (high for the code bug itself, medium for real-world security severity because IPv6 RDNSS requires opt-in IPv6 on `sys-net`).

---

## LEAD Q44-G-0159-06 | qubes-core-agent-linux/qubesagent/firewall.py:569 | `specialtarget=dns` silently drops port-range rules covering port 53 (fail-open on `drop`) and emits invalid `icmp dport 53` syntax with `proto=icmp`

- **Trust boundary & call chain:**
  - `AppVM -> NetVM/ProxyVM` (a downstream qube can send DNS traffic past a user-configured `drop` rule that combines `specialtarget=dns` with a port range containing 53, such as `1-1024` or `53-54`; or a valid dom0 rule `proto=icmp specialtarget=dns` causes total network lockout via `RuleApplyError`).
  - Call chain: dom0 `qubes-core-admin/qubes/firewall.py:Rule` (`270-369`, validates options and writes `/qubes-firewall/<ip>/NNNN`) -> `FirewallWorker.main` (`firewall.py:360, 369, 402`) -> `FirewallWorker.handle_addr` (`firewall.py:312`) -> `NftablesWorker.apply_rules_family` (`firewall.py:634-635`) -> `NftablesWorker.prepare_rules` (`firewall.py:563-598`).

- **Attacker-controlled input, vulnerable code, and mechanism:**
  - Dom0 (`qubes-core-admin/qubes/firewall.py:341-355`) permits `Rule(action='drop', proto='udp', dstports='1-1024', specialtarget='dns')` (and `Rule(action='accept', proto='icmp', specialtarget='dns')`); the compromised AppVM sends UDP/TCP DNS queries on port 53 to bypass the omitted drop rule.
  - Vulnerable code verbatim (`qubes-core-agent-linux/qubesagent/firewall.py:563-598`):
    ```python
            if 'dstports' in rule:
                dstports = rule['dstports']
                if len(set(dstports.split('-'))) == 1:
                    dstports = dstports.split('-')[0]
            else:
                dstports = None

            if rule.get('specialtarget', None) == 'dns':
                if dstports not in ('53', None):
                    continue
                else:
                    dstports = '53'
                nft_rule += ' {} daddr @dns-addr'.format(ip_match)
            ...
            if dstports is not None:
                if 'proto' not in rule:
                    nft_rules.append(
                        nft_rule + ' tcp dport {} {}'.format(
                            dstports, action))
                    nft_rules.append(
                        nft_rule + ' udp dport {} {}'.format(
                            dstports, action))
                else:
                    nft_rules.append(
                        nft_rule + ' {} dport {} {}'.format(
                            rule['proto'], dstports, action))
    ```
  - **What goes wrong:**
    1. When `dstports` is a range that includes port 53 (e.g. `1-1024`, `50-60`, `53-54`), `len(set(dstports.split('-'))) == 2`, so `dstports` remains `'1-1024'`, which fails `dstports not in ('53', None)` at line `570`. `prepare_rules()` silently executes `continue` and omits the entire rule from nftables! If the rule was `action=drop` ahead of an `action=accept` rule, DNS queries on port 53 pass through while `qvm-firewall` reports the drop rule as configured (and `is_blocked()` at lines `247-272` evaluates it as matching port 53, disagreeing with nftables).
    2. When `proto=icmp` is combined with `specialtarget=dns`, line `573` forces `dstports = '53'` and line `596` emits `ip protocol icmp ip daddr @dns-addr icmp dport 53 <action>`, which fails `nft` parsing (`Error: syntax error, unexpected string`, verified via `nft -c`), triggering `RuleApplyError` and dropping all traffic for the qube.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires a user/admin to configure a `qvm-firewall` rule combining `specialtarget=dns` with a port range containing 53 (before an `accept` rule) or with `proto=icmp`. Not present in the default single `action=accept` rule.

- **Decisive verification observation:**
  - Configure a qube with `action=drop proto=udp dstports=1-1024 specialtarget=dns` followed by `action=accept`; inspect `nft list chain ip qubes-firewall qbs-<ip>` in `sys-firewall` and observe the drop rule is completely absent and UDP port 53 queries from the qube succeed. Configure `action=accept proto=icmp specialtarget=dns` and observe `qubes-firewall` logs `RuleApplyError` (`syntax error`) and falls back to dropping all traffic.

- **Duplicate check:** **NEW.** Absent from `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`. (Note: `ADV:57` / `qubes-mirage-firewall#238` was an unrelated Mirage-only bug where `specialtarget=dns` + `proto=` omitted destination/port restrictions.)
- **`r43` status:** Identical vulnerable code in `/srv/lanes/qubeswave/trees/r43/qubes-core-agent-linux/qubesagent/firewall.py:563-598`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 5 r44:qubes-core-agent-linux/qubesagent/firewall.py:NftablesWorker.prepare_rules`: all hits inside `firewall.py`.
  - `qubesidx.py query --tree r44 -k 5 "specialtarget dns dstports firewall rule validation"`: hit `qubes-core-admin/qubes/firewall.py:Rule.on_set_dstports` (`341-347`) and `DstPorts.rule` (`195-197`), confirming dom0 does NOT reject `specialtarget=dns` paired with a port range like `1-1024` or with `proto=icmp`.
- **Confidence:** **medium** — the code bug is 100% certain (`nft -c` confirmed), rated medium because it requires a non-default custom rule combination (`specialtarget=dns` + port range or `proto=icmp`).

---

## LEAD Q44-G-0159-07 | qubes-core-agent-linux/qubesagent/firewall.py:354 | Blocking synchronous DNS in single-threaded `qubes-firewall` stalls all qubes' firewall updates/expirations, delays `update_connected_ips()` after `READY=1`, and preserves stale chains

- **Trust boundary & call chain:**
  - `upstream NetVM or remote authoritative DNS server (for any dsthost= rule) -> sys-firewall` (stalls firewall updates, temporary-rule expirations, and anti-spoofing initialization for **all** qubes sharing `sys-firewall`, while preserving stale permissive chains on the target qube).
  - Call chain: `main` (`firewall.py:698`) -> `FirewallWorker.main` (`firewall.py:350-405`) -> `FirewallWorker.handle_addr` (`firewall.py:312`) -> `NftablesWorker.apply_rules_family` (`firewall.py:634`) -> `NftablesWorker.prepare_rules` (`firewall.py:556`) -> `FirewallWorker.resolve_dns` (`firewall.py:137-154`).

- **Attacker-controlled input, vulnerable code, and mechanism:**
  - An upstream NetVM (or the authoritative nameserver of any domain listed in any qube's `dsthost=` rule) controls DNS response latency (e.g., blackholing UDP queries or stalling TCP DNS replies).
  - Vulnerable code verbatim (`qubes-core-agent-linux/qubesagent/firewall.py:145-148, 350-372`):
    ```python
        try:
            addrinfo = socket.getaddrinfo(fqdn, None,
                (socket.AF_INET6 if family == 6 else socket.AF_INET))
    ```
    ```python
        self.init()
        self.run_firewall_dir()
        if not self.is_custom_persist_enabled():
            self.run_user_script()
        self.sd_notify('READY=1')
        self.qdb.watch('/qubes-firewall/')
        self.qdb.watch('/connected-ips')
        self.qdb.watch('/connected-ips6')
        # initial load
        for source_addr in self.list_targets():
            self.handle_addr(source_addr)
        self.update_connected_ips(4)
        self.update_connected_ips(6)
        while not self.terminate_requested:
            if self.reload_requested:
                clock_monotonic = time.clock_gettime(time.CLOCK_MONOTONIC)
                clock_monotonic = int(clock_monotonic * 1_000_000)
                self.sd_notify(f'RELOADING=1\nMONOTONIC_USEC={clock_monotonic}')
                for source_addr in self.list_targets():
                    self.handle_addr(source_addr)
                self.reload_requested = False
                self.sd_notify('READY=1')
    ```
  - **What goes wrong:**
    1. **Premature `READY=1` before `update_connected_ips()` (`firewall.py:354` vs `361-362`):** `qubes-firewall.service` is ordered `Before=qubes-network.service`. Calling `sd_notify('READY=1')` at line `354` lets `qubes-network.service` enable `ip_forward=1` immediately while `prerouting` and `postrouting` anti-spoofing chains in `qubes-firewall` are still empty (unlike `forward`, which defaults to `drop`, `prerouting` and `postrouting` default to `accept` at lines `667-674`!). Until every initial `handle_addr()` finishes (including any slow `dsthost=` DNS lookups), `update_connected_ips(4)`/`update_connected_ips(6)` have not run — leaving `postrouting` (`oifname != "vif*" daddr @connected_ips drop`) completely empty (and `prerouting` relying solely on `qubes-antispoof.nft` for already-attached vifs).
    2. **Cross-qube head-of-line DoS and extended stale-chain window (`firewall.py:146-147, 359-360, 402, 634`):** Because `FirewallWorker.main()` is strictly single-threaded and `resolve_dns()` calls synchronous `socket.getaddrinfo()` with no timeout, stalling DNS resolution for a single qube's `dsthost=` rules (especially when a qube has N `dsthost=` rules, multiplying libc's ~10–40s retry timeout by N) blocks the entire `qubes-firewall` event loop. During the stall:
       - the target qube's existing `qbs-<ip>` chain (which may be permissive, e.g., before tightening or after an `expire=` rule lapsed, or left behind from an earlier qube with that IP) remains enforced because `prepare_rules()` runs before `flush chain`;
       - **every other qube** on `sys-firewall` cannot have firewall tightening, rule expirations, or `/connected-ips` updates applied until the stalled DNS queries time out;
       - additionally, `SIGHUP` reload (`firewall.py:364-371`) skips `update_connected_ips(4)`/`update_connected_ips(6)`, and lines `361-362, 393, 396` do not catch `RuleApplyError` from `update_connected_ips()`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - At least one qube attached to `sys-firewall` uses `dsthost=` rules (or an upstream NetVM controls DNS). Default Qubes VMs without `dsthost=` rules do not call `resolve_dns()`. Exact stall duration depends on `/etc/resolv.conf` libc resolver `timeout`/`attempts` and whether the upstream returns TCP truncation (`TC=1`) followed by a stalled TCP socket.

- **Decisive verification observation:**
  - Configure `qube-a` on `sys-firewall` with several `dsthost=` rules pointing to a blackholed/stalling authoritative DNS server (or drop DNS replies in the upstream NetVM). Trigger a firewall reload on `qube-a` while simultaneously tightening `qube-b`'s firewall (or rebooting `sys-firewall` and inspecting `nft list chain ip qubes-firewall postrouting` immediately after `qubes-network.service` starts); observe `qube-b`'s firewall update is delayed for tens of seconds (until `qube-a`'s DNS lookups time out) and `postrouting` stays empty after `READY=1` until all initial `handle_addr()` calls finish.

- **Duplicate check:** **Partially KNOWN + new gaps.** Stale chains left behind on reconnect during slow DNS lookup were reported in `ADV:78-LOW-qubesd-net-qube-keeps-old-firewall-rules` (`QubesOS/qubes-core-admin#1042`). Premature `READY=1` before `update_connected_ips()` (leaving `postrouting` anti-spoofing empty after forwarding starts) and cross-qube head-of-line blocking of rule tightening/expirations on unrelated qubes by a remote `dsthost` DNS server are **new**.
- **`r43` status:** Identical vulnerable code in `/srv/lanes/qubeswave/trees/r43/qubes-core-agent-linux/qubesagent/firewall.py:137-154, 344-405`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 5 r44:qubes-core-agent-linux/qubesagent/firewall.py:FirewallWorker.resolve_dns`: hits were `firewall.py:{resolve_dns, dns_addresses, update_dns_info}` and `qubes-setup-dnat-to-ns:{get_dns_resolved, get_dns_resolv_conf}` (no other blocking `getaddrinfo` firewall daemon in `r44`).
  - `qubesidx.py query --tree r44 -k 5 "resolve_dns getaddrinfo blocking firewall reload cleanup delete table"`: returned the same 5 functions in `firewall.py` and `qubes-setup-dnat-to-ns`.
- **Confidence:** **medium** — the single-threaded blocking behavior and `READY=1` ordering are unambiguous in source; practical impact is bounded by resolver timeouts and requires `dsthost=` rules or an upstream NetVM.

---

## LEAD Q44-G-0159-08 | qubes-core-agent-linux/qubesagent/firewall.py:682 | `NftablesWorker.cleanup()` deletes `qubes-firewall` tables on clean stop/restart while base `forward` policy is `accept` (fail-open)

- **Trust boundary & call chain:**
  - **No cross-boundary attacker trigger** (requires root/administrator in the ProxyVM/NetVM to send `SIGTERM` or run `systemctl stop/restart qubes-firewall`); documented as a known fail-open reliability/policy defect affecting all downstream qubes behind `sys-firewall`.
  - Call chain: `SIGTERM` -> `FirewallWorker.terminate` (`firewall.py:407-408`) -> `FirewallWorker.main` (`firewall.py:405`) -> `NftablesWorker.cleanup` (`firewall.py:682-687`) -> `NftablesWorker.run_nft` (`firewall.py:429-437`).

- **Attacker-controlled input, vulnerable code, and mechanism:**
  - No untrusted guest can send `SIGTERM` to `qubes-firewall` in `sys-firewall`.
  - Vulnerable code verbatim (`qubes-core-agent-linux/qubesagent/firewall.py:682-687`):
    ```python
    def cleanup(self):
        nft_cleanup = (
            'delete table ip qubes-firewall\n'
            'delete table ip6 qubes-firewall\n'
        )
        self.run_nft(nft_cleanup)
    ```
  - **What goes wrong:** Deleting `table ip qubes-firewall` and `table ip6 qubes-firewall` removes the `forward { policy drop; }` hook while `qubes-ipv4.nft:22-28` and `qubes-ipv6.nft:28-34` keep `forward { policy accept; }`. During any clean service stop or restart (e.g., package upgrade or manual troubleshooting), all per-qube firewall restrictions disappear and blocked qubes can freely transmit packets until `qubes-firewall` restarts and finishes `init()`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires `qubes-firewall.service` to be stopped or restarted cleanly (`SIGTERM`) while restricted qubes are running behind it (note `qubes-setup-dnat-to-ns:145-149` uses `try-reload-or-restart` which sends `SIGHUP` on `Type=notify-reload`, avoiding `cleanup()`, whereas `systemctl restart/stop` or package scriptlets send `SIGTERM`).

- **Decisive verification observation:**
  - While a restricted qube (`policy=drop`) continuously sends packets through `sys-firewall`, run `systemctl stop qubes-firewall` (or `restart`) in `sys-firewall` and observe blocked packets pass out `sys-firewall`'s uplink until `qubes-firewall` starts again.

- **Duplicate check:** **Already reported (unmerged).** Documented in `ADV:05-LOW-qubes-firewall-stop-and-restart-ip-leak` and open `QubesOS/qubes-issues#11352` (classified as no security impact without a guest trigger).
- **`r43` status:** Identical code in `/srv/lanes/qubeswave/trees/r43/qubes-core-agent-linux/qubesagent/firewall.py:682-687`.
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 5 r44:qubes-core-agent-linux/qubesagent/firewall.py:NftablesWorker.cleanup`: all hits inside `firewall.py` (`NftablesWorker.cleanup`, `FirewallWorker.cleanup`, `main`, `NftablesWorker.init`, `NftablesWorker.run_nft`).
  - `qubesidx.py query --tree r44 -k 5 "resolve_dns getaddrinfo blocking firewall reload cleanup delete table"`: confirmed no other daemon deletes `qubes-firewall` tables.
- **Confidence:** **low** (for security impact, because no untrusted guest can trigger `SIGTERM`; **high** as a documented fail-open operational bug).

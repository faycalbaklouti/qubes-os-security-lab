# Lane 14 (`lane-14-firewall-nft-vpn`) — Cross-Boundary Program Counter (`PC` / `RIP`) Control Proof (`Class A2`)

## Executive Verdict

- **PC Control Classification:** **`Class A2` (Memory-Safe Python / Fixed-Argv Subprocess / Declarative Kernel `nf_tables` Register-VM — Structural Zero `PC` / `RIP` Control)**
- **Pre-Fix `PC` / `RIP` Control:** **`0` (`False`)** — `0` shell/command executions, `0` native crashes, `0` raw FFI/eval sinks
- **Post-Fix `PC` / `RIP` Control:** **`0` (`False`)** — `0` shell/command executions, `0` native crashes, `0` raw FFI/eval sinks
- **Functional Security Fixes Verified (Pre-Fix Failing -> Post-Fix Passing):** **`9/9` advisories & upstream issues `#11320`, `#11321` (`14/14` Lane 14 adversarial boundary pytest tests + `29/29` upstream & patch unit tests = `43/43 PASS`)**

In plain English: every issue in Lane 14 (`qubesagent/firewall.py`, `network/qubes-ipv4.nft`, `network/qubes-ipv6.nft`, `network/qubes-ipv6-disabled.nft`, `network/qubes-iptables`, `network/qubes-setup-dnat-to-ns`, `network/vif-route-qubes`, `network/setup-ip`, and the community VPN guide kill switches) is a **packet-filtering, connection-tracking eviction, IPv6 `resolv.conf` zone-ID parsing, or VPN routing/kill-switch policy defect**. None of these bugs — even under adversarial QubesDB, `/etc/resolv.conf`, or `conntrack` inputs stuffed with shell metacharacters (`fe80::1%eth0;touch /tmp/pwn`, `$(id)`) — can ever corrupt native memory, spawn a shell, or load attacker-controlled bytes into the CPU Program Counter (`RIP` / `PC`).

---

## Covered Issues & Advisories (9 Advisories + `#11320`, `#11321`)

| # | Upstream Issue / ID | Advisory Path | Pre-Fix Defect | Post-Fix Verified Behavior | `PC` Class |
|---|---|---|---|---|---|
| 1 | `#11320` (`H12-04`) | `advisories/01-in-qubes-threat-model-qsb/06-MEDIUM-nftables-forward-missing-iifgroup2-vpn-injection.md` | Historical QSB-folder redirect to `03-MEDIUM-user-created-vpn-qube-upstream-forwarding.md`; `qubes-ipv4.nft` / `qubes-ipv6.nft` `forward` lacked `iifgroup 1` drop | Adds `iifgroup 1 counter drop` to IPv4 & IPv6 `forward` chains while preserving `custom-forward` and group-0 containers/hotspots | **`Class A2`** (`0` `PC`) |
| 2 | `#11321` (`H12-01`, `H12-02`) | `advisories/01-in-qubes-threat-model-qsb/07-MEDIUM-firewall-runtime-tightening-port-and-icmp.md` | `is_blocked()` compares `dstports` as ASCII strings (`'2000' <= '18080'` is `False`); `conntrack_get_connections()` skips portless ICMP/GRE/6in4 and misses pre-DNAT virtual DNS | Converts ports to `int`, parses portless ICMP/ICMPv6/GRE/6in4/`[OFFLOAD]` flows stopping at reply `src=`, checks QubesDB virtual DNS, and omits `--dport` / passes `--icmp-type` | **`Class A2`** (`0` `PC`) |
| 3 | `QSB06-FW-STOP` | `advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md` | `NftablesWorker.cleanup()` runs `delete table ip/ip6 qubes-firewall`, leaving base `forward` `policy accept` open while stopped or restarting | `cleanup()` flushes only `qubes-forward` (keeping `chain forward { policy drop; }` active); `init()` atomically replaces `qubes-firewall` tables in one `nft` transaction | **`Class A2`** (`0` `PC`) |
| 4 | `H12-03` (`h12-04`) | `advisories/02-outside-threat-model-worth-fixing/24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md` | `prepare_rules(..., family=6)` emits `ip6 nexthdr <proto>` (inspects outer IPv6 header byte 6 only, bypassed by `IPV6_DSTOPTS` `PadN` byte 6 = `60`) | Emits `meta l4proto <proto>` (with `icmp` -> `icmpv6`), matching resolved L4 transport protocol past all IPv6 extension headers | **`Class A2`** (`0` `PC`) |
| 5 | `S6-02` | `advisories/02-outside-threat-model-worth-fixing/41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md` *(IPv6 RDNSS firewall fail-open half)* | `dns_addresses(6)` yields raw `fe80::1%eth0` from RDNSS `resolv.conf`; `nft` rejects `@dns-addr` set load in both primary and fallback `drop` (fail-open) | Strips `#`/`;` comments and `%iface` zone IDs and validates literals via `ipaddress.ip_address()`, so IPv6 tightening (`accept` -> `drop`) succeeds fail-closed | **`Class A2`** (`0` `PC`) |
| 6 | `P6-4`, `P6-5` | `advisories/02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md` *(`qubes-iptables` IPv6-off & DNS `conntrack` port-53 flush half)* | `qubes-iptables` checks `$ipt = "ip6tables"` instead of `"ipv6"` (never loading `qubes-ipv6-disabled.nft`); `qubes-setup-dnat-to-ns` leaves established UDP/TCP `:53` `conntrack` flows pointing at old resolver | `qubes-iptables` matches `"ipv6"` and preserves `ip6 qubes custom-input/custom-forward` + `established,related`; `qubes-setup-dnat-to-ns` runs `nft -f -` and flushes UDP/TCP port-53 `conntrack` entries to Qubes virtual DNS IPs | **`Class A2`** (`0` `PC`) |
| 7 | `VPN-35168`, `VPN-19141`, `VPN-38632`, `VPN-19061` | `advisories/03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md` | Four popular forum VPN guides had uplink re-attach default-route restoration (`#35168`), GUI DNS/ICMP exceptions (`#19141`), `type=oneshot` typo (`#38632`), or fast-path `conntrack` persistence | Mitigated via `qvm-service <vpn> disable-default-route on` (`setup-ip` gate), server-only `dom0` `qvm-firewall` rules, early `table inet vpn_killswitch` (`meta oifgroup 1 counter drop`), and `conntrack` flush | **`Class A2`** (`0` `PC`) |
| 8 | `VPN-FORUM-TOP15` | `advisories/03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md` | Popularity-ranked audit of 15 Qubes Forum NetVM/VPN guides (`208,414` views) identifying missing `dom0` backstops, legacy 4.1 `iptables` chains, or DNS switching lags | Two-layer fail-closed reference architecture (`dom0` `qvm-firewall` + in-VM `vpn-killswitch.nft` / `custom-forward` IPv4+IPv6 drop + `P6-5` port-53 `conntrack` flush) | **`Class A2`** (`0` `PC`) |
| 9 | `#11320` (`H12-04`) | `advisories/03-community-vpn-guides-leaks/03-MEDIUM-user-created-vpn-qube-upstream-forwarding.md` | Bounded dummy-tunnel observation: upstream `iifgroup 1` new packets could forward through `table ip/ip6 qubes` `forward` (`policy accept`, only `oifgroup 2` dropped) into a non-group-2 tunnel interface | Adds `iifgroup 1 counter drop` to `network/qubes-ipv4.nft` and `network/qubes-ipv6.nft` while preserving `jump custom-forward` and group-0 container/hotspot bridges | **`Class A2`** (`0` `PC`) |

### Verified Patch Artifacts Tested (`SHA-256`)

- `11320-qubes-core-agent-linux-nft-uplink-forward-main.patch`: `58f7c65c376cdba5c47d14c5e9e97ba716b115f65c42a5ca343a9f74252b660b`
- `11321-qubes-core-agent-linux-conntrack-tightening-main.patch`: `e15a5cf79604e8b3df3164170e2140788a071f1f13d4468e96f25f8b79c4ae97`
- `h12-04-qubes-core-agent-linux-ipv6-l4proto-main.patch`: `32562afbf4d7288b48e2345bca74aba891b2934fcd117caf5fb630efcc02c4b1`
- `qubes-core-agent-linux-firewall-leaks.patch` (commit 1/2 stop/restart atomic tables): `93b0c27c6743ce1b72c2e45bfee1b2ee6d1aad51c9136c0d2aa102fd038f7589`
- `s6-ipc-unpacker-usb-auth/qubes-core-agent-linux-main.patch` (commit 1/2 `S6-02` RDNSS): `1473b5f66602b29c0e30da404796d2a859ff45825d49ec26cc8d0ccd98b945ee`
- `p6-qubesd-net-whonix/qubes-core-agent-linux-main.patch` (`P6-4` IPv6-off + `P6-5` DNS `conntrack` flush): `a376318fcda5b3ae09304753d3b1a0b90769a391c6e5be34077fb012174310a4`

---

## Task 1: Static AST, Subprocess-Argv & Kernel `nf_tables` Declarative Bytecode Proof

### 1(a). Python AST & Subprocess-Argv Boundary Proof (`py_ast_boundary_check.py`)

Running `reproducers/pc-control-proofs/common/py_ast_boundary_check.py --assert-clean` across both `origin/main` (`573c5c057134`) pre-fix and unified post-fix Python files reports **zero findings**:

```text
/srv/qubes-lab/repos/qubes-core-agent-linux/qubesagent/firewall.py: loc=804 native_pc_safe=True findings=0
reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/work/pre_fix/qubesagent/firewall.py: loc=702 native_pc_safe=True findings=0
reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/work/post_fix/qubesagent/firewall.py: loc=820 native_pc_safe=True findings=0
reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/work/pre_fix/network/qubes-setup-dnat-to-ns: loc=154 native_pc_safe=True findings=0
reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/work/post_fix/network/qubes-setup-dnat-to-ns: loc=185 native_pc_safe=True findings=0
```

Exhaustive AST `subprocess.*` / `os.exec*` verification (`test_02_ast_subprocess_and_execvp_strictly_argv_arrays`) confirms:
1. **Zero native memory / dynamic code sinks:** `0` imports of `ctypes`, `cffi`, or `_ctypes`; `0` calls to `eval()`, `exec()`, `compile()`, `pickle.loads()`, `marshal.loads()`, `os.system()`, or `os.popen()`.
2. **Strict `execve` argv arrays (`shell=False`) everywhere:**
   - `NftablesWorker.run_nft()` invokes `subprocess.Popen(['nft', '-f', '/dev/stdin'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)` and pipes UTF-8 rule text via `p.communicate(nft_input.encode())`. No shell is ever invoked; untrusted tokens reach only `libnftables`'s lexer over `/dev/stdin`, which rejects malformed syntax with `returncode != 0` (`RuleApplyError`).
   - `FirewallWorker.conntrack_get_connections()` and `conntrack_drop()` invoke `['conntrack', '-L', '--family', f'ipv{family}', '--src', source]` and `['conntrack', '-D', ...]` strictly as Python `list` argv arrays with `shell=False` (and post-fix validates `source` via `ipaddress.ip_address(source)` before spawning `conntrack -L`).
   - `FirewallWorker.log_error()` invokes `['runuser', '-u', user, '--', 'notify-send', '-t', '8000', '--icon=network-error', msg]` with explicit `--` option-termination and `shell=False`.
   - `network/qubes-setup-dnat-to-ns` validates QubesDB `/qubes-netvm-{primary,secondary}-dns` via `ipaddress.IPv4Address(ns_maybe.decode("ascii", "strict"))` and invokes `subprocess.run(["nft", "-f", "-"], input=..., text=True, check=False)` followed by `subprocess.run(["conntrack", "-D", "--family", "ipv4", "--proto", proto, "--dport", "53", "--dst", vm_ns_], ...)`.
   - `network/qubes-iptables`, `network/vif-route-qubes`, and `network/setup-ip` pass `bash -n`; `qubes-iptables` redirects `qubesdb-read` stdout to `/dev/null` and passes only static `/etc/qubes/qubes-{ipv4,ipv6,ipv6-disabled}.nft` paths to `nft -f`; `vif-route-qubes` enforces `^vif(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$`, `domid <= 32752`, `^[0-9a-f]{2}(:[0-9a-f]{2}){5}$`, and `*[!A-Za-z0-9._]*` skip filters.

### 1(b). Linux Kernel `nft_do_chain()` & Netlink Register-VM Bytecode Proof

Inspection of the Linux 6.18 TCB source (`/srv/qubes-lab/tcb/linux-6.18/net/netfilter/nf_tables_core.c:250-347` and `include/uapi/linux/netfilter/nf_tables.h:22-72`) proves that `nf_tables` rulesets are **non-Turing-complete declarative data-flow filters**:

- **Bounded Virtual Register File (`struct nft_regs regs`):** Holds only `regs.verdict` (`NFT_REG_VERDICT`, `reg 0`) and 64 bytes of scratchpad data (`NFT_REG_1..NFT_REG_4` / `NFT_REG32_00..NFT_REG32_15`). No virtual register maps to or aliases any architectural CPU control register (`RIP`, `RSP`, `RBP`).
- **Closed Static Expression Ops:** `nft_rule_dp_for_each_expr()` dispatches only kernel-registered `const struct nft_expr_ops` evaluators (`nft_cmp_fast_eval`, `nft_bitwise_fast_eval`, `nft_payload_fast_eval`, `nft_meta_get_eval`, `nft_ct_get_fast_eval`, `nft_lookup_eval`, `nft_immediate_eval`, `nft_counter_eval`, etc.) validated at Netlink load time.
- **Bounded Verdict & Acyclic Jump Stack:** `regs.verdict.code` can only yield Netfilter verdicts (`NF_ACCEPT`, `NF_DROP`, `NF_QUEUE`, `NF_STOLEN`) or internal chain transitions (`NFT_CONTINUE`, `NFT_BREAK`, `NFT_JUMP`, `NFT_GOTO`, `NFT_RETURN`) bounded by `struct nft_jumpstack jumpstack[NFT_JUMP_STACK_SIZE]` (`if (WARN_ON_ONCE(stackptr >= NFT_JUMP_STACK_SIZE)) return NF_DROP;`) and loop-checked at load time (`nf_tables_check_loops()`).

Dry-run Netlink bytecode compilation (`sudo -n unshare -n /usr/sbin/nft --debug=netlink -c -f -`) across all Qubes and VPN `.nft` rulesets confirms every emitted instruction belongs exclusively to `{bitwise, cmp, counter, ct, flow_offload, immediate, lookup, masq, meta, nat, payload, reject}` targeting `reg 0` or `reg 1`:

1. **`#11320` Uplink Forward Drop (`network/qubes-ipv4.nft` & `network/qubes-ipv6.nft`):**
   ```text
   ip qubes forward
     [ meta load iifgroup => reg 1 ]
     [ cmp eq reg 1 0x00000001 ]
     [ counter pkts 0 bytes 0 ]
     [ immediate reg 0 drop ]
   ```
2. **`h12-04` (`24-MEDIUM-OPTIN`) IPv6 Extension-Header Fix (`qubesagent/firewall.py`):**
   - Pre-fix (`ip6 nexthdr udp` — outer header byte 6 only):
     ```text
     [ payload load 1b @ network header + 6 => reg 1 ]
     [ cmp eq reg 1 0x00000011 ]
     ```
   - Post-fix (`meta l4proto udp` — kernel-resolved transport header past `PadN` / extension headers):
     ```text
     [ meta load l4proto => reg 1 ]
     [ cmp eq reg 1 0x00000011 ]
     ```
3. **Fail-Closed VPN Kill Switch (`WORKAROUNDS.md` §8 & `03-community-vpn-guides-leaks/{01,02,03}`):**
   ```text
   inet vpn_killswitch forward
     [ meta load oifgroup => reg 1 ]
     [ cmp eq reg 1 0x00000001 ]
     [ counter pkts 0 bytes 0 ]
     [ immediate reg 0 drop ]
   ```

---

## Task 2: Executable Adversarial Boundary & Pre/Post Verification Suite

All tests live in `tests/test_pc_firewall_nft_vpn.py` and are orchestrated by `tests/run_test.py` (full verbatim trace in `results.log`):

1. `test_01_py_ast_boundary_check_clean_pre_and_post` — `py_ast_boundary_check.py --json --assert-clean` passes on pre-fix and post-fix `firewall.py` and `qubes-setup-dnat-to-ns` (`findings=0`).
2. `test_02_ast_subprocess_and_execvp_strictly_argv_arrays` — AST audit of all `14+` `subprocess.*` and `os.execvp` call sites (`shell=False`, argv sequences, `nft -f /dev/stdin` / `nft -f -`).
3. `test_03_shell_scripts_syntax_and_input_validation_gates` — `bash -n` and input regex audit on `qubes-iptables`, `vif-route-qubes`, `setup-ip`.
4. `test_04_kernel_nft_do_chain_and_declarative_bytecode_invariance` — Linux 6.18 `nft_do_chain()` bounds check + `nft --debug=netlink -c` opcode/register verification across all base `.nft` files.
5. `test_05_qubesdb_shell_metacharacters_pre_and_post_zero_exec` — Injects `$(id)`, `$(touch_<canary>)`, and `;touch_pwn_qdb_canary_$(id)` into QubesDB firewall rule options, actions, target addresses, `/connected-ips`, and `/default-user` against real `unshare -n nft -c -f -`: **0 shell executions, 0 native crashes, 0 `PC` control** in both pre-fix and post-fix.
6. `test_06_ipv6_rdnss_percent_iface_and_metachar_41_medium_s6_02` — Tests `nameserver fe80::1%eth0;touch /tmp/pwn` and `fe80::3%ens5 # kernel RDNSS` in `/etc/resolv.conf`: proves **0 shell executions** (`/tmp/pwn` and canary untouched) in both pre-fix and post-fix, reproduces pre-fix `nft` rejection (`rc != 0`, fail-open), and proves post-fix `%iface`/comment stripping + `ipaddress.ip_address()` validation compiles cleanly (`rc == 0`, fail-closed).
7. `test_07_issue_11321_dstports_2000_18080_and_mixed_digit_ranges` — Reproduces pre-fix ASCII range bug on `dstports="2000-18080"` (`'2000' <= '18080'` is `False`, failing open on ports `2000`, `9999`, `18080`) and whitelist `1024-65535` (`'443'` left open), then proves post-fix integer bounds block `2000..18080` and `443` accurately (`0` `PC` control).
8. `test_08_issue_11321_portless_icmp_gre_offload_and_virtual_dns_conntrack` — Reproduces pre-fix skipping of portless ICMP (`type=8`), GRE (`47`), 6in4 (`unknown 41`), `[OFFLOAD]` TCP:18080, and pre-DNAT virtual DNS (`10.139.1.1:53`) + adversarial `conntrack` metacharacters, then proves post-fix parses and evicts all 5 newly blocked flows via strict argv `conntrack -D` (`0` shell execution, `0` `PC` control).
9. `test_09_issue_h12_04_ipv6_exthdr_nexthdr_vs_meta_l4proto` — Proves `ip6 nexthdr` -> `meta l4proto` Netlink bytecode transformation (`payload load 1b @ network header + 6` -> `meta load l4proto`) and declarative register invariance.
10. `test_10_issue_11320_uplink_iifgroup1_forward_drop_ipv4_and_ipv6` — Proves `#11320` `iifgroup 1 counter drop` presence and Netlink bytecode in IPv4 and IPv6 `forward` chains.
11. `test_11_advisory_05_low_firewall_stop_and_restart_atomic_tables` — Proves `05-LOW` `flush chain ... qubes-forward` on stop and single-transaction atomic table replacement on start via `nft --debug=netlink -c`.
12. `test_12_advisory_49_qubes_iptables_ipv6_off_and_dns_conntrack_flush` — Proves `qubes-iptables` loads `qubes-ipv6-disabled.nft` when IPv6 is disabled (ignoring adversarial `qubesdb-read` stdout `$(touch <canary>);id` and preserving `ip6 qubes custom-forward` for VPN scripts) and `qubes-setup-dnat-to-ns` flushes all 4 UDP/TCP port-53 `conntrack` tuples while rejecting metacharacter QubesDB DNS strings.
13. `test_13_community_vpn_guides_01_02_03_failclosed_killswitch_and_setup_ip` — Compiles the full composite stack (`qubes-antispoof.nft` + `qubes-ipv4.nft` + `qubes-ipv6-disabled.nft` + `vpn-killswitch.nft` + forum guide `custom-forward` rules + `vif-route-qubes` `qubes-nat-accel` flowtable) into verified declarative Netlink bytecode and checks `setup-ip` `disable-default-route` gates.
14. `test_14_upstream_and_patch_regression_suites_all_pass` — Runs all `29/29` upstream & verified-patch unit tests (`qubesagent.test_firewall`, `qubesagent.test_firewall_leaks`, `qubesagent.test_qubes_iptables`).

### Re-run Command on `aws`

```bash
# Full lab mode (git-archived /srv/qubes-lab/repos + patches + isolated-netns nft -c):
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/run_test.py --require-lab

# Clean-clone standalone mode (uses tests/standalone_fixtures/ + /tmp/pc_lane14_* temp worktree):
PYTHONDONTWRITEBYTECODE=1 python3 -B tests/run_test.py
```

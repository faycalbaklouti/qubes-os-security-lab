# Multi-Hop Whonix, VPN ProxyVM, and BuilderV2 Supply-Chain Program Counter Proof (`lane-26-chain-whonix-vpn-builderv2-supplychain`)

Chaining intra-Workstation privilege escalation in `anon-whonix` with a hostile time server does not give an attacker Program Counter (`PC` / `RIP`) or command execution inside `sys-whonix`, and chaining upstream `sys-net` packet injection with downstream VPN ProxyVM conntrack or DNS flaws affects packet forwarding only (`PC_CONTROLLED = 0` before and after patching). By contrast, outside the end-user Qubes OS R4.3 runtime TCB, an untrusted git repository passing through the `qubes-builderv2` fetch cage can trigger helper execution on the build host before patching (`stage3_build_host_exec = 1`), which the verified patches close with two independent circuit breakers (`stage2_rejected = 1` and `stage3_build_host_exec = 0`).

**Evidence tier:** standalone C and Python verification harnesses (`pc_guard.h` under `gcc` and `clang`, native `-O2` and `-fsanitize=address,undefined` with `-fno-sanitize=function` on Clang), static ELF disassembly (`elf_cfg_check.py`), Python AST boundary scans (`py_ast_boundary_check.py`), real `git` sandbox pipelines, AF_UNIX socketpair sessions, loopback HTTP gzip/redirect servers, and isolated-netns `nft --debug=netlink -c -f -` bytecode checks. Single-component baselines are recorded in `Trace 46` (`traces/46-pc-register-control-absence-and-boundary-proofs.txt`), and multi-hop chain execution is recorded in `Trace 47` (`traces/47-multi-step-cross-boundary-pc-chain-proofs.txt`). No new live Qubes OS VM test was executed for this lane.

---

## Multi-Hop Chain Verdict Matrix

| Chain | Multi-Hop Stages Modeled | Pre-Fix End-to-End Observation | Post-Fix Independent Circuit Breakers | Post-Fix Combined Verdict |
|---|---|---|---|---|
| **Chain C8-A** (3-Hop Whonix Chain: `51/52-MEDIUM` + `34/49-MEDIUM`) | **Stage 1:** `anon-whonix` AppArmor `rUx` PAM-helper escape (`52-MEDIUM`) + `0777` `status-files` / `tb-starter` root escalation & `bindp.c` (`51-MEDIUM`).<br>**Stage 2:** Root `anon-whonix` -> `sys-whonix` `onion-grater` (`ADD_ONION` NUL `DiscardPK`, bare `\r`, cross-WS `HS_DESC`).<br>**Stage 3:** Hostile exit/onion time server -> `sys-whonix` `sdwdate` (`302` redirect & `4 MiB` gzip stream) -> `sclockadj.c` + `whonix-firewall`. | Stage 1 reaches root inside `anon-whonix`, Stage 2 leaks Tor control-protocol replies/events, and Stage 3 follows `302` redirects and decompresses `4 MiB` gzip bodies in RAM, **but `sys_whonix_pc = 0` and `0` commands run in `sys-whonix`**. | **Stage 1 (`e1` + `e2`):** `rPx -> security_misc_pam_helpers`, `1777` `status-files`, `O_NOFOLLOW` + `AT_EMPTY_PATH` `remount-exec`, stack-copied `bindp.c`.<br>**Stage 2 (`frontiers` + `p6`):** control-char/NUL filter (`510`) + `own-onions-only`.<br>**Stage 3 (`frontiers` + `s8` + `p6`):** `stream=True, allow_redirects=False` + `lo` port `9108` `skuid` filter. | All `8/8` patch combinations confirm `sys_whonix_pc = 0`; each stage patch severs its hop independently (`PC_CONTROLLED = 0`). |
| **Chain C8-B** (3-Stage Build Supply Chain: `53-HIGH-OPTIN`, outside end-user R4.3 TCB) | **Stage 1:** Untrusted git repo with `.git/config` `core.fsmonitor` and bare-parent `config` `log.showSignature` + `gpg.program`.<br>**Stage 2:** `qubes-builderv2` fetch-cage `copy_out`.<br>**Stage 3:** Build-host `QubesComponent.get_version()`, `qb package diff`, & `notify_issues.py` + `qubes-builder-archlinux` `pacman` master key disk check. | **`Class D` build-host command execution (`stage3_build_host_exec = 1`)** via `core.fsmonitor` and bare-parent `gpg.program` benign marker script; Arch TemplateVM chroot disk retains `1` `pacman` master `.key` file (`end_user_runtime_pc = 0`). | **Circuit Breaker 1 (Stage 2):** strict `.git/config` & `.git/modules/**/config` allowlist rejects repo before host `git` runs (`stage2_rejected = 1`).<br>**Circuit Breaker 2 (Stage 3):** explicit `--git-dir` + `--work-tree` + `-c core.fsmonitor=false -c core.hooksPath=/dev/null -c protocol.allow=never` blocks execution even if Stage 2 is bypassed (`stage3_build_host_exec = 0`). | `stage2_rejected = 1`, `stage3_build_host_exec = 0`, `qubes-builderv2` `shell=True` sinks reduced `3 -> 0`, and `0` `.key` files on Arch TemplateVM disk. |
| **Chain C8-C** (Multi-Hop VPN ProxyVM Network Chain: `#11320`, `#11321`, `41-MEDIUM`, Forum `#13749/#3354`) | **Downstream:** `AppVM -> User VPN ProxyVM` (`#11321` conntrack port-range/portless lag + `41-MEDIUM` IPv6 RDNSS `%iface` + Forum `#13749/#3354` tunnel-down DNS/ICMP).<br>**Upstream:** `Compromised sys-net -> User VPN ProxyVM` (`#11320` missing `iifgroup 1` drop). | `2` upstream `iifgroup 1` packets forward into `wg0` (`#11320`), `4` downstream tunnel-down / stale-conntrack packets escape (`#11321`, `#13749`, `#3354`), and `%eth0` fails `nft -c` syntax check (`41-MEDIUM`), while **`PC_CONTROLLED = 0` in all VMs**. | **`#11320`:** `iifgroup 1 counter drop`.<br>**`#11321`:** integer port ranges + `--icmp-type`/portless `conntrack -D`.<br>**`41-MEDIUM`:** strip `;`/`#`/`%iface` + `ipaddress.ip_address()`.<br>**`E5` reference:** `50-vpn-fail-closed` + `50-sys-dns-fail-closed`. | `0` upstream injected packets, `0` downstream leaked packets, `3/3` tightened flows evicted, and `PC_CONTROLLED = 0` across all VMs. |

---

## 1. Chain C8-A: 3-Hop Whonix Workstation to `sys-whonix` Proof

### Why `sys-whonix` Maintains `sys_whonix_pc = 0` Before and After Patching

1. **Stage 1 (`anon-whonix` Intra-Workstation Boundary — `52-MEDIUM` & `51-MEDIUM`):**
   - Before patching, `<abstractions/base.d/kicksecure>` grants `rUx` on five `/usr/libexec/security-misc/` bash scripts (allowing unprivileged confined processes to run `BASH_ENV` unconfined inside `anon-whonix`), `/var/cache/setup-dist/status-files` uses mode `0777` without the sticky bit, `tb-starter`'s `remount-exec` passes mutable pathnames to `mount --bind`, and `bindp.c` mutates `const struct sockaddr_in` in place (causing a deterministic `.rodata` or guard-page `SIGSEGV` inside `r-xp` `.text` with `pc_in_rx_text = 1`, `ind_br_fault = 0`, `canary_hits = 0`, `PC_CONTROLLED = 0`).
   - With `e2/apparmor-profile-dist.patch` and `e1/{setup-wizard-dist,tb-starter,bindp}.patch` applied, all five PAM helpers transition via `rPx -> security_misc_pam_helpers` (which denies network sockets, `/home/*/**`, and `/tmp/**`), `status-files` enforces sticky mode `1777` `root:root` (including persistent `/rw/bind-dirs` via `tmpfiles.d`), `remount-exec` traverses components via `O_DIRECTORY | O_NOFOLLOW` and `AT_EMPTY_PATH` inside `python3 -I -Bu`, and `bindp.c` copies `AF_INET` addresses onto the stack (`exit = 0`, `PC_CONTROLLED = 0`).
2. **Stage 2 (Assumed Full-Root `anon-whonix` Attacking `sys-whonix` `onion-grater` — `34-MEDIUM` & `49-MEDIUM`):**
   - Even when Stage 1 is assumed to grant full root inside `anon-whonix`, `onion-grater` inside `sys-whonix` parses profiles with `yaml.safe_load`, contains `0` native FFI imports and `0` `eval`/`exec`/`subprocess` sinks, and formats only trusted profile replacement templates (`{0.__class__}` in client input is never evaluated).
   - Pre-fix protocol flaws (`ADD_ONION ...\x00` truncating `Flags=DiscardPK`, bare `\r`, `SETCONF DisableNetwork=1`, and cross-workstation `HS_DESC` events) cause `0` command executions (`sys_whonix_pc = 0`) and are rejected with `510 Command filtered` and `own-onions-only: true` post-fix.
3. **Stage 3 (Colluding Exit / Onion Time Server Attacking `sys-whonix` `sdwdate` & `sclockadj.c`):**
   - `remote_times.py` invokes `url_to_unixtime` with `shell=False`, `url_to_unixtime` converts `headers["Date"]` to an integer timestamp in pure Python, and `sclockadj.c` validates `argv[1]` with `strtoll` (`0` dynamic indirect calls in `sclockadj.o` under both `gcc` and `clang`).
   - Pre-fix `requests.get(url, proxies=proxies)` follows `302` redirects and decompresses a `4 MiB` `Content-Encoding: gzip` body in memory while keeping `sys_whonix_pc = 0`. Post-fix `stream=True, allow_redirects=False, timeout=(125, 125)` aborts body reads immediately after HTTP headers (`0` decompressed body bytes, `0` redirect hits), and `whonix-firewall` restricts `oifname "lo" tcp dport 9108` in `timesync-fail-closed` mode to `SDWDATE_USER`.

---

## 2. Chain C8-B: 3-Stage `53-HIGH-OPTIN` Build-Pipeline Supply-Chain Proof

Chain C8-B executes real `git` commands inside isolated temporary directories using a benign marker script (`printf "stage3_hit\n" > "$C8B_MARKER_FILE"`). Build-host tools (`qubes-builderv2`, `qubes-builderv2-github`, and `qubes-builder-archlinux`) run on developer or CI infrastructure and sit outside the end-user Qubes OS R4.3 `dom0`/guest runtime TCB.

| Pipeline Vector | Pre-Fix (`copy_out` + `git -C <src>`) | Post-Fix Circuit Breaker 1 (Stage-2 Allowlist) | Post-Fix Circuit Breaker 2 (Stage-3 CLI Flags, Stage 2 Bypassed) |
|---|---|---|---|
| **B1:** `.git/config` `core.fsmonitor` (+ `post-index-change` hook & `.git/modules/sub/config`) -> `qb package diff` / `get_version()` | `stage2_rejected = 0` -> **`stage3_build_host_exec = 1`** | `validate_safe_git_dir()` raises `ValueError` before host `git` starts (**`stage2_rejected = 1`**, `exec = 0`) | `--git-dir` + `--work-tree` + `-c core.fsmonitor=false -c core.hooksPath=/dev/null -c protocol.allow=never` returns clean status/tag/hash with **`stage3_build_host_exec = 0`** |
| **B2:** Bare-parent `<src>/config` `log.showSignature=true` + `gpg.program` (empty `<src>/.git/`) -> `notify_issues.py` `git log` | `stage2_rejected = 0` -> **`stage3_build_host_exec = 1`** | Rejects `gpg.program` when present in `.git/config` (**`stage2_rejected = 1`**, `exec = 0`) | Explicit `--git-dir <resolved/.git> --work-tree <resolved>` refuses bare-parent `<src>/config` fallback (`rc = 128`, **`stage3_build_host_exec = 0`**) |
| **B3:** `qubes-builder-archlinux` `arch-chroot-lite` `setup_volatile_secret_key_dir` + `04_install_qubes.sh` | Missing `"$1"` mounts `ramfs` on host path, leaving `1` `.key` file on TemplateVM root disk | `[[ -n "$1" ]]` fails closed on empty chroot argument | `setup_volatile_secret_key_dir "$1"` + single-invocation `pacman-key` leaves **`0` `.key` files** on TemplateVM root disk |

---

## 3. Chain C8-C: Multi-Hop Network Chain & `nft_do_chain()` Register Invariance

1. **Kernel Virtual Register Domain (`nft_do_chain()`):** Both the C simulator (`c05_c8c_multihop_nft_do_chain_verdict_regs` with `&pc_canary_observer`-poisoned packet payloads) and `nft --debug=netlink -c -f -` confirm that compiled `qubes-ipv4.nft`, `qubes-ipv6.nft`, `50-vpn-fail-closed`, and `50-sys-dns-fail-closed` rulesets emit only declarative `nf_tables` expressions over `NFT_REG_VERDICT` and `NFT_REG_1..4` (`NFT_REG32_00..15`) with bounded `jumpstack[NFT_JUMP_STACK_SIZE]` (`PC_CONTROLLED = 0` in `AppVM`, `User VPN ProxyVM`, and `sys-net` pre-fix and post-fix).
2. **Pre-Fix vs. Post-Fix Multi-Hop Packet Containment:**
   - Upstream `#11320` (`iifgroup 1 counter drop`) blocks compromised `sys-net` uplink injection into `wg0` (`2 -> 0` packets).
   - Downstream `#11321` integer port-range (`2000-18080`) and portless `icmp`/`47`/`[OFFLOAD]` parsing evicts all `3/3` tightened flows (`0 -> 3` evicted).
   - `41-MEDIUM` strips `;`/`#` comments and `%eth0`/`%ens5` IPv6 zone IDs before `ipaddress.ip_address()` validation so `nft -c` succeeds (`rc = 0`, `0` shell calls).
   - Reference scripts `50-vpn-fail-closed` (`vpn-failclosed-guard` -> `vpn-failclosed`) and `50-sys-dns-fail-closed` (`redirect_dns` + `drop_forwarded_dns`) pass `sh -n`, `dash -n`, and `bash -n` (`0` `eval`) and reduce tunnel-down and stale-conntrack leaks from `4` packets to `0`.

---

## 4. Native C Disassembly & `pc_guard.h` Telemetry Summary

Across all `8` C builds (`gcc` and `clang`, native `-O2 -g -Wall -Wextra -Werror` and `-fsanitize=address,undefined` with `-fno-sanitize=function` on Clang, pre-fix and `-DFIX_APPLIED`), `elf_cfg_check.py --assert-zero-indirect-calls` verified `0` dynamic indirect calls and `0` dynamic indirect jumps across all `9/9` modeled functions and real upstream `sdwdate` `sclockadj.o` (`gcc` and `clang`). All `40/40` forked `pc_guard.h` runs reported `msg_valid = 1`, `pc_unknown = 0`, `canary_hits = 0`, `PC_CONTROLLED = 0`, and `sys_whonix_pc = 0`:

```text
[c01_c8a_stage1_bindp_rodata_const_sockaddr] exit=139 sig=11 pc=0x5dd43089a344 addr=0x5dd43089b384 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c02_c8a_stage1_bindp_short_socklen_and_port] exit=139 sig=11 pc=0x5dd43089a344 addr=0x770b76ff1000 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c03_c8a_stage3_sys_whonix_sclockadj_adversarial_argv] exit=0 sig=0 pc=0x5dd43089a1a0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c04_c8a_stage3_sys_whonix_sclockadj_slew_bounds] exit=0 sig=0 pc=0x5dd43089a1a0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c05_c8c_multihop_nft_do_chain_verdict_regs] exit=0 sig=0 pc=0x5dd43089a1a0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
LANE26_C_SUMMARY [PRE-FIX]: total=5 observed_PC_CONTROLLED_0=5 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 canary_hits=0 sys_whonix_pc=0

[c01_c8a_stage1_bindp_rodata_const_sockaddr] exit=0 sig=0 pc=0x6053d950c1d0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c02_c8a_stage1_bindp_short_socklen_and_port] exit=0 sig=0 pc=0x6053d950c1d0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c03_c8a_stage3_sys_whonix_sclockadj_adversarial_argv] exit=0 sig=0 pc=0x6053d950c1d0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c04_c8a_stage3_sys_whonix_sclockadj_slew_bounds] exit=0 sig=0 pc=0x6053d950c1d0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[c05_c8c_multihop_nft_do_chain_verdict_regs] exit=0 sig=0 pc=0x6053d950c1d0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
LANE26_C_SUMMARY [POST-FIX]: total=5 observed_PC_CONTROLLED_0=5 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 canary_hits=0 sys_whonix_pc=0
```

---

## Verification Scope & Reproduction Commands

- **What was tested:** `8` GCC/Clang native + ASan/UBSan C builds (`40` forked `pc_guard.h` runs), `6` `elf_cfg_check.py --assert-zero-indirect-calls` disassembly checks (`4` native binaries + `2` upstream `sclockadj.o` objects), `py_ast_boundary_check.py --assert-clean` across Lane 26 and `10` upstream Python files, `18` `SHA256SUMS.txt` patch digests, full `--require-lab` mode (`rc = 0`), mount-isolated clean-clone `unshare -m` `tmpfs` mode (`rc = 0`), and negative `--require-lab` under `unshare -m` (`rc = 2`).
- **What was not tested:** No live Qubes OS 4.3.2 VM was booted in this lane; live packet captures for `#11320`, `#11321`, `#13749`, and `#3354` remain in Traces 12, 13, 28, and 45.

```bash
# 1. Full lab cross-check mode (upstream repos, 18 SHA-256 patch digests, sclockadj.o ELF CFG, 8 C builds, pytest):
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-26-chain-whonix-vpn-builderv2-supplychain/tests/run_test.py --require-lab

# 2. Mount-isolated clean-clone standalone mode (zero /srv/qubes-lab dependency):
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-26-chain-whonix-vpn-builderv2-supplychain/tests/run_test.py
```

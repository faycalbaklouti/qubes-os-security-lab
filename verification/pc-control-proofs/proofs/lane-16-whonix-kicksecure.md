# Lane 16 (`lane-16-whonix-kicksecure`) — Cross-Boundary Program Counter (`PC` / `RIP`) Control Proof

## Plain-English Summary

Across all Whonix 18 and Kicksecure findings in **Advisories 15-LOW, 34-MEDIUM, 44-LOW, and 49-MEDIUM (§5 Whonix)**, an attacker across a Tor control-port socket, a remote `.onion` HTTP time server, or an unprivileged `/home/user` account gains **zero Program Counter (`PC` / `RIP`) control (`PC_CONTROLLED == 0`)** and **zero shell or dynamic code execution**, both **before** and **after** every patch:

- **`Class A1` (Native C / Kernel arithmetic with static CFG — `tirdad` & `sdwdate` `sclockadj.c`):** `tirdad`'s TCP Initial Sequence Number (ISN) and timestamp-offset (`ts_off`) functions perform pure integer CSPRNG reads and SipHash-2-4 arithmetic with **0 dynamic indirect calls**, **0 indirect jumps**, and **0 memory-safety defects**. Linux `livepatch` redirects to `tirdad` via `ftrace` instruction-pointer replacement (`ftrace_regs_set_instruction_pointer` + `RET`), not via an indirect C function-pointer call — matching the live booted Clang kCFI `6.18.65` kernel test (`124/124` TCP connections without panic) that refuted the retracted `S8-TIR-01` claim.
- **`Class A2` (Memory-safe Python 3, fixed-argv POSIX/Bash scripts, `yaml.safe_load`, and declarative `nf_tables` / qrexec policies):** `onion-grater`, `sdwdate` (`url_to_unixtime`), `qubes-whonix` (`replace-ips`, `qubes-remote-support-provider`), `qubes-core-admin-addon-whonix`, `qubes-core-admin-addon-kicksecure`, `whonix-firewall`, `sdwdate-gui`, `tor-ctrl-onion`, and `anon-gw-anonymizer-config` contain **0 native FFI imports (`ctypes`/`cffi`)**, **0 `eval`/`exec`/`compile` calls**, **0 `yaml.load` calls** (100% `yaml.safe_load`), and **0 `subprocess(..., shell=True)` sinks**. All bugs are pure protocol-filtering, HTTP body-streaming, symlink/FIFO file-flag, `0600` file-mode, or declarative `nftables` / dom0 guard-rail logic defects, all deterministically fixed post-patch.

---

## Scope & Verdict Matrix

| Advisory | Components & Finding IDs | Verified Patch(es) (`origin/HEAD` clean) | PC Class | Pre-Fix `PC_CONTROLLED` | Post-Fix `PC_CONTROLLED` | Post-Fix Security Logic |
|---|---|---|---|---:|---:|---|
| **`15-LOW`** | `qubes-core-admin-addon-whonix` (`cc2b3689c8e0`): `on_ws_netvm_check`, `80-whonix.policy` `@dispvm:@tag:anon-vm`, tag sync, inherited `whonix-gw` | `patches/qubes-core-admin-addon-whonix.patch` (`18074b28...`) | **Class A2** | `0` | `0` | **PASS** (refuses clearnet NetVM, allows VPN->`sys-whonix` chain, restricts `@dispvm`) |
| **`34-MEDIUM`** | `onion-grater` (`347c8f0af8c7`): `OG-01..03`, `OG-05..06` (`40_bisq` `SETCONF`/`HS_DESC`, `\|` alternation, multiline `650-`/`650+`, merger `None`); `sdwdate` (`8bc75a5fcfb5`): `SDW-01` (`url_to_unixtime` `stream=True`, `allow_redirects=False`); `qubes-whonix` (`f4176a737239`): `QW-01..02` (`replace-ips` token boundaries, `qubes-remote-support-provider`) | `frontiers/onion-grater-main.patch` (`f8fc4672...`), `frontiers/sdwdate-main.patch` (`0fd96b33...`), `frontiers/qubes-whonix-main.patch` (`80cfe24b...`) | **Class A2** (+ **Class A1** `sclockadj.c`) | `0` | `0` | **PASS** (`DisableNetwork=1` blocked, `own-onions-only` enforced, 8 MiB stream aborted after headers, 302 redirect blocked, `210.152.152.10` / `::10a` preserved) |
| **`44-LOW`** | `tirdad` (`abf518dcdd98`): `S8-TIR-02..03` (deterministic SipHash `ts_off` for SYN cookies; `S8-TIR-01` kCFI panic **refuted**); `whonix-firewall` (`919cbd6973ba`): `S8-WF-01..02` (`meta l4proto != tcp`, `EXT_IF` `iifname`); `qubes-whonix`: `S8-QW-01` (`/home/user` `O_DIRECTORY\|O_NOFOLLOW` + `O_NONBLOCK`); `sdwdate-gui` (`3b694602a541`): `S8-SG-01/03`; `tor-ctrl` (`9af286c85f56`): `S8-TC-01` (`0600` keys); `anon-gw-anonymizer-config` (`d498a4a66076`): `S8-AG-01/02`; `qubes-core-admin-addon-kicksecure` (`a889f1999fff`): `S8-KS-01` | `s8-whonix-kicksecure/{tirdad,whonix-firewall,qubes-whonix,sdwdate-gui,tor-ctrl,anon-gw-anonymizer-config,qubes-core-admin-addon-kicksecure}.patch` | **Class A1** (`tirdad`) + **Class A2** | `0` | `0` | **PASS** (deterministic SYN-cookie `ts_off` + CSPRNG `seq`; leaf/dir symlinks & FIFO rejected; `0644 -> 0600` keys; `meta l4proto != tcp`) |
| **`49-MEDIUM` (§5 Whonix)** | `onion-grater`: `P6-6` (`40_cwtch`/`40_haveno`/`40_onionshare` `own-onions-only`, `40_wahay` `\x00` `DiscardPK` truncation, bare `\r`, non-ASCII safety, `tor-browser-mode` `circuit-status`); `whonix-firewall`: `P6-7` (`timesync-fail-closed` `oifname "lo"` port `9108` `skuid` & local Tor port block, `nd-redirect`/internal RA drop) | `p6-qubesd-net-whonix/onion-grater-main.patch` (`15b25305...`), `p6-qubesd-net-whonix/whonix-firewall.patch` (`8daf800e...`) | **Class A2** | `0` | `0` | **PASS** (cross-WS `HS_DESC` dropped across all 4 profiles; `\x00`, `\r`, & non-ASCII filtered `510`; `lo` port `9108` restricted to `SDWDATE_USER`) |

---

## 1. Native C & Kernel ELF CFG Disassembly Proof (`tirdad` & `sclockadj.c`)

### 1.1 `elf_cfg_check.py --assert-zero-indirect-calls` Results

Both real Linux Kbuild (`7.0.0-1018-aws` headers) and userspace `-O2 -g -Wall -Wextra -Werror` `.o` objects were inspected with `reproducers/pc-control-proofs/common/elf_cfg_check.py`:

| ELF Object | Build Target | Functions Matched | `dyn_indirect_calls` | `dyn_indirect_jmps` | Verdict |
|---|---|---:|---:|---:|---|
| `tirdad.o` (pre-fix) | Linux Kbuild `7.0.0-1018-aws` | `12` (`secure_tcp_seq_and_ts_off_hooked`, `secure_tcpv6_seq_and_ts_off_hooked`, `get_isn_ts`, `hook_init`, `cleanup_module`, `_s_out` + `__pfx_*`) | **`0`** | **`0`** | **PASS** |
| `tirdad.o` (post-fix) | Linux Kbuild `7.0.0-1018-aws` | `10` (`secure_tcp_seq_and_ts_off_hooked`, `secure_tcpv6_seq_and_ts_off_hooked`, `hook_init`, `cleanup_module`, `_s_out` + `__pfx_*`) | **`0`** | **`0`** | **PASS** |
| `tirdad_usr_pre.o` | Userspace `-O2 -g` (`6.18+` API) | `6` | **`0`** | **`0`** | **PASS** |
| `tirdad_usr_post.o` | Userspace `-O2 -g -Wall -Wextra -Werror` (`6.18+` API) | `5` | **`0`** | **`0`** | **PASS** |
| `tirdad_usr_post_legacy.o` | Userspace `-O2 -g -Wall -Wextra -Werror` (`<6.18.17` API) | `6` (`get_isn`, `secure_tcp_seq_hooked`, `secure_tcpv6_seq_hooked`, `hook_init`, `hook_exit`, `_s_out`) | **`0`** | **`0`** | **PASS** |
| `sclockadj.o` (`sdwdate`) | Userspace `-O2 -g -Wall -Wextra -Werror` | `4` (`change_time_by_nanoseconds`, `main` + `.cold`) | **`0`** | **`0`** | **PASS** |

### 1.2 Why `livepatch` Does Not Use Indirect Function-Pointer Calls (Refuted `S8-TIR-01` kCFI Claim)

1. **Direct Callsites:** All Linux kernel callers invoke `secure_tcp_seq_and_ts_off()` and `secure_tcpv6_seq_and_ts_off()` via direct `call` instructions (emitting zero Clang kCFI `__cfi_*` indirect-call hash checks at the callsite).
2. **`ftrace` Instruction-Pointer Redirection:** In `/srv/qubes-lab/tcb/linux-6.18/kernel/livepatch/patch.c:120`, `klp_ftrace_handler()` redirects execution at function entry (`__fentry__`) by rewriting the saved return RIP in `struct ftrace_regs`:
   ```c
   ftrace_regs_set_instruction_pointer(fregs, (unsigned long)func->new_func);
   ```
   When the `ftrace` trampoline returns via `RET`, execution lands directly at `secure_tcp_seq_and_ts_off_hooked` (an immutable static `.text` address inside `tirdad.ko`), never executing a C-level indirect `call *%reg`. Furthermore, on x86_64 SysV ABI, an 8-byte `union tcp_seq_and_ts_off` and `u64` both return in `%rax`.
3. **Matches Live Booted Clang kCFI `6.18.65` Kernel Test:** In hostile review `15-opus-review-s8`, unpatched `tirdad` was loaded on a booted Clang kCFI `6.18.65` kernel with `cfi=kcfi oops=panic`; `124/124` TCP connections succeeded with `0` panics (while LKDTM positive control panicked as expected).

### 1.3 Dynamic `pc_guard.h` + ASan/UBSan Verification (`tests/test_pc_tirdad.c`)

`test_pc_tirdad.c` compiles and links unmodified pre-fix and patched `module/tirdad.c` under `-O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined` with `#include "../../common/pc_guard.h"`, poisoning IPv4/IPv6 4-tuple buffers with `&pc_canary_observer` and `PC_SENTINEL_ADDR_32`:

```text
[pc_guard_benign_calibration] exit=0 sig=0 pc=0x60aafd404150 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[pc_guard_positive_canary_calibration] exit=0 sig=0 pc=0x60aafd404150 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=1 PC_CONTROLLED=1
[tirdad_pre_v618_adversarial] exit=0 sig=0 pc=0x60aafd404150 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[tirdad_post_v618_adversarial] exit=0 sig=0 pc=0x60aafd404150 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
[tirdad_post_legacy_adversarial] exit=0 sig=0 pc=0x60aafd404150 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
TIRDAD_PC_PROOF_PASS: pre-fix & post-fix PC_CONTROLLED=0, klp_func targets in r-x .text, post-fix deterministic SYN-cookie ts_off + CSPRNG seq verified.
```

---

## 2. Static Python AST & Shell Boundary Proof (`py_ast_boundary_check.py`)

Running `py_ast_boundary_check.py --assert-clean` across all **21** upstream Python files (`onion-grater`, `onion-grater-merger`, `url_to_unixtime`, `sdwdate/*`, `sdwdate_gui/*`, `replace-ips`, `qubeswhonix`, `qubeskicksecure`) and **43** pre/post extracted files in `test_01_static_ast_yaml_safe_load_and_sclockadj_elf_cfg` proved:

- **`0` native memory FFI imports** (`ctypes`, `cffi`, `_ctypes`: `native_pc_safe=True` on 100% of files)
- **`0` dynamic code execution calls** (`eval`, `exec`, `compile`)
- **`0` unsafe deserializers** (`pickle`, `marshal`) and **`0` `yaml.load` / `yaml.unsafe_load` / `yaml.full_load` calls** (100% of YAML parsing in `onion-grater:822` and `onion-grater-merger:88` uses `yaml.safe_load`)
- **`0` shell command sinks** (`os.system`, `os.popen`, or `subprocess` with `shell=True`; `sdwdate/remote_times.py:32-41` explicitly splits argv via `shlex.split` with `shell=False`, and `replace-ips` uses fixed argv lists `["qubesdb-read", ...]` and `["systemctl", ...]`)
- **`str.format()` invariance in `onion-grater`:** `rewrite_line()` calls `r["replacement"].format(*match.groups(), **builtin_replacers)` where `r["replacement"]` is the trusted profile string; Python never re-parses `{0.__class__}` or format expressions inside substituted argument strings (verified empirically in `test_02`).

---

## 3. Executable Adversarial Verification Suite (`tests/test_pc_whonix_suite.py`)

`tests/run_test.py` runs `pytest -v -p no:cacheprovider tests/test_pc_whonix_suite.py` (`5/5 PASSED`, `0` unexpected command executions, `PC_CONTROLLED == 0` pre-fix & post-fix):

1. **`test_01_static_ast_yaml_safe_load_and_sclockadj_elf_cfg`**: `py_ast_boundary_check.py --assert-clean` across 43 pre/post Python files, `yaml.safe_load` AST verification, `sclockadj.o` `elf_cfg_check.py --assert-zero-indirect-calls`, and `bash -n` across 20 pre/post shell scripts.
2. **`test_02_onion_grater_adversarial_control_port_pre_and_post`**: Exercises unmodified pre-fix and post-fix `onion-grater` & `onion-grater-merger` over real UNIX socketpairs with adversarial workstation lines (`GETINFO $(touch ...;id)`, `ADD_ONION NEW:{0.__class__} ...`, `GETINFO\rversion`, `ADD_ONION ...\x00` on `40_wahay.yml`, non-ASCII `\xff\xfe`, `SETCONF DisableNetwork=1` on `40_bisq.yml`, cross-workstation `HS_DESC` on `40_bisq`/`40_cwtch`/`40_haveno`/`40_onionshare`, `|` alternation, multi-line `650-` fail-closed drop, `tor-browser-mode` multi-key `GETINFO circuit-status`, and `onion-grater-merger` `None` handling).
3. **`test_03_sdwdate_malicious_http_responses_pre_and_post`**: Exercises unmodified pre-fix and post-fix `url_to_unixtime` against a real local adversarial HTTP server serving `Date: $(touch ...;id)` headers/bodies (`0` command exec pre & post), an `8 MiB` streaming body (pre-fix reads `8,388,608` bytes; post-fix `stream=True` aborts immediately after headers), and a `302` clearnet redirect (`1 -> 0` redirect hits post-fix).
4. **`test_04_replace_ips_symlink_fifo_and_token_boundaries`**: Exercises unmodified pre-fix and post-fix `replace-ips` on `210.152.152.10` / `fd19:c33d:88bc::10a` / `$(touch ...)` lines, leaf & intermediate directory symlinks under `/home/user` (`O_DIRECTORY | O_NOFOLLOW`), and a real `os.mkfifo` named pipe (`O_NONBLOCK` + `S_ISREG` non-blocking rejection in `< 0.5s`).
5. **`test_05_addon_whonix_firewall_sdwdate_gui_and_key_perms`**: Exercises `qubes-core-admin-addon-whonix` (`QubesValueError` on clearnet NetVM, `@dispvm:@tag:anon-vm`), `whonix-firewall` (`meta l4proto != tcp`, `iifname eth0` scoping, `timesync-fail-closed` `oifname lo tcp dport 9108 skuid != 104 counter reject`), `sdwdate-gui.Connect` (`O_NOFOLLOW` socket verification & `QREXEC_REMOTE_DOMAIN` regex), `tor-ctrl-onion` (`0644 -> 0600` private key creation & `0777` dir rejection), `anon-verify` (`has.bsh`), and `anon-auth-autogen` (`hsname` traversal rejection).

---

## Reproducing Everything (Live-Lab & Standalone Clean-Clone Modes)

```bash
# 1. Full live-lab mode (extracts /srv/qubes-lab/repos/* + Kbuild + pc_guard + AST + pytest):
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-16-whonix-kicksecure/tests/run_test.py --require-lab

# 2. Standalone clean-clone mode (uses vendored C/Python/Bash extracts in tests/vendor_extracts/ with zero /srv/qubes-lab dependency):
PYTHONDONTWRITEBYTECODE=1 python3 -B tests/run_test.py
```

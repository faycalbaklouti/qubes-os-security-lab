# Lane 23 Multi-Step Userspace Info-Leak (ASLR Bypass) and Stage-2 Memory Corruption Chain Proof

Combining the QubesDB stack/padding leak (`#11322`) or upstream option/clipboard defects with userspace daemon memory bugs did not yield Program Counter (`PC` / `RIP`) control in any tested chain (`PC_CONTROLLED = 0`, `canary_hits = 0`, `pc_unknown = 0` across all 112 forked chain runs). With `qubes-db` `v4.3.4`, `qubes-gpg-split` `v2.0.88`, and the verified userspace patches applied (`-DFIX_APPLIED`), every Stage-1 leak and Stage-2 defect exits cleanly (`exit = 0`, `0/45` leaked bytes, `0` sanitizer errors).

- **Lane:** `lane-23-chain-qrexec-qubesdb-gui-userspace` (`lane-23`)
- **Traces Referenced:** `Trace 46` (`traces/46-pc-register-control-absence-and-boundary-proofs.txt`, baseline 31-lane single-defect and ABI suite) and `Trace 47` (multi-step cross-component chain verification suite)
- **Evidence Tier:** Standalone C multi-step chain models (`tests/test_chain_aslr_and_daemons.c`, `common/pc_guard.h`) plus static ELF and CFG disassembly (`common/elf_cfg_check.py`, `objdump -d`, `readelf`) on the verification build host. No new live Qubes OS VM test was executed for this lane.
- **Verdict:** `ZERO_OBSERVED_CROSS_BOUNDARY_PC_CONTROL_PRE_AND_POST_FIX` (`PC_CONTROLLED = 0`, `canary_hits = 0`, `pc_unknown = 0` across all 14 chain subtests under GCC and Clang native Fedora-hardened and ASan+UBSan builds)

---

## 1. Multi-Step Userspace Chains Evaluated

| Chain | Stage 1 -> Stage 2 Path | Pre-Fix Result (Tested Models & Binaries) | Post-Fix Result (`-DFIX_APPLIED`) |
|---|---|---|---|
| **Chain C5-A** (`dom0` userspace) | `#11322` QubesDB 26-29B stack/padding leak -> attempted ASLR-assisted `PC` hijack against `qubesdb-daemon`, `qrexec-daemon` (`#11331a`), `qubes-guid`, and `pacat-simple-vchan` (`#11330c`) | Broken by oracle-assisted Stage-2 daemon checks (`qubesd` normal writer uncaptured; one-shot `qubesdb-write` helper isolated by `execve`): (1) `execve()` per-process ASLR isolation + immediate one-shot client exit (`maps=ENOENT`); (2) even with an exact live `&pc_canary_observer` and `.got` oracle, all 8 Stage-2 subtests produce `canary_hits = 0, PC_CONTROLLED = 0`. | `0/45` leaked bytes (both `v4.3.4` client zero-init and `v4.3.4` daemon `verify_hdr` scrub of unpatched `4.3.3` clients); all Stage-2 handlers return `exit = 0, PC_CONTROLLED = 0`. |
| **Chain C5-B** (opt-in `sys-gui` -> AppVM `qubes-gui`) | `#11330b` Stage 1 `MSG_CLIPBOARD_DATA` `uint32_t` wrap + heap groom -> Stage 2 `handle_window_flags` `Atom new_state_list[12]` stack OOB -> two-frame saved-`RBP` pivot attempt | Stage 1 `len = 0xFFFFFFFF` faults at `+4 GiB` (`SIGSEGV`, `PC_CONTROLLED = 0`), glibc Safe-Linking aborts poisoned `tcache` chunks (`SIGABRT`), and Fedora `-fstack-protector-strong` traps Stage 2 in `__stack_chk_fail` before `leave`/`ret` (`SIGABRT`, `canary_hits = 0, PC_CONTROLLED = 0`). | Stage 1 rejects `len > MAX_CLIPBOARD_BUFFER_SIZE + 1` before `free`/`malloc`; Stage 2 enforces `XA_ATOM` format 32 and `new_state_list[67]` (`exit = 0, PC_CONTROLLED = 0`). |
| **Chain C5-C** (client qube -> Classic Split-GPG vault) | `07-LOW` Stage 1 `--trusted-key` / `--trust-model` `trustdb.gpg` option bypass -> Stage 2 `< 2.0.88` `process_in` 2-chunk (`1+7`) & 8-chunk (`1*7+50`) split 8-byte header stack OOB | Stage 1 permits `--trusted-key` / `--trust-model classic` into `process_in`, where `_FORTIFY_SOURCE=3` (`__read_chk`) and `-fstack-protector-strong` (`%fs:0x28`) abort with `SIGABRT` before `leave`/`ret` (`canary_hits = 0, PC_CONTROLLED = 0`). | `s6` rejects `--trusted-key` and unsafe `--trust-model` values before `process_in`; `v2.0.88` reassembles 2-chunk and 8-chunk split headers cleanly (`exit = 0, PC_CONTROLLED = 0`). |

---

## 2. Chain C5-A: Two Independent Barriers Breaking `dom0` Userspace Chaining

### 2.1 Scope Note on `qubesd` vs. One-Shot `qubesdb-write` (`fork() + execve()` Check)

> **Important writer scope note:** Live `#11322` traces (`Trace 15`, `Trace 26`) invoked the one-shot CLI helper `qubesdb-write`, whereas in normal `dom0` operation `qubesd` (a long-running `dom0` Python daemon calling `libqubesdb.so`) is the usual writer, and leaked `qubesd` stack addresses were not captured or tested. Consequently, `execve()` per-process ASLR separation below applies only to one-shot `qubesdb-write` CLI invocations (and separates `qubesd` from other `dom0` daemons), while **Barrier 2** (oracle-assisted Stage-2 daemon testing with exact target addresses supplied) carries the cross-boundary `PC_CONTROLLED = 0` conclusion.

### 2.1a One-Shot CLI Helper Check — `execve()` Per-Process ASLR Isolation and Ephemeral Client Exit

In `#11322`, residual stack and 3-byte alignment-padding bytes in the 72-byte `struct qdb_hdr` originate from a one-shot `qubesdb-write` helper process in `dom0` (or are scrubbed before replication by `qubesdb-daemon` in `v4.3.4`). Subtest `c5a_barrier1_execve_aslr_isolation` checks `/proc/sys/kernel/randomize_va_space == 2`, records the long-running daemon process addresses, and spawns two real `fork()` + `execve()` one-shot `qubesdb-write` helper children:

- Every `execve()` child receives distinct kernel-randomized PIE `.text`, `[stack]`, `[heap]` (`sbrk(0)`), and `libc.so.6` base addresses that differ both from the long-running `dom0` daemon and from subsequent `qubesdb-write` invocations.
- As soon as `waitpid()` reaps each one-shot `qubesdb-write` child, `/proc/<pid>/maps` vanishes (`ENOENT`).
- Pre-fix (`qubes-db 4.3.3` model): `43/45` to `44/45` surviving tail+padding bytes (for 20-byte path `"/live-audit/test-key"`, matching the 45-byte surviving window in live `Trace 26` and `Trace 44`) are non-zero. Post-fix (`v4.3.4` model, `-DFIX_APPLIED`): `0/45` non-zero tail+padding bytes survive, including when an unzeroed `4.3.3` client header passes through `v4.3.4` `verify_hdr()`.

### 2.2 Barrier 2 — Oracle-Assisted Stage-2 Daemon Tests (`&pc_canary_observer` and `.got` Given Free)

To test Stage 2 independently of Barrier 1, `capture_live_daemon_oracle()` hands every Stage-2 subtest the target daemon process's live `&pc_canary_observer` address, live PIE `.text` base, live stack frame pointer, and live `PT_GNU_RELRO` `.got` slot address:

1. **`qubesdb-daemon` (`Pass-2` + `s6`):**
   - Static CFG check on `live-11322/qdb-r43/daemon/qubesdb-daemon` (`114` functions, SHA-256 prefix `46b2bb702570ace2`): `0` dynamic indirect calls across all `qdb_hdr`, vchan, and local-socket command handlers. The binary's sole non-CRT indirect call is `qubesdb_fire_watches` calling `db->send_watch_notify`, which is initialized once at startup to `write_client_buffered` and is disjoint from `struct qdb_hdr`.
   - Exercising empty-path `CMD_RM` (`path[-1]`), `QDB_RESP_OK` smuggling a poisoned `CMD_WRITE` (`data_len = 80`), `CMD_WATCH` carrying poisoned data, OOM `qubesdb_write`, `s6` `buffer_append` `INT_MAX` overflow, `qubesdb-cmd -r -e` `argv` NUL mutation, and `libqubesdb` malformed wire headers (`0xfe` / `0xFFFFFFFF`) produces `canary_hits = 0, PC_CONTROLLED = 0` pre-fix and `exit = 0, PC_CONTROLLED = 0` post-fix.
2. **`qrexec-daemon` (`#11331a`):**
   - Static ELF/CFG check on `stage/dom0-bin/qrexec-daemon` (SHA-256 prefix `f3dc2e9c610c95d6`) and unstripped `qrexec-daemon.fc41`: `ET_DYN` (PIE) + Full RELRO (`BIND_NOW`) + NX (`GNU_STACK RW`) + **`0` dynamic indirect calls across all `4,919` instructions in `.text`**.
   - Filling all 256 `policy_pending` slots (40-byte struct containing `0` pointers) with `SIGKILL`ed policy children while poisoning adjacent `.bss` `clients[256]` with the oracle's `&pc_canary_observer` performs only a 1-byte read at `policy_pending[256]` (`canary_hits = 0, PC_CONTROLLED = 0` pre-fix; `g_policy_pending_max = -1`, `exit = 0` post-fix). Calling `handshake_and_go` with `cmd = NULL` faults deterministically on `NULL + 0x8` inside `.text` (`SIGSEGV`, `ind_br_fault = 0, PC_CONTROLLED = 0` pre-fix; `exit = 0` post-fix).
3. **`qubes-guid` (guest vchan handlers, local `-p` gate, and Full RELRO `.got`):**
   - Static check on `stage/dom0-bin/qubes-guid` (SHA-256 prefix `0ae1b501d6c572f5`), `qubes-guid.fc41`, and `gui-daemon/xside.c`: `0` dynamic indirect calls across `mkghandles`, `update_work_area`, `do_shm_update`, `handle_map`, and `moveresize_vm_window`; `8`-byte LP64 `shl $0x3,%rdi` cardinal allocation verified at `0xc48e..0xc4f2`; and `parse_cmdline_prop()` (`#11330a`) has a single startup call site (`xside.c:729`) on local `dom0` CLI `-p` arguments with zero dispatch path from `handle_message()` guest vchan packets.
   - Exercising oracle-poisoned `MSG_CLIPBOARD_DATA` (`QSB-127`), `MSG_SHMIMAGE` (`#11316` / `QSB-128`), forged vchan type `0x70`, and short `_NET_WORKAREA` (`P4-02`) yields `canary_hits = 0, PC_CONTROLLED = 0` pre-fix and `exit = 0, PC_CONTROLLED = 0` post-fix. Writing `&pc_canary_observer` to the live `PT_GNU_RELRO` `.got` slot faults immediately on the store instruction (`SIGSEGV`, `SEGV_ACCERR`, `pc_in_rx_text = 1, ind_br_fault = 0, PC_CONTROLLED = 0`).
4. **`pacat-simple-vchan` (`#11330c`):**
   - Static check on `stage/dom0-bin/pacat-simple-vchan` (SHA-256 prefix `0c348a37af13b392`) and `pacat-simple-vchan.fc41`: `GNU_RELRO` + NX + CET (`IBT, SHSTK`) + `test %rdi,%rdi` NULL `play_stream` guard at `0x4035e4`, and `0` dynamic indirect calls in `vchan_rec_callback`, `process_playback_data`, and `send_rec_data` (`vchan_play_callback`'s single indirect call at `0x403eac` is `u->mainloop_api->io_free` on PulseAudio's startup vtable).
   - Oracle-poisoned 8,192-byte playback bursts clamp to the 2,048-byte PCM ring buffer (`0` OOB writes), while pre-fix `QUBES_PA_SINK_CORK_CMD` with `play_stream == NULL` and reconnect double `io_free()` abort cleanly (`SIGABRT`, `canary_hits = 0, PC_CONTROLLED = 0` pre-fix -> `exit = 0, PC_CONTROLLED = 0` post-fix).

---

## 3. Chains C5-B and C5-C: Sequential Heap/Option + Stack Two-Frame Pivot Proofs

### 3.1 Epilogue Machine-Code Invariant (`objdump -d -w`)

In both GCC and Clang (`-O2 -fstack-protector-strong -fno-omit-frame-pointer -D_FORTIFY_SOURCE=3 -fcf-protection=full`), `objdump -d -w` confirms that the `%fs:0x28` stack-canary comparison and `jne __stack_chk_fail` branch execute at lower instruction addresses than `leave` / `pop %rbp` and `ret`:

| Compiler | Target Function | `jne __stack_chk_fail` | `leave` / `pop %rbp` | `ret` | Verified Order |
|---|---|---|---|---|---|
| `gcc` `-O2` | `c5b_handle_window_flags_inner` | `0x5eab` | `0x5eba` | `0x5ebb` | `0x5eab < 0x5eba < 0x5ebb` |
| `gcc` `-O2` | `c5c_splitgpg_read_hdr_inner` | `0x635d` | `0x636c` | `0x636d` | `0x635d < 0x636c < 0x636d` |
| `clang` `-O2` | `c5b_handle_window_flags_inner` | `0x3928` | `0x3939` | `0x393a` | `0x3928 < 0x3939 < 0x393a` |
| `clang` `-O2` | `c5c_splitgpg_read_hdr_inner` | `0x3ee0` | `0x3eeb` | `0x3eec` | `0x3ee0 < 0x3eeb < 0x3eec` |

### 3.2 Chain C5-B (`opt-in sys-gui -> AppVM qubes-gui-agent-linux` `#11330b`)

- **Positive Two-Frame Pivot Calibration (`-fno-stack-protector -fno-omit-frame-pointer`):** When stack protection is disabled, Stage 1 grooms the clipboard/Xlib heap with `[chosen_fake_rbp, &pc_canary_observer]` words and Stage 2 overwrites `c5b_handle_window_flags_inner`'s saved `RBP` (`0x0(%rbp)`) without touching saved `RIP` (`+0x8(%rbp)`). On return to `c5b_vchan_outer_caller`, the outer `leave; ret` pivots `%rsp` into the forged frame and executes `pc_canary_observer` (`canary_hits = 1, PC_CONTROLLED = 1`), while post-fix `-DFIX_APPLIED` still exits `0` (`canary_hits = 0, PC_CONTROLLED = 0`).
- **Fedora-Hardened Pre-Fix & Post-Fix:** Under `-fstack-protector-strong -fno-omit-frame-pointer -D_FORTIFY_SOURCE=3` and glibc `>= 2.34` Safe-Linking, Stage 1 `len = 0xFFFFFFFF` faults on the `+4 GiB` NUL store (`SIGSEGV`, `PC_CONTROLLED = 0`), poisoned `tcache` chunks abort in `malloc_printerr` (`SIGABRT`, `PC_CONTROLLED = 0`), and Stage 2 aborts in `__stack_chk_fail` (`SIGABRT`, `canary_hits = 0, PC_CONTROLLED = 0`) before `leave` or `ret` runs. Post-fix `#11330b` passes all steps with `exit = 0, PC_CONTROLLED = 0`.

### 3.3 Chain C5-C (`Client Qube -> Classic Split-GPG Vault` `07-LOW`)

- **Pre-Fix (`< 2.0.88` + pre-`s6`):** Stage 1 `parse_options` accepts `--trusted-key 8AEF7ECECB6ED2FA` and `--trust-model classic`, entering Stage 2 `process_in` over a real synchronized `pipe()` (`ioctl(FIONREAD)`). Both the 2-chunk (`1 + 56` bytes) and 8-chunk (`1*7 + 50` bytes, `+49` bytes OOB) split header streams abort with `SIGABRT` (`__read_chk` under `-D_FORTIFY_SOURCE=3`, `__stack_chk_fail` under unfortified `-D_FORTIFY_SOURCE=0 -fstack-protector-strong`, and `stack-buffer-overflow` under ASan) before `leave` or `ret` executes (`canary_hits = 0, PC_CONTROLLED = 0`).
- **Post-Fix (`v2.0.88` + `s6`, `-DFIX_APPLIED`):** Stage 1 refuses `--trusted-key` (separate and `=` forms) and `--trust-model` `{classic, CLASSIC, pgp, tofu, tofu+pgp}` (`-EPERM`) before `process_in` runs, while allowing `{always, ALWAYS, direct, auto}` and `--always-trust`. On allowed invocations, Stage 2 reassembles 2-chunk (`1 + 7`) and 8-chunk (`1 x 8`) 8-byte headers cleanly and rejects server-side negative `hdr.fd_num` frames (`-EPROTO`, `exit = 0, PC_CONTROLLED = 0`).

---

## 4. Verification Matrix Summary & Key Verbatim Telemetry

All 8 primary build configurations (`gcc` and `clang` across Native Fedora-Hardened and `-fsanitize=address,undefined`, with `-fno-sanitize=function` on Clang) plus 6 calibration/unfortified probes passed on the verification host:

| Configuration | Exit Status | Non-Zero Subtests | `canary_hits` | Observed `PC_CONTROLLED=0` | `pc_unknown` | `PC_CONTROLLED=1` |
|---|---|---:|---:|---:|---:|---:|
| `gcc` Native Hardened `PRE_FIX` | `0` (14 pre-fix defects reproduced) | `14 / 14` | `0` | `14 / 14` | `0` | `0` |
| `gcc` Native Hardened `POST_FIX` | `0` | `0 / 14` | `0` | `14 / 14` | `0` | `0` |
| `clang` Native Hardened `PRE_FIX` | `0` (14 pre-fix defects reproduced) | `14 / 14` | `0` | `14 / 14` | `0` | `0` |
| `clang` Native Hardened `POST_FIX` | `0` | `0 / 14` | `0` | `14 / 14` | `0` | `0` |
| `gcc` ASan+UBSan `PRE_FIX` | `0` (14 pre-fix defects caught) | `14 / 14` | `0` | `14 / 14` | `0` | `0` |
| `gcc` ASan+UBSan+LSan `POST_FIX` | `0` | `0 / 14` | `0` | `14 / 14` | `0` | `0` |
| `clang` ASan+UBSan `PRE_FIX` | `0` (14 pre-fix defects caught) | `14 / 14` | `0` | `14 / 14` | `0` | `0` |
| `clang` ASan+UBSan+LSan `POST_FIX` | `0` | `0 / 14` | `0` | `14 / 14` | `0` | `0` |

### Verbatim Console Excerpt (`run_test.py --require-lab`)

```text
[PASS CFG .o] chain_lane23_gcc_pre.o: matched 27/25 chain functions, dynamic_indirect_calls=0
[PASS LAB ELF] qrexec-daemon (sha256=f3dc2e9c610c95d6...): PIE + Full RELRO + NX, .text insns=4919, dynamic_indirect_calls=0
[PASS LAB ELF] qubes-guid (sha256=0ae1b501d6c572f5...): PIE + GNU_RELRO + NX + LP64 shl $0x3,%rdi verified
[PASS LAB SRC] qubes-gui-daemon xside.c: parse_cmdline_prop (#11330a) is absent from handle_message() guest vchan dispatcher (local CLI -p only)
[PASS LAB ELF] pacat-simple-vchan (sha256=0c348a37af13b392...): GNU_RELRO + NX + CET (IBT, SHSTK) + NULL play_stream guard at 0x4035e4 verified
[PASS LAB CFG] qubesdb-daemon (sha256=46b2bb702570ace2...): functions=114, qdb_hdr/vchan handlers dynamic_indirect_calls=0 (sole non-CRT site: {'_init': 1, 'qubesdb_fire_watches': 1})
[PASS ASM SSP] gcc PRE <c5b_handle_window_flags_inner>: %fs:0x28 jne __stack_chk_fail @ 0x5eab executes before leave/pop %rbp @ 0x5eba and ret @ 0x5ebb
[PASS ASM SSP] clang PRE <c5b_handle_window_flags_inner>: %fs:0x28 jne __stack_chk_fail @ 0x3928 executes before leave/pop %rbp @ 0x3939 and ret @ 0x393a
  [ASLR-BARRIER1] daemon(pie=0x5b9cc6047450 stack=0x7ffefe5745a0 brk=0x5b9cff992000 libc=0x72b32211b960) != oneshot1(pid=1319482 pie=0x62e305588450 stack=0x7ffe104cff10 brk=0x62e341b25000 libc=0x70f7d211b960 maps=ENOENT) != oneshot2(pid=1319483 pie=0x5a833af4d450 stack=0x7fffe507c250 maps=ENOENT) stage1_11322_leaked=43/45 daemon_scrub_leaked=45/45
SUMMARY (PRE_FIX): subtests=14 non_zero_exits=14 canary_hits_total=0 observed_pc_controlled_0=14 pc_unknown_total=0 pc_controlled_1_total=0
  [ASLR-BARRIER1] daemon(pie=0x569685f245c0 stack=0x7ffe1a93ae40 brk=0x5696a8441000 libc=0x769602d1b960) != oneshot1(pid=1319503 pie=0x5a9d65e885c0 stack=0x7ffda2566a90 brk=0x5a9d94fdb000 libc=0x7a964c91b960 maps=ENOENT) != oneshot2(pid=1319505 pie=0x5a98a20d35c0 stack=0x7ffe871c4860 maps=ENOENT) stage1_11322_leaked=0/45 daemon_scrub_leaked=0/45
SUMMARY (POST_FIX): subtests=14 non_zero_exits=0 canary_hits_total=0 observed_pc_controlled_0=14 pc_unknown_total=0 pc_controlled_1_total=0
[CALIBRATION C5-B PRE -fno-stack-protector]  [c5b_full_2step_clipboard_to_window_flags_rbp_pivot] exit=139 sig=11 pc=0x7fffd0035b00 addr=0x7fffd0035b00 pc_in_rx_text=0 ind_br_fault=0 canary_hits=1 msg_valid=1 pc_unknown=0 PC_CONTROLLED=1
[CALIBRATION C5-B POST -fno-stack-protector] [c5b_full_2step_clipboard_to_window_flags_rbp_pivot] exit=0 sig=0 pc=0x57a921478010 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
```

---

## 5. Scope Limits & Reproduction Commands

- **Scope limits:** These checks model the extracted C control/data paths and inspect compiled `dom0` daemon ELF binaries on the build host (as in `Trace 46` and `Trace 47`), rather than driving a live multi-qube GUI/audio/Split-GPG VM session. Unmodeled third-order allocator interactions outside the tested paths are not claimed absent beyond what the tested configurations demonstrate; applying the verified patches removes the underlying memory and option defects directly.

```bash
# 1. Full AWS Lab Cross-Check Mode (rc=0):
PYTHONDONTWRITEBYTECODE=1 python3 -B \
  reproducers/pc-control-proofs/lane-23-chain-qrexec-qubesdb-gui-userspace/tests/run_test.py \
  --require-lab

# 2. Mount-Isolated Clean-Clone Mode (/srv/qubes-lab masked by empty tmpfs, rc=0):
CLONE_DIR=$(mktemp -d /tmp/pc_lane23_clone.XXXXXX)
cp -a reproducers/pc-control-proofs/common "$CLONE_DIR/common"
cp -a reproducers/pc-control-proofs/lane-23-chain-qrexec-qubesdb-gui-userspace "$CLONE_DIR/lane-23-chain-qrexec-qubesdb-gui-userspace"
sudo -n unshare -m bash -c \
  "mount -t tmpfs -o size=4M tmpfs /srv/qubes-lab && runuser -u ubuntu -- env PYTHONDONTWRITEBYTECODE=1 python3 -B $CLONE_DIR/lane-23-chain-qrexec-qubesdb-gui-userspace/tests/run_test.py"
rm -rf "$CLONE_DIR"
```

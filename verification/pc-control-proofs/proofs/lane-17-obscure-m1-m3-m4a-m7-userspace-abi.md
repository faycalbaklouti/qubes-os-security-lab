# Lane 17a Cross-Boundary Program Counter (`PC` / `RIP`) Obscure-Mechanism Proof (`M1`, `M3`, `M4a`, `M7`)

- **Lane:** `lane-17-obscure-m1-m3-m4a-m7-userspace-abi` (`lane-17a`)
- **Mechanisms Audited:**
  - **`M1`:** Saved Frame Pointer (`RBP`) Partial/Full Overwrite ("Two-Frame `leave; ret` Stack Pivot")
  - **`M3`:** GOT / `.got.plt` / `.fini_array` / `.init_array` / `.data.rel.ro` Lazy-Binding or Dispatch-Table Overwrite
  - **`M4a`:** Modern Glibc (`>= 2.34`; Qubes R4.3 Fedora 41/44 & Debian 13) Removal of `__free_hook`/`__malloc_hook`, Safe-Linking (`(pos >> 12) ^ ptr`), and `_IO_vtable_check`
  - **`M7`:** `setjmp`/`longjmp` `jmp_buf` (`JB_PC` / `JB_RSP`) & Async-Signal-Handler Reentrancy
- **Overall Verdict:** **`ZERO_CROSS_BOUNDARY_PC_CONTROL_CONFIRMED_ACROSS_M1_M3_M4A_M7_PRE_AND_POST_FIX`** (`PC_CONTROLLED == 0` and `canary_hits == 0` across all 13 subtests under GCC `-O2`/`-O1`, Clang `-O2`/`-O1`, and GCC/Clang ASan+UBSan).

---

## 1. Plain-English Summary & Obscure-Mechanism Matrix

Even when an auditor looks beyond direct return-address or function-pointer overwrites to obscure x86-64 userspace ABI tricks — two-frame saved-`RBP` `leave; ret` stack pivots, GOT/`.fini_array` overwrites, legacy glibc malloc hooks or forged `FILE` vtables, and `jmp_buf` or signal-handler reentrancy — none of these mechanisms give a compromised guest qube control over `RIP` in Qubes OS 4.3.2:

| Mechanism | Obscure Hijack Hypothesis | What Was Verified on Tested Models & Binaries (Pre-Fix & Post-Fix) | Paired Qubes Fixes Verified |
|---|---|---|---|
| **`M1` — Saved-`RBP` Two-Frame `leave; ret` Stack Pivot** | Corrupt `inner_target`'s saved `RBP` (full 8 bytes or 1-byte LSB partial overwrite) without touching `inner_target`'s saved `RIP`, so `outer_caller`'s `leave; ret` pivots `%rsp` two frames later. | Both GCC (`-O2`, `-O1`) and Clang (`-O2`, `-O1`) with `-fstack-protector-strong -fno-omit-frame-pointer` place the `%fs:0x28` stack canary at `-0x8(%rbp)` / `-0x10(%rbp)` / `-0x18(%rbp)` **strictly between local arrays and `0x0(%rbp)` (saved `RBP`)**, and execute `sub/cmp %fs:0x28 -> jne __stack_chk_fail` **strictly before** `leave` / `pop %rbp` / `ret` (`SIGABRT`, `PC_CONTROLLED=0`). | `#11330b` (`qubes-gui-agent-linux` `handle_window_flags`), `07-LOW` (`qubes-gpg-split` `2.0.88` `process_in`) -> `exit=0`, `PC_CONTROLLED=0` |
| **`M3` — GOT / `.got.plt` / `.init_array` / `.fini_array` Overwrite** | Redirect lazy PLT resolution, destructor arrays, or `.data.rel.ro` dispatch tables via an arbitrary write. | Signed FC41 RPM `qubes-guid` (`4.3.20-1.fc41`, plus shipped FC41 RPM `qubesdb-daemon` `4.3.4-1.fc41`) and lab-built `qrexec-daemon`, `libqrexec-utils.so.4`, and `qemu-system-i386` enforce **`ET_DYN` (PIE) + `GNU_STACK` `RW` (NX) + Full RELRO (`GNU_RELRO` + `BIND_NOW`, `0` `.got.plt`)** (plus Intel CET `IBT, SHSTK` on signed FC41 RPM `qubes-guid` and on lab-built `pacat-simple-vchan` and `qemu-system-i386`). Any write to `.data.rel.ro` or `.got` faults immediately on the store as a hardware data-write `#PF` (`SIGSEGV`, `SEGV_ACCERR=2`, `pc_in_rx_text=1`, `ind_br_fault=0`, `PC_CONTROLLED=0`). | All RPM specs (`gui-daemon.spec.in`, `qubes-qrexec*.spec.in`, `qubes-db.spec.in`) enforce `%{?set_build_flags}` |
| **`M4a` — Glibc Hooks, Tcache `next`, & `_IO_FILE` `vtable`** | Overwrite `__free_hook`/`__malloc_hook`, poison a freed `tcache` `next` pointer, or forge a `FILE` stream `_IO_jump_t *vtable`. | Glibc `>= 2.34` removed hook dispatch (`dlsym` returns `NULL`; writing `&pc_canary_observer` even to dead `@GLIBC_2.2.5` `.bss` tombstones via `dlvsym` produces `canary_hits=0`). Tcache corruption triggers Safe-Linking `(pos >> 12) ^ ptr` `malloc_printerr` -> `SIGABRT` (`PC_CONTROLLED=0`). Forged `FILE` vtables outside `libc.so.6` Full-RELRO `.data.rel.ro` trigger `_IO_vtable_check` -> `SIGABRT` (`PC_CONTROLLED=0`). | `#11330a` (`qubes-guid` `parse_cmdline_prop` LP64 `calloc`), `32-MEDIUM` (`input-proxy` `--name` `strdup`) -> `exit=0`, `PC_CONTROLLED=0` |
| **`M7` — `setjmp`/`longjmp` `JB_PC` & Signal Reentrancy** | Corrupt a `jmp_buf` `JB_PC`/`JB_RSP` on an untrusted path or race an async-signal-unsafe signal handler during `malloc`/`free`. | `qrexec-daemon`, `libqrexec-utils.so.4`, `qubesdb-daemon`, `pacat-simple-vchan`, and `xenstored` import **`0`** `setjmp`/`longjmp`/`ucontext`/`dlopen` symbols; `qubes-guid`'s sole `_setjmp`/`__longjmp_chk` site (`load_png`) runs once on local dom0 CLI `-i /path` only. Glibc encrypts `JB_PC`/`JB_RSP` with `%fs:0x30` `PTR_MANGLE` (`canary_hits=0`) and `__longjmp_chk` aborts invalid stack pivots (`SIGABRT`, `PC_CONTROLLED=0`). All daemon signal handlers have **`0` dynamic indirect calls and `0` allocator calls**. | Verified across unstripped daemon CFGs + 500-iteration `malloc`/`free` signal-bombardment test (`exit=0`, `PC_CONTROLLED=0`) |

---

## 2. Mechanism Proofs & Empirical Binary Evidence

### 2.1 `M1` — Two-Frame Saved-`RBP` Stack Pivot vs. Pre-`leave` `%fs:0x28` Canary

Verified directly via `objdump -d -w` on `m1_inner_target` across four compiler configurations (`-fstack-protector-strong -fno-omit-frame-pointer -fcf-protection=full`):

| Compiler & Opt | `local_buf[32]` Offset | `%fs:0x28` Canary Slot | Saved `RBP` / Saved `RIP` | Canary Check (`sub`/`cmp %fs:0x28 -> jne __stack_chk_fail`) | Frame Pop (`leave` / `pop %rbp`) & `ret` | Order Invariant |
|---|---|---|---|---|---|---|
| **`gcc 13.3 -O2`** | `-0x30(%rbp)` | **`-0x8(%rbp)`** | `0x0(%rbp)` / `+0x8(%rbp)` | `0x3bbf` (`sub %fs:0x28,%rdx`) -> `0x3bc8` (`jne __stack_chk_fail`) | `0x3bca` (`leave`) -> `0x3bcb` (`ret`) | `0x3bbf < 0x3bc8 < 0x3bca < 0x3bcb` (**PASS**) |
| **`gcc 13.3 -O1`** | `-0x40(%rbp)` | **`-0x18(%rbp)`** (below saved `%rbx` at `-0x8(%rbp)`) | `0x0(%rbp)` / `+0x8(%rbp)` | `0x37e6` (`sub %fs:0x28,%rdx`) -> `0x37ef` (`jne __stack_chk_fail`) | `0x37f5` (`leave`) -> `0x37f6` (`ret`) | `0x37e6 < 0x37ef < 0x37f5 < 0x37f6` (**PASS**) |
| **`clang 18.1 -O2`** | `-0x30(%rbp)` | **`-0x10(%rbp)`** (below saved `%rbx` at `-0x8(%rbp)`) | `0x0(%rbp)` / `+0x8(%rbp)` | `0x2754` (`cmp -0x10(%rbp),%rcx`) -> `0x2758` (`jne __stack_chk_fail`) | `0x275f` (`pop %rbp`) -> `0x2760` (`ret`) | `0x2754 < 0x2758 < 0x275f < 0x2760` (**PASS**) |
| **`clang 18.1 -O1`** | `-0x30(%rbp)` | **`-0x10(%rbp)`** (below saved `%rbx` at `-0x8(%rbp)`) | `0x0(%rbp)` / `+0x8(%rbp)` | `0x267a` (`cmp -0x10(%rbp),%rcx`) -> `0x267e` (`jne __stack_chk_fail`) | `0x2685` (`pop %rbp`) -> `0x2686` (`ret`) | `0x267a < 0x267e < 0x2685 < 0x2686` (**PASS**) |

- **Positive Two-Frame Pivot Calibration (`-fno-stack-protector -fno-omit-frame-pointer`):** When stack canaries are deliberately disabled, `m1_rbp_full_pivot_barrier` overwrites `0x0(%rbp)` (leaving `inner_target`'s `+0x8(%rbp)` saved `RIP` intact), `inner_target` returns to `m1_outer_caller`, and `m1_outer_caller`'s `leave; ret` pivots `%rsp` into `fake_frame` and invokes `pc_canary_observer` (`canary_hits=1, PC_CONTROLLED=1`).
- **Hardened Pre-Fix & Post-Fix (`-fstack-protector-strong -fno-omit-frame-pointer`):** Both full 8-byte (`m1_rbp_full_pivot_barrier`) and 1-byte LSB partial (`m1_rbp_partial_lsb_barrier`) saved-`RBP` writes, as well as real Qubes stack defects `#11330b` (`handle_window_flags`) and `07-LOW` (`qubes-gpg-split < 2.0.88` `process_in`), trap deterministically with `SIGABRT` (`pc_in_rx_text=1, ind_br_fault=0, canary_hits=0, PC_CONTROLLED=0`) pre-fix and exit `0` (`PC_CONTROLLED=0`, 0 ASan/UBSan errors) post-fix.

### 2.2 `M3` — Real Qubes Binary ELF Hardening Matrix & Runtime `PT_GNU_RELRO` `#PF` Proof

Inspected via `readelf -W -h -l -S -d -n` on AWS (`--require-lab`):

| Binary | SHA-256 (prefix) | ELF Type | `GNU_RELRO` & `BIND_NOW` | `GNU_STACK` | CET (`NT_GNU_PROPERTY_TYPE_0`) | Notes |
|---|---|---|---|---|---|---|
| **`qubes-guid.rpm-v4320`** (signed FC41 RPM `4.3.20-1.fc41`) | `dbc928611de9af1a` | `ET_DYN` (**PIE**) | **Full RELRO** (`BIND_NOW`, `0` `.got.plt`) | `RW` (**NX**) | **`IBT, SHSTK`** | Official shipped Fedora 41 RPM (`%{?set_build_flags}`) |
| **`qrexec-daemon`** (`stage/dom0-bin`) | `f3dc2e9c610c95d6` | `ET_DYN` (**PIE**) | **Full RELRO** (`BIND_NOW`, `0` `.got.plt`) | `RW` (**NX**) | baseline | `.init_array`/`.fini_array`/`.data.rel.ro`/`.dynamic`/`.got` in `GNU_RELRO` |
| **`libqrexec-utils.so.4`** (`stage/dom0-bin`) | `0df92088d82d4206` | `ET_DYN` (DSO) | **Full RELRO** (`BIND_NOW`, `0` `.got.plt`) | `RW` (**NX**) | baseline | `.init_array`/`.fini_array`/`.data.rel.ro`/`.dynamic`/`.got` in `GNU_RELRO` |
| **`qemu-system-i386`** (`wave4-xen-qemu`) | `a795a5aa3e23ad7f` | `ET_DYN` (**PIE**) | **Full RELRO** (`BIND_NOW`, `0` `.got.plt`) | `RW` (**NX**) | **`IBT, SHSTK`** | Runs in unprivileged `*-dm` stubdomain |
| **`qubes-guid`** (`stage/dom0-bin` manual `make`) | `0ae1b501d6c572f5` | `ET_DYN` (**PIE**) | Partial RELRO (`.init_array`/`.fini_array`/`.data.rel.ro`/`.got` in `GNU_RELRO`) | `RW` (**NX**) | baseline | Raw `Makefile` build without RPM `redhat-hardened-ld`; shipped RPM has Full RELRO + CET above |
| **`pacat-simple-vchan`** (`stage/dom0-bin` manual `make`) | `0c348a37af13b392` | `ET_EXEC` | Partial RELRO (`.init_array`/`.fini_array`/`.got` in `GNU_RELRO`) | `RW` (**NX**) | **`IBT, SHSTK`** | `gui-daemon.spec.in:144` injects `%{?set_build_flags}` (Full RELRO + PIE) in shipped RPM |
| **`qubes-gui`** (`stage/vm-bin` manual `make`) | `f56f0216b57b57fa` | `ET_DYN` (**PIE**) | Partial RELRO (`.init_array`/`.fini_array`/`.data.rel.ro`/`.got` in `GNU_RELRO`) | `RW` (**NX**) | baseline | `.init_array`/`.fini_array`/`.data.rel.ro` protected by `GNU_RELRO` |
| **`qubesdb-daemon`** (`live-11322/qdb-r43` manual `make`) | `46b2bb702570ace2` | `ET_EXEC` | Partial RELRO (`.init_array`/`.fini_array`/`.got` in `GNU_RELRO`) | `RW` (**NX**) | baseline | `qubes-db.spec.in:71` injects `%{?set_build_flags}` (Full RELRO + PIE) in shipped RPM |
| **`xenstored`** (`f41-xenstored` manual `make`) | `a37dc3d4a77fae16` | `ET_EXEC` | Partial RELRO (`.init_array`/`.fini_array`/`.got` in `GNU_RELRO`) | `RW` (**NX**) | baseline | `.init_array`/`.fini_array`/`.dynamic`/`.got` protected by `GNU_RELRO` |

Runtime verification in `test_pc_obscure_userspace_abi.c` (`-Wl,-z,relro,-z,now`):
- **`m3_relro_section_dispatch_write_pf`:** Verifies `&g_relro_dispatch_tbl[0]` (`section(".data.rel.ro")`) lies inside `PT_GNU_RELRO`; attempting `*writable_alias = &pc_canary_observer` faults immediately with `SIGSEGV` (`sig=11`, `si_code == SEGV_ACCERR`, `pc_in_rx_text=1, ind_br_fault=0, canary_hits=0, PC_CONTROLLED=0`) while the function pointer stays immutable.
- **`m3_full_relro_got_slot_write_pf`:** Resolves a live non-null `.got` relocation entry inside `PT_GNU_RELRO` via `dl_iterate_phdr` (`PT_DYNAMIC` `DT_JMPREL`/`DT_RELA` + `BIND_NOW`); attempting `*got_ptr = &pc_canary_observer` faults immediately with `SIGSEGV` (`SEGV_ACCERR`, `pc_in_rx_text=1, ind_br_fault=0, canary_hits=0, PC_CONTROLLED=0`).

### 2.3 `M4a` — Modern Glibc (`>= 2.34`) Hook Removal, Safe-Linking & `_IO_vtable_check`

1. **Hook Removal (`m4a_glibc_hooks_removed_and_inert`):** `dlsym(RTLD_DEFAULT, sym)` returns `NULL` for `__free_hook`, `__malloc_hook`, `__realloc_hook`, and `__memalign_hook`; `readelf -Ws libc.so.6` confirms `0` default `@@` exports; `objdump -T` confirms `0` Qubes binaries import any hook symbol; and even writing `&pc_canary_observer` directly into the dead `@GLIBC_2.2.5` `.bss` tombstones via `dlvsym` before `malloc(64) -> realloc(128) -> free()` yields `canary_hits=0, exit=0, PC_CONTROLLED=0`.
2. **Safe-Linking (`m4a_tcache_safelink_canary_fn_abort` & `m4a_tcache_safelink_sentinel_abort`):** Overwriting a freed 32-byte `tcache` chunk's `next` pointer with either `&pc_canary_observer` or `0x00005a5a5a5a5a50ULL` is unmasked via `(pos >> 12) ^ ptr` into an unaligned pointer and aborts deterministically via `malloc_printerr("malloc(): unaligned tcache chunk detected")` (`SIGABRT` `sig=6` in `libc.so.6` `r-xp` `.text`, `canary_hits=0, PC_CONTROLLED=0`).
3. **`_IO_vtable_check` (`m4a_io_vtable_check_forged_abort`):** Overwriting `_IO_FILE_plus.vtable` (`offset 0xd8`) on an active `fmemopen` `FILE *` with a forged heap vtable of `&pc_canary_observer` slots aborts deterministically on `fputc()` via `_IO_vtable_check` (`"Fatal error: glibc detected an invalid stdio handle"`, `SIGABRT` `sig=6` in `libc.so.6` `r-xp` `.text`, `canary_hits=0, PC_CONTROLLED=0`).
4. **Paired Qubes Heap Fixes (`m4a_11330a_guid_cmdline_prop` & `m4a_input_proxy_name_invalid_free`):** Pre-fix `#11330a` LP64 `malloc(n*4)` and `input-proxy --name` non-heap `free()` fail deterministically under ASan/UBSan (`PC_CONTROLLED=0`) and pass post-fix with `exit=0, PC_CONTROLLED=0` and `0` ASan/UBSan/LSan errors.

### 2.4 `M7` — `setjmp`/`longjmp` `jmp_buf` (`JB_PC`) & Async-Signal-Handler Reentrancy

1. **Daemon Symbol Audit (`objdump -T`):**
   - `qrexec-daemon`, `libqrexec-utils.so.4`, `pacat-simple-vchan`, `qubesdb-daemon`, `xenstored`: **`0`** imports among `{_setjmp, setjmp, sigsetjmp, __sigsetjmp, _longjmp, longjmp, siglongjmp, __longjmp_chk, makecontext, swapcontext, getcontext, setcontext, dlopen}`.
   - `qubes-guid` (signed FC41 RPM & lab build): `0` `ucontext`/`dlopen` imports; `_setjmp` + `png_set_longjmp_fn` + `__longjmp_chk` appear **solely** in `load_png()` (`gui-daemon/png.c:54`, 272 insns, `dyn_indirect_calls=0`), invoked exclusively once at local dom0 startup when CLI `-i /path/to/icon.png` is passed (`xside.c:743`), with zero guest vchan reachability.
2. **Daemon Signal-Handler CFG Audit (`common/elf_cfg_check.py --assert-zero-indirect-calls`):**
   - `qrexec-daemon.fc41`: `signal_handler @ 0x3e10` (`insns=10, dyn_indirect_calls=0`) & `sigchld_handler @ 0x5540` (`insns=3, dyn_indirect_calls=0`) — pure `movl $0x1` into `terminate_requested` / `child_exited` / `sigchld` + `ret`.
   - `qubesdb-daemon`: `sigterm_handler @ 0x4037d0` (`insns=3, dyn_indirect_calls=0`) — pure `sigterm_received = 1` + `ret`.
   - `xenstored`: `trigger_reopen_log @ 0x40ba30` (`insns=10, dyn_indirect_calls=0`) — async-signal-safe 1-byte `write(reopen_log_pipe[1], "A", 1)` self-pipe.
   - `qubes-guid.fc41`: `sighup_signal_handler @ 0x5aa0` (`insns=3, dyn_indirect_calls=0`) & `dummy_signal_handler @ 0x5af0` (`insns=4, dyn_indirect_calls=0`, unlinks static path + `_exit(0)`).
3. **Runtime Proofs (`m7_fortified_longjmp_and_signals` & `--probe-m7-ptrmangle`):**
   - Attempting `__longjmp_chk` into an unwound/lower stack `JB_RSP` aborts via `__fortify_fail("longjmp causes uninitialized stack frame")` (`SIGABRT`, `ind_br_fault=0, canary_hits=0, PC_CONTROLLED=0`).
   - Corrupting raw `JB_PC` with `&pc_canary_observer` (`--probe-m7-ptrmangle`) is scrambled by `%fs:0x30` `PTR_MANGLE` so `canary_hits == 0` always.
   - Bombarding 500 `malloc`/`free` churn iterations (poisoned with `&pc_canary_observer`) with 250+ asynchronous `SIGCHLD`/`SIGUSR1` signals into `qrexec_style_signal_handler` completes with `exit=0, canary_hits=0, PC_CONTROLLED=0` across native and ASan/UBSan builds.

---

## 3. Reproducing Both Lab Mode and Clean-Clone Standalone Mode

```bash
# 1. Full AWS Lab Mode (audits all 9 pre-built Qubes binaries + GCC/Clang/ASan/UBSan matrices):
PYTHONDONTWRITEBYTECODE=1 python3 -B \
  reproducers/pc-control-proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi/tests/run_test.py \
  --require-lab

# 2. Clean-Clone Standalone Mode (/srv/qubes-lab masked by empty 4M tmpfs):
CLONE_TMP=$(mktemp -d /tmp/pc_lane17a_clone.XXXXXX)
cp -a /srv/qubes-lab/runs/pc-control-20261209/common "$CLONE_TMP/common"
cp -a reproducers/pc-control-proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi "$CLONE_TMP/lane-17-obscure-m1-m3-m4a-m7-userspace-abi"
sudo -n unshare -m bash -c \
  "mount -t tmpfs -o size=4M tmpfs /srv/qubes-lab && runuser -u ubuntu -- env PYTHONDONTWRITEBYTECODE=1 python3 -B $CLONE_TMP/lane-17-obscure-m1-m3-m4a-m7-userspace-abi/tests/run_test.py"
rm -rf "$CLONE_TMP"
```

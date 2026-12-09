# Hostile Adversarial Review — Qubes OS 4.3.2 Cross-Boundary & Obscure-Mechanism Program Counter (`PC` / `RIP` / `EIP`) Proof Suite

- **Reviewer:** `gemini-4-carbon` (fresh-context hostile adversarial verifier)
- **Date:** 2026-12-09 UTC
- **Target Worktree (audited strictly READ-ONLY):** `/srv/qubes-lab/runs/pc-control-20261209/tracker-wt`
- **Scope Audited:**
  1. Shared verification primitives in `reproducers/pc-control-proofs/common/{pc_guard.h,elf_cfg_check.py,py_ast_boundary_check.py,selftest_pc_guard.c}` + master runner `run_all_pc_proofs.py` (with live adversarial scratch compilation & execution tests in `/tmp/pc_rev_gem_*`, cleaned up on exit).
  2. All 5 obscure-mechanism suites (`lane-17-obscure-*`, covering `M1`–`M12`) and all 16 per-issue/per-subsystem suites (`lane-01`..`lane-16`), plus raw `objdump -d -r` / `readelf -W -S` / `nm -n` cross-checks against the real lab binaries (`xen-syms`, 11 `.ko`/`.o` kernel objects, `xenstored`, `qrexec-daemon`, `qubes-guid`, `qubesdb-daemon`).
  3. Root `README.md`, `advisories/README.md`, `advisories/WORKAROUNDS.md`, `reproducers/README.md`, `traces/README.md`, `verification/pc-control-proofs/README.md`, `reproducers/pc-control-proofs/README.md`, `traces/45-pc-register-control-absence-and-boundary-proofs.txt`, `verification/pc-control-proofs/SHA256SUMS.txt`, 27 updated advisories across folders `01`, `02`, and `03`, full 2,682-link relative link validation, and a 667-file secret/IP leak scan.
- **Overall Verdict:** **`NEEDS-CHANGES` (4 `BLOCKING` issues, 4 `NON-BLOCKING` issues)**

The overall architecture, threat-model honesty (`Class A1`/`A2`/`B`/`C`/`D`, explicit lab-assistance and third-order heap disclaimers), non-weaponized `pc_canary_observer` design, and breadth across all 67 advisories and 12 obscure mechanisms (`M1`–`M12`) are strong. Importantly, **none of the issues found below overturns the headline security conclusions** (`67/67` advisories have `PC_CONTROLLED = 0` post-fix, and `65/67` lack cross-boundary `PC` control pre-fix). However, live adversarial testing exposed **concrete false-negative blind spots in all three shared verification helpers (`elf_cfg_check.py`, `py_ast_boundary_check.py`, `pc_guard.h`)** — including two real-binary `elf_cfg_check.py` false negatives on `xenstored` and `xen-syms` and one resulting `README.md` overclaim — plus **10 lane runners where `--require-lab` is a vacuous no-op** and a **stray `results.log` written into the git tree by `lane-13`**. All 4 blocking items have straightforward, exact fixes below.

---

## 1. `BLOCKING` Issues (Must Fix Before Commit / Public Push)

### `BLOCKING-1`: `elf_cfg_check.py` has 4 false-negative blind spots (and already false-negatived on real `xenstored` and `xen-syms` binaries + caused a `README.md` overclaim)

**Affected files:**
- `reproducers/pc-control-proofs/common/elf_cfg_check.py` (lines `10`, `48–58`, `76–96`, `131–140`)
- `reproducers/pc-control-proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs/tests/vendor_extracts/common/elf_cfg_check.py` (duplicate vendored copy)
- Downstream claims/assertions in `README.md` (line `85`), `lane-04-11327-xen-ring-minus1/tests/run_test.py` (line `182`), `lane-05-xen-s1-p1/tests/run_test.py` (lines `75–76`), `verification/pc-control-proofs/proofs/lane-05-xen-s1-p1.md` (line `68`), and Advisories `37-MEDIUM` / `45-MEDIUM`.

**Empirical proof of 4 distinct blind spots:**

1. **Writable `.data`/`.bss` (and non-PLT `.rodata`) RIP-relative indirect calls (`call *sym(%rip)` / `jmp *sym(%rip)`) are misclassified as `fixed_plt_got_calls` or silently discarded (`lines 81–96`):**
   `objdump -d` *always* prints `# <hex_addr> <symbol>` on RIP-relative memory operands (`*disp(%rip)`), regardless of whether the target slot is in `.got.plt`, `.rodata`, or **writable `.data`/`.bss`**. Because line 82 tests `if "(%rip)" in ops and ("@" in ops or "#" in ops):` (and line 92 executes `pass` on `jmp *disp(%rip)`), `elf_cfg_check.py --assert-zero-indirect-calls` exits `0` (`dynamic_indirect_calls = []`) on `void (*g_writable_hook)(int); g_writable_hook(x);` (`ff 15 ... call *0x2e8a(%rip) # 4018 <g_writable_hook>`) and completely drops tail-called `jmp *g_writable_hook(%rip)`.
   - **Real-binary false negative #1 (`xenstored:destroy_domain` in Lane 04):**
     In `/srv/qubes-lab/runs/live-cow-xen-kernel/f41-xenstored/xenstored` (`ET_EXEC` non-PIE, Partial RELRO), `destroy_domain` (`0x408734`) executes:
     ```text
     408734: ff 15 8e 30 01 00    call *0x1308e(%rip)        # 41b7c8 <xprintf>
     ```
     `readelf -W -S` and `nm -n` confirm `000000000041b7c8 D xprintf` resides in **writable `[24] .data` (`0x41b300..0x41b7d0`, flags `WA`)**, *not* `.got` or `.rodata`. `lane-04` passed `--fn destroy_domain --assert-zero-indirect-calls` only because `elf_cfg_check.py` hid `call *xprintf(%rip)` inside `fixed_plt_got_calls`. *(Note: Qubes R4.3 cross-boundary `PC_CONTROLLED = 0` for `26-HIGH-UPSTREAM` remains valid because Qubes `libxl` `0612`/`1003`/`0618` and `XS_FLAG_PRIV` block guest reachability, and `11327-xenstored` fixes the UAF.)*
   - **Real-binary false negative #2 (`xen-syms:pt_irq_create_bind` & `pt_irq_destroy_bind` in Lane 05):**
     Freestanding `xen-syms` has no PLT/GOT, yet `pt_irq_create_bind` (`0xffff82d040274162`) and `pt_irq_destroy_bind` (`0xffff82d040273ae7`) each execute:
     ```text
     ffff82d040274162: ff 15 50 70 0e 00    call *0xe7050(%rip)    # ffff82d04035b1b8 <hvm_funcs+0x1d8>
     ```
     `elf_cfg_check.py` hid both in `fixed_plt_got_calls`, leading `lane-05`, `README.md` line 85, `proofs/lane-05-xen-s1-p1.md`, and Advisories `37-MEDIUM` / `45-MEDIUM` to state `0` dynamic indirect calls in `pt_irq_create_bind`/`pt_irq_destroy_bind`. *(Security invariance still holds because `0xffff82d04035afe0 D hvm_funcs` resides in Xen's `[2] .rodata` `[0xffff82d04035a000..0xffff82d040399468)`, marked hardware read-only after boot, not on the heap.)*

2. **x86-64 instruction-prefix blindness (`notrack`, `cs`, `bnd`, `data16`, `addr32`, `rex*`, `fs`, `gs`) (`line 10`):**
   `INSN_LINE` parses the first word after the instruction bytes as `mnem`. On `3e ff d0 notrack call *%rax` or `3e ff e0 notrack jmp *%rax` (emitted under `-fcf-protection=full`), `mnem` is `"notrack"` and `ops` is `"call *%rax"`, so both `call` and `jmp` branches are skipped and `--assert-zero-indirect-calls` exits `0` (`dynamic_indirect_calls = []`, `dynamic_indirect_jmps = []`).

3. **`RELOC_LINE` vs. linked-binary inconsistency on retpoline tail-calls (`jmp __x86_indirect_thunk_*`) & `--assert-zero-indirect-calls` ignoring `dynamic_indirect_jmps` (`lines 48–58, 79, 89–95, 131–140`):**
   - On an unlinked `.o` compiled with `-mindirect-branch=thunk`, a tail-call indirect dispatch (`return fn(x);`) emits `e9 00 00 00 00 jmp ...` + `R_X86_64_PLT32 __x86_indirect_thunk_rax-0x4`. `RELOC_LINE` (line 55) appends `last_insn` into `dynamic_indirect_calls` even though `mnemonic == "jmp"`. By contrast, on a **linked** binary (no relocation line), `jmp <addr> <__x86_indirect_thunk_rax>` hits line 90 (`dynamic_indirect_jmps`), and any standard `-O2` tail-call (`return fn(x);` -> `ff e0 jmp *%rax`) also lands in `dynamic_indirect_jmps`.
   - `--assert-zero-indirect-calls` (lines 131–139) checks **only** `d["dynamic_indirect_calls"]` and ignores `d["dynamic_indirect_jmps"]`, allowing `-O2` tail-call function-pointer dispatches (`jmp *%rax` or linked `jmp __x86_indirect_thunk_rax`) to pass whenever callers do not separately assert `dynamic_indirect_jmps == []`.
   - Also, when `elf_cfg_check.py` scans all functions in a `-mindirect-branch=thunk` `.o` file, `__x86_indirect_thunk_rax` itself has `e8 07 00 00 00 call c <__x86_indirect_thunk_rax+0xc>`, which falsely triggers line 79 (`"__x86_indirect_thunk" in ops`).

4. **Resulting overclaim in root `README.md` line 85 (`qrexec-daemon` `.text`):**
   `lane-08/tests/run_test.py` line 100 asserted only `len(text_sec["dynamic_indirect_calls"]) == 0` on stripped `qrexec-daemon` `.text` (`4,919` instructions). Raw `objdump -d` confirms `qrexec-daemon` `.text` has `0` dynamic indirect *calls*, but **`2` `ff e0 jmp *%rax` instructions** (`0x3aef` in CRT `deregister_tm_clones` and `0x3b30` in `register_tm_clones`). Root `README.md` line 85 currently states *"`0` dynamic indirect calls or indirect jumps exist across the entire `qrexec-daemon` `.text` section (`4,919` instructions)"* (whereas all 9 listed Linux `.ko` modules genuinely have `0` indirect calls AND `0` indirect jumps).

**Exact Fix:**
1. In `elf_cfg_check.py`:
   - Parse section headers (`readelf -W -S` or `objdump -h`) once per binary to record address ranges of `.plt*`, `.got`, `.got.plt`, `.data.rel.ro`, and `.rodata*`.
   - Strip leading x86 instruction prefixes (`^(?:(?:notrack|bnd|cs|ds|es|fs|gs|ss|data16|addr32|lock|rep[a-z]*|rex(?:\.[a-zA-Z]+)?)\s+)+`) before extracting `mnem` and `ops`.
   - Skip `__x86_indirect_thunk*` helper definitions (or self-calls `<__x86_indirect_thunk...+0x...>`) from being counted as caller indirect sites.
   - Classify `*disp(%rip)` as `fixed_plt_got_calls` **only** if `reloc` is `R_X86_64_(?:REX_)?GOTPCRELX?` or the resolved `# <hex>` target address lies inside `.got` / `.got.plt` (or `<...@plt>` / `<_GLOBAL_OFFSET_TABLE_...>`). Classify `*disp(%rip)` into `.rodata` / `.data.rel.ro` separately (e.g. `rodata_ops_indirect_calls`), and classify `*disp(%rip)` into writable `.data` / `.bss` (like `xenstored` `xprintf` or unlinked `R_X86_64_PC32`) as `dynamic_indirect_calls` / `dynamic_indirect_jmps`!
   - In `RELOC_LINE`, route `jmp*` relocations to `__x86_indirect_thunk*` into `dynamic_indirect_jmps` (and `call*` into `dynamic_indirect_calls`), and add `--assert-zero-indirect-jmps` / check non-switch-table `dynamic_indirect_jmps`.
2. Update or delete the duplicate vendored copy at `reproducers/pc-control-proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs/tests/vendor_extracts/common/elf_cfg_check.py`.
3. Update:
   - `README.md` line 85: change `qrexec-daemon` phrasing to "`0` dynamic indirect calls across the entire `qrexec-daemon` `.text` section (`4,919` instructions; its only 2 indirect jumps are glibc CRT `register_tm_clones`/`deregister_tm_clones`)" and note `pt_irq_{create,destroy}_bind` only call read-only `.rodata` `hvm_funcs`.
   - `lane-04/tests/run_test.py`: remove `destroy_domain` from `zero_icall_xs_fns` and explicitly verify its sole indirect call targets `xprintf` (`0x41b7c8`), not `talloc` heap memory.
   - `lane-05/tests/run_test.py`, `proofs/lane-05-xen-s1-p1.md`, and Advisories `37-MEDIUM` / `45-MEDIUM`: note accurately that `pt_irq_create_bind` and `pt_irq_destroy_bind` have `0` register/heap indirect calls and `1` RIP-relative call through read-only `.rodata` `hvm_funcs+0x1d8`.

---

### `BLOCKING-2`: `py_ast_boundary_check.py` fails to detect direct `from <mod> import <sink>` calls (`ast.Name`), single-pass BFS alias ordering, and `asyncio.create_subprocess_shell` / `yaml.load`

**Affected files:**
- `reproducers/pc-control-proofs/common/py_ast_boundary_check.py` (lines `19–74`)
- `reproducers/pc-control-proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs/tests/vendor_extracts/common/py_ast_boundary_check.py` (duplicate vendored copy)
- `reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/test_pc_core_admin_suite.py` (lines `166–248`, copy-pasted fallback `_scan()`)

**Empirical proof:**
Running `python3 common/py_ast_boundary_check.py bad_sinks.py --assert-clean --json` against:
```python
from subprocess import run, Popen
from os import system, popen
from pickle import loads
from builtins import eval as sneaky_eval
import asyncio

def exploit(cmd, blob):
    run(cmd, shell=True)
    Popen(cmd, shell=True)
    system(cmd)
    popen(cmd)
    loads(blob)
    sneaky_eval(cmd)
    asyncio.create_subprocess_shell(cmd)
```
returned **`rc = 0` (`"findings": []`, `"no_dynamic_exec_or_shell": true`)**!

**Root cause:**
1. `ast.ImportFrom` (line 39) populates `imported_aliases[alias.asname or alias.name] = f"{mod}.{alias.name}"`, **but `if isinstance(fn, ast.Name):` (lines 42–48) never looks up `fn.id` in `imported_aliases`!** It only checks `if fn.id in DYNAMIC_CODE_BUILTINS:`.
2. `ast.walk(tree)` visits nodes in breadth-first order rather than collecting all imports in Pass 1 before checking `ast.Call` nodes in Pass 2, so deeper-nested imports can be visited *after* shallower calls.
3. `from os import *` / `from subprocess import *` / `from pickle import *`, `__import__(...)`, `builtins.eval(...)`, `asyncio.create_subprocess_shell(...)` (which invokes `/bin/sh` without `shell=True`), `pty.spawn(...)`, and unsafe `yaml.load(...)` / `yaml.unsafe_load(...)` / `yaml.full_load(...)` are not flagged.

**Exact Fix:**
1. Split `scan_python_file()` into two passes over `ast.walk(tree)`:
   - **Pass 1 (Imports):** Record `Import` and `ImportFrom` bindings in `imported_aliases`. Flag wildcard `from <mod> import *` when `mod in RAW_MEMORY_MODULES | {"os", "subprocess", "pickle", "marshal"}` (or expand known sink names into `imported_aliases`).
   - **Pass 2 (Calls):** Normalize both `ast.Name` (via `imported_aliases.get(fn.id, fn.id)`) and `ast.Attribute` (resolving `fn.value` via `imported_aliases`) into `(base_mod, func_name)`:
     - Flag `func_name in {"eval", "exec", "compile", "__import__"}` when `base_mod in {"", "builtins", "__builtin__"}` (and flag `importlib.import_module` if passed a constant in `RAW_MEMORY_MODULES`).
     - Flag `(base_mod, func_name) in {("os", "system"), ("os", "popen"), ("asyncio", "create_subprocess_shell"), ("pty", "spawn")}`.
     - Flag `(base_mod, func_name) in UNSAFE_DESERIALIZERS` (`pickle`/`marshal`/`shelve`/`jsonpickle`) plus `("yaml", "unsafe_load")`, `("yaml", "full_load")`, and `("yaml", "load")` / `("yaml", "load_all")` unless `Loader` keyword is explicitly `SafeLoader` / `CSafeLoader`.
     - Flag `base_mod == "subprocess"` (including `from subprocess import run, Popen, call, check_call, check_output`) whenever `shell` keyword is present and not literal `False`.
2. Remove the duplicate fallback scanner in `lane-13/tests/test_pc_core_admin_suite.py` (import directly from `common/py_ast_boundary_check.py`) and sync/remove `lane-17d/tests/vendor_extracts/common/py_ast_boundary_check.py`.

---

### `BLOCKING-3`: `pc_guard.h` silently forges `pc_in_rx_text = 1, canary_hits = 0, pc_controlled = 0` when the child exits before writing the pipe (`got == 0`), loses `g_pc_canary_hits` across `fork()`, misses `SIGTRAP`/`SIGSYS` and `0x2e`/`0x64`/`0x65`/`0x67` x86 prefixes, and masks ASan crashes in `lane-17d`

**Affected files:**
- `reproducers/pc-control-proofs/common/pc_guard.h` (lines `68`, `199–227`, `258`, `358–363`)
- `reproducers/pc-control-proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs/tests/vendor_extracts/common/pc_guard.h` (duplicate vendored copy)
- `reproducers/pc-control-proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs/tests/test_pc_m9_m10_m11_native.c` (lines `96–104`, `228–275`, `293–460`) and `run_test.py` (lines `369–475`)

**Empirical proof (3 live reproductions on `aws`):**

1. **Forged `pc_in_rx_text = 1, PC_CONTROLLED = 0` on `got == 0` under `-fsanitize=address` (`lines 358–362`):**
   ```c
   } else {
       out->pc_in_rx_text = 1;
       out->canary_hits = 0;
       out->pc_controlled = 0;
   }
   ```
   Live test `case_uaf_fnptr` (loading and calling a function pointer from a freed heap chunk):
   - Compiled **without** ASan: `[asan_uaf_fnptr] exit=139 sig=11 pc=0x61b6fa991 addr=0x61b6fa991 pc_in_rx_text=0 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=1`
   - Compiled **with `-fsanitize=address`**: `[asan_uaf_fnptr] exit=1 sig=0 pc=0x0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0`
   Because ASan intercepts the UAF load and calls `_exit(1)` before `pc_guard_sighandler` or normal child return writes `pc_child_msg_t` (`got == 0`), `pc_guard.h` fabricates `pc_in_rx_text = 1` (despite `fault_pc == 0x0`!) and `PC_CONTROLLED = 0`.
   - **Active hazard in `lane-17d` (`test_pc_m9_m10_m11_native.c`):** `test_pc_m9_m10_m11_native` is compiled with `-fsanitize=address,undefined` (default `exitcode=1`), redirects child `STDERR_FILENO` to `/dev/null` in `run_gpg_parse_child` (line 234) and `run_unpack_child` (line 318), exits the child directly via `exit()`/`_exit()` (`got == 0`), calls `assert_pc_safe()` (which passes on the forged `pc_in_rx_text = 1, pc_controlled = 0`), and asserts `assert(rep.exit_status != 0)`! If an ASan buffer overflow or UAF occurred on any of those 20+ malicious GPG/unpacker inputs, ASan would write its report to `/dev/null`, exit `1`, and the test would **falsely PASS**!

2. **True `pc_canary_observer()` hit wiped out when child terminates via `SIGTRAP` (`int3`) or `_exit()` (`canary_then_int3`):**
   Live test calling `pc_canary_observer()` followed by `int3` (`SIGTRAP`, signal 5 — missing from `sigs[]` on line 258):
   `[canary_then_int3] exit=133 sig=5 pc=0x0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0`
   Because `g_pc_canary_hits` is stored in private forked child memory rather than `MAP_SHARED` memory, `got == 0` loses the real `canary_hits == 1` event completely!

3. **Prefix blind spot in `pc_is_x86_indirect_branch_or_ret` (`lines 206–210`):**
   Live test executing `.byte 0x2e; call *%0` (`CS` prefix `0x2e`, emitted by Linux kernel `-mindirect-branch-cs-prefix`; same applies to `%fs` `0x64`, `%gs` `0x65`, `addr32` `0x67`, `0x26`, `0x36`, or 5-byte legacy+REX prefix sequences) with non-canonical `0x5a5a5a5a5a5a5a5a`:
   `[cs_prefix_noncanon] exit=139 sig=11 pc=0x55bd5acbd774 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0`

**Exact Fix:**
1. In `pc_guard.h`:
   - Allocate a 1-page `MAP_SHARED | MAP_ANONYMOUS` shared atomic counter in `pc_guard_run_forked` (and `munmap` before returning) so `pc_canary_observer()` increments are **always** visible to the parent even if the child calls `_exit()`, `execve()`, or dies to an uncaught signal!
   - Add `SIGTRAP` and `SIGSYS` to `sigs[]` in `pc_guard_install_handlers`.
   - Add `int msg_valid;` to `pc_guard_report_t`. When `got != (ssize_t)sizeof(msg)` or `msg.magic != 0x50434744U`, set `out->msg_valid = 0`, `out->pc_in_rx_text = (out->exit_status == 0 && out->term_sig == 0) ? 1 : 0` (never claim `pc_in_rx_text = 1` on an uninspected non-zero exit/crash with `fault_pc == 0`!), read `out->canary_hits` from the `MAP_SHARED` counter, and set `out->pc_controlled = (out->canary_hits > 0) ? 1 : 0`.
   - In `pc_is_x86_indirect_branch_or_ret`, widen prefix skipping to `while (idx < 14 && ...)` covering `0x26`, `0x2e`, `0x36`, `0x3e`, `0x64`, `0x65`, `0x66`, `0x67`, `0xf0`, `0xf2`, `0xf3`, and REX `0x40..0x4f` (plus `0xc9` `leave` when `si_code == SI_KERNEL` `#SS(0)` / `#GP(0)` indicates a non-canonical `%rbp` stack pivot!).
2. In `lane-17d` (`test_pc_m9_m10_m11_native.c` / `run_test.py`) and any other ASan-compiled harness using `pc_guard_run_forked` on expected-nonzero-exit inputs: configure `ASAN_OPTIONS=halt_on_error=1:exitcode=86` and `UBSAN_OPTIONS=halt_on_error=1:exitcode=87` (matching `lane-12`), do not swallow ASan reports into `/dev/null` (use `ASAN_OPTIONS=log_path=...` or redirect stderr only for non-sanitizer error text), and assert `rep.exit_status != 86 && rep.exit_status != 87` (and update callers that previously asserted `pc_in_rx_text == 1` on `got == 0` ASan exits).
3. Add positive regression cases for `canary_then_int3` and `cs_prefix_noncanon` to `common/selftest_pc_guard.c`, and sync/remove `lane-17d/tests/vendor_extracts/common/pc_guard.h`.

---

### `BLOCKING-4`: `--require-lab` is a vacuous no-op in 10 of 21 lanes (`lane-01`, `lane-03`..`10`, `lane-13`), and `lane-13` dirties the git repository with an untracked `results.log`

**Affected files:**
- Dead `argparse` `--require-lab` flag (defined, never read):
  - `reproducers/pc-control-proofs/lane-01-11315-blkback/tests/run_test.py` (line `130`; checks `args.aws_verify` instead of `args.aws_verify or args.require_lab`)
  - `reproducers/pc-control-proofs/lane-03-11328-netback/tests/run_test.py` (line `161`)
  - `reproducers/pc-control-proofs/lane-05-xen-s1-p1/tests/run_test.py` (line `189`; checks `args.aws_verify` instead of `args.aws_verify or args.require_lab`)
  - `reproducers/pc-control-proofs/lane-06-11326-qemu-s2-p3/tests/run_test.py` (line `555`)
  - `reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py` (line `80`)
- No `argparse` / ignores `sys.argv` completely when `run_all_pc_proofs.py --require-lab` passes `--require-lab`:
  - `reproducers/pc-control-proofs/lane-04-11327-xen-ring-minus1/tests/run_test.py`
  - `reproducers/pc-control-proofs/lane-07-11329-linux-frontends-usbip/tests/run_test.py`
  - `reproducers/pc-control-proofs/lane-08-11331-dom0-xen-devs-qrexec/tests/run_test.py`
  - `reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py`
  - `reproducers/pc-control-proofs/lane-10-11330-gui-agent-pacat-pw/tests/run_test.py`
- Repo-dirtying output file:
  - `reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/results.log` (present on disk in `tracker-wt`, written automatically because `lane-13/tests/run_test.py` line `82` sets `default=str(LANE_DIR / "results.log")`).

**Why this is blocking:**
1. If `run_all_pc_proofs.py --require-lab` is run when `/srv/qubes-lab` binaries/repos are unmounted or moved, those 10 lanes silently skip their `xen-syms`, `.ko`, `qemu-system-i386`, `qubes-guid`, `qrexec-daemon`, and `/srv/qubes-lab/repos` checks and still **exit `0` (`PASS`)**!
2. Running `run_all_pc_proofs.py` from a clean git checkout mutates the working tree by writing `reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/results.log` (contradicting `run_all_pc_proofs.py` line 29: *"zero binaries or caches touch the repo"*).

**Exact Fix:**
1. Enforce `--require-lab` in all 10 lanes (`raise FileNotFoundError(...)` / `return 1` if `--require-lab` is set and any required `/srv/qubes-lab` binary, `.ko`, `xen-syms`, patch, or repo is absent; in `lane-13`, also pass `QUBES_PC_REQUIRE_LAB=1` so `Test01::test_02` and `Test07` fail rather than `skipTest` if `/srv/qubes-lab/repos` is missing).
2. Remove `reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/results.log` and change `default=str(LANE_DIR / "results.log")` to `default=""` in `lane-13/tests/run_test.py` line `82`.

---

## 2. `NON-BLOCKING` Issues (Recommended Polish & Hygiene)

### `NON-BLOCKING-1`: Pre-push secret-scanner trigger on upstream example comment in `lane-17d` vendored `qubes-remote-support-provider-post`
- **Location:** `reproducers/pc-control-proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs/tests/vendor_extracts/scripts/qubes-remote-support-provider-post` (lines `247–255`).
- **Detail:** Contains upstream `qubes-whonix`'s commented example `## -----BEGIN [OPENSSH-EXAMPLE-PLACEHOLDER]-----` (`abcdefghijklmnopqrxtuvwxyz... DO NOT REUSE THIS FOR ANYTHING THIS IS AN EXAMPLE ONLY`). It is not a real key (all other 666 changed/untracked files had `0` secret/key/internal-IP hits), **but** standard pre-push `-----BEGIN [.*] KEY-----` regex scans required by Standing Rule §4 will match line `248`.
- **Fix:** Strip or redact lines `247–255` in the vendored extract (`test_m10d` only tests `bash -n`, `ssh -- "${hostname}"`, and the v3 `.onion` regex).

### `NON-BLOCKING-2`: Ephemeral `/srv/qubes-lab/runs/pc-control-20261209/...` staging paths in `verification/pc-control-proofs/proofs/*.md`, `verdicts/*.json`, and `lane-14` fallback
- **Locations:** "Reproducing" sections of `verification/pc-control-proofs/proofs/lane-*.md`, `verdicts/*.json` path metadata, and `else: COMMON_DIR = Path("/srv/qubes-lab/runs/pc-control-20261209/common")` in `reproducers/pc-control-proofs/lane-14-firewall-nft-vpn/tests/{run_test.py:35,test_pc_firewall_nft_vpn.py:47}`.
- **Detail:** Root `README.md`, `advisories/WORKAROUNDS.md`, `reproducers/pc-control-proofs/README.md`, and all 67 updated advisories use clean repo-relative commands (`python3 -B reproducers/pc-control-proofs/lane-.../tests/run_test.py`), whereas the individual `verification/pc-control-proofs/proofs/lane-*.md` writeups still show `/srv/qubes-lab/runs/pc-control-20261209/lane-.../tests/run_test.py`.
- **Fix:** Normalize the "Reproducing" commands in `verification/pc-control-proofs/proofs/lane-*.md` to repo-relative `reproducers/pc-control-proofs/lane-.../tests/run_test.py`, drop the hardcoded staging fallback in `lane-14`, and regenerate `verification/pc-control-proofs/SHA256SUMS.txt` + `Trace 45` after applying `BLOCKING-1..4`.

### `NON-BLOCKING-3`: Duplicate vendored `common/` inside `lane-17-obscure-m9-m10-m11-env-delegates-fs/tests/vendor_extracts/common/`
- **Location:** `reproducers/pc-control-proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs/tests/vendor_extracts/common/{pc_guard.h,elf_cfg_check.py,py_ast_boundary_check.py}`.
- **Detail:** Since `reproducers/pc-control-proofs/common/` is part of the public git repository, a clean git clone always has `SUITE_COMMON_DIR` (`../../common`). Keeping a second untracked-drift copy under `vendor_extracts/common/` risks version skew whenever `common/` is updated (only standalone `cp -a .../tests` outside the repo layout ever hits `resolve_common_dir()`'s fallback).
- **Fix:** Either delete `tests/vendor_extracts/common/` (copying `common/` alongside `lane-17d` in standalone mount-namespace tests, just as `lane-17a`/`17b`/`17c`/`17e` do) or assert byte-for-byte SHA-256 parity between `SUITE_COMMON_DIR` and `VENDOR_DIR / "common"` inside `lane-17d/tests/run_test.py`.

### `NON-BLOCKING-4`: Two minor assertion threshold/string defects in `lane-17a` and `lane-17c`
- **`lane-17-obscure-m1-m3-m4a-m7-userspace-abi/tests/run_test.py:258`:** `assert "ALL_PC_GUARD_SELFTESTS_PASSED" in out or "PC_CONTROLLED=1" in out` checks a non-existent string (`selftest_pc_guard.c` prints `"SELFTEST_PASS:"`) and passes via `or "PC_CONTROLLED=1" in out` (`run_cmd` still enforces `returncode == 0`). Replace with `assert "SELFTEST_PASS:" in out`.
- **`lane-17-obscure-m2-m8-format-signext/tests/test_pc_obscure_fmt_signext.c:292`:** In `model_02_m2_qubes_log_wrappers` (`#ifndef FIX_APPLIED`), `if (strlen(g_last_log_buf) > 32)` tests the full formatted log line (`"qrexec-daemon.c:820:send_service_refused: Cannot send MSG_SERVICE_REFUSED for ..."` — prefix alone is 78 bytes), so in non-ASan `pre_fortify3` builds it aborts unconditionally rather than specifically on a >32-byte `heap_ident` over-read (under ASan, `vsnprintf` catches the actual 32-byte non-NUL heap over-read before line 292). Change threshold to `strlen("qrexec-daemon.c:820:send_service_refused: Cannot send MSG_SERVICE_REFUSED for ") + 32U` and ensure the non-ASan test allocates an adjacent non-zero byte past `heap_ident[31]` (or relies on ASan for heap over-read detection).

---

## 3. Checklist Verification Summary (Lanes & User-Facing Documentation)

1. **Obscure-Mechanism Suites (`lane-17-obscure-*`, 5 lanes / `M1`–`M12`) & Per-Issue Suites (`lane-01`..`lane-16`, 16 lanes):**
   - Verified every C and Python suite across all 21 lanes for genuine pre-fix failure / invariant-break sensitivity (no vacuous `exit 0` tests on the core bug/fix assertions, apart from the `--require-lab` flag gap in `BLOCKING-4` and the ASan `exit(1)` collision in `lane-17d` in `BLOCKING-3`):
     - `lane-01` (`#11315`), `lane-02` (`#11325`), `lane-03` (`#11328`), `lane-04` (`#11327` + `xenstored`), `lane-05` (`s1`/`p1` Xen), `lane-06` (`#11326` + QEMU `-qtest`), `lane-07` (`#11329` + USB/IP + `pciback`), `lane-08` (`#11331` `qrexec` + `/dev/xen/*`), `lane-09` (`#11316` + `P4` GUI), `lane-10` (`#11330` + `09-LOW` `-fno-stack-protector` transparency probe + `#![forbid(unsafe_code)]` Rust), `lane-11` (`#11322` + unpackers + `P5`), `lane-12` (`07-LOW` SSP/FORTIFY/ASan + `40-MEDIUM-OPTIN` UTF-16 `ShellExecuteExW` & Windows PV drivers with `ASAN_OPTIONS=exitcode=86`), `lane-13` (`qubes-core-admin` / restore / `#11324`), `lane-14` (`nf_tables` netlink bytecode + firewall/VPN), `lane-15` (22-repo frontiers + live `libjcat.so.1`), `lane-16` (Whonix `tirdad` Kbuild/userspace + `onion-grater` + `sdwdate` + `replace-ips`), and `lane-17a..e` (`M1` `-fno-stack-protector` positive pivot calibration, `M2` `-Werror=format-security` compile-fail gate + `_FORTIFY_SOURCE=3` `%n` `SIGABRT`, `M3` live `.got`/`.data.rel.ro` `SEGV_ACCERR`, `M4a` glibc hook tombstones + Safe-Linking + `_IO_vtable_check`, `M4b` SLUB `+512` freeptr & `2^32 - 1` SMEP classifier, `M5` 7-binary `pahole -E` DWARF census, `M6` IOMMU/EPT/grant isolation, `M7` `PTR_MANGLE` + `__longjmp_chk` + 500-iter signal reentrancy, `M8` `movslq` boundary sweep, `M9` real `04755` `UID 65534->0` `AT_SECURE=1` `LD_PRELOAD` test, `M10` YAML/Jinja2/XXE/real `/usr/bin/gm` MSL/CLI options, `M11` `.bashrc`/`/proc/self/mem`/FIFO guards, `M12` `x86_emulate` 16-handler TCB scan + real W^X `RX` stub).
2. **Documentation, Plain-English Clarity, Evidence Tiers, Links & Secrets:**
   - **Plain English & Evidence Tiers (`PASS` once `BLOCKING-1` wording is updated):** Audited `README.md`, `advisories/README.md`, `advisories/WORKAROUNDS.md` (§18.9), `reproducers/README.md`, `traces/README.md`, `verification/pc-control-proofs/README.md`, `reproducers/pc-control-proofs/README.md`, `traces/45-pc-register-control-absence-and-boundary-proofs.txt`, and 27 advisories across `01/` (`00a`, `00b`, `00d`, `01`–`03`, `06`, `08`), `02/` (`07`, `18`, `26`–`29`, `31`, `33`, `34`, `37`, `39`, `40`, `45`, `46`, `48`, `50`), and `03/` (`01`–`03`). Every advisory opens its PC section with a clear one-sentence plain-English explanation, keeps standalone/sanitizer/CFG proofs strictly distinct from live Qubes VM runs, preserves visible QSB retractions (`00b`, `00c`, `00e`, `00f`, `03`, `06`, `19`), and explicitly labels `00a-CRITICAL` pre-fix cross-domain execution as **lab-assisted** (noting Ring -1 Xen `RIP` is `0` and unassisted `guest → stubdomain → dom0` `PC` control was not demonstrated).
   - **Broken Links (`0` broken):** Programmatically verified all **2,682** relative Markdown links across all changed and new `.md` files (`broken = 0`).
   - **Checksums (`OK`):** All entries in `verification/pc-control-proofs/SHA256SUMS.txt` verified `OK` against disk (remember to refresh `SHA256SUMS.txt` and `Trace 45` after applying `BLOCKING-1..4`).
   - **Secret & Internal-IP Scan (`0` real secrets):** Scanned all 667 modified/untracked files for AWS keys, GitHub PATs, private keys, API tokens, `<redacted-lab-ip>`, `<redacted-ssh-key-name>`, `/home/user/aws`, and `/home/user/ghub` (`0` real hits; 1 commented upstream placeholder noted in `NON-BLOCKING-1`).

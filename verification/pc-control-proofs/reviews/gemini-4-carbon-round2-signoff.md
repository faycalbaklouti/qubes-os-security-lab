# Round-2 Hostile Adversarial Sign-Off — Qubes OS 4.3.2 Cross-Boundary & Obscure-Mechanism Program Counter (`PC` / `RIP` / `EIP`) Proof Suite

- **Reviewer:** `gemini-4-carbon` (Round-2 adversarial re-verification)
- **Date:** 2026-12-09 UTC
- **Target Worktree (audited strictly READ-ONLY):** `/srv/qubes-lab/runs/pc-control-20261209/tracker-wt`
- **Round-2 Verdict:** **`PASS` (8/8 Round-1 items resolved & empirically re-verified; `0` remaining blocking issues)**

---

## 1. Item-by-Item Re-Verification of All 8 Round-1 Findings

### `BLOCKING-1` — `common/elf_cfg_check.py` false-negative blind spots & downstream `README.md` / `lane-04` / `lane-05` / Advisory `37` & `45` claims: **`PASS`**
- **Code verification (`reproducers/pc-control-proofs/common/elf_cfg_check.py`):**
  - Parses section headers and `PT_GNU_RELRO` / `BIND_NOW` via `readelf -W -l -d` and `readelf -W -S` (`parse_elf_sections`), separating `.got`/`.plt` (`got_ranges`), non-writable `.rodata` and Full-RELRO `.data.rel.ro` (`ro_ranges`), and writable `.data`/`.bss` (`rw_ranges`).
  - Strips all x86 instruction prefixes (`notrack`, `bnd`, `cs`, `ds`, `es`, `fs`, `gs`, `ss`, `data16`, `addr16`, `addr32`, `lock`, `rep*`, `rex*`) in `strip_x86_prefixes()` before matching branch/trap mnemonics.
  - Skips `__x86_indirect_thunk*` and `__x86_return_thunk*` definitions so internal retpoline setup instructions do not self-match.
  - Classifies `*disp(%rip)` calls/jumps into `fixed_plt_got_calls` (only `.got`/`.plt`/`GOTPCREL`), `rodata_const_indirect_{calls,jmps}` (verified non-writable or Full-RELRO), or `dynamic_indirect_{calls,jmps}` (writable `.data`/`.bss` or unlinked PC32).
  - Routes `.o` `RELOC_LINE` `jmp` relocations to `__x86_indirect_thunk*` into `dynamic_indirect_jmps` (and `call` into `dynamic_indirect_calls`), validates `.rodata` PIC/non-PIC `switch` jump tables (`is_verified_rodata_switch_jmp`), and enforces both `dynamic_indirect_calls == 0` and `dynamic_indirect_jmps == 0` under `--assert-zero-indirect-calls`.
- **Live adversarial scratch verification (`/tmp/pc_rev_gem2_*`, cleaned up):**
  - `13/13` adversarial ELF targets matched expected exit codes: `-mindirect-branch=thunk` `.o` (`ALL`, `tail_reg`, `call_reg` -> `rc=1`), linked `-mindirect-branch=thunk` `tail_reg` (`rc=1`), Full-RELRO writable `.bss` `call_global` & `tail_global` (`rc=1`), Full-RELRO `.data.rel.ro` `call_relro` (`rc=0`), `-fcf-protection=full` `cet_notrack_call` & `cet_notrack_jmp` (`rc=1`), `.rodata` 8-case `real_switch` (`rc=0`), real `xenstored` `destroy_domain` (`rc=1`, `<xprintf>` in writable `.data`), and real `xen-syms` `pt_irq_create_bind` (`rc=1`, `<hvm_funcs+0x1d8>`).
- **Documentation & lane updates verified:**
  - `README.md` (line `85`) now accurately states `0` dynamic indirect calls across `qrexec-daemon` `.text` (`4,919` instructions; its only 2 indirect jumps are glibc CRT startup stubs `register_tm_clones`/`deregister_tm_clones`), and notes `pt_irq_{create,destroy}_bind` have `0` heap/register indirect calls and dispatch solely through post-boot read-only `.rodata` `hvm_funcs`.
  - `lane-04/tests/run_test.py` removes `destroy_domain` from `zero_icall_xs_fns` and explicitly asserts its sole indirect call targets `<xprintf>`.
  - `lane-05/tests/run_test.py`, `verification/pc-control-proofs/proofs/lane-05-xen-s1-p1.md`, `advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-*.md`, and `45-MEDIUM-*.md` accurately document `pt_irq_{create,destroy}_bind`'s `.rodata` `hvm_funcs+0x1d8` dispatch.

### `BLOCKING-2` — `common/py_ast_boundary_check.py` two-pass `ImportFrom` / `ast.Name` resolution & expanded sinks: **`PASS`**
- **Code verification (`reproducers/pc-control-proofs/common/py_ast_boundary_check.py` & `lane-13`):**
  - Implements a two-pass AST walk: Pass 1 collects all `Import` and `ImportFrom` aliases across the entire syntax tree (and flags `from <mod> import *` on `WILDCARD_DANGEROUS_MODULES`); Pass 2 resolves `imported_aliases` uniformly for both `ast.Name` and `ast.Attribute` calls, covering `eval`, `exec`, `compile`, `__import__`, `importlib.import_module` on `ctypes`/`cffi`, `os.system`, `os.popen`, `asyncio.create_subprocess_shell`, `pty.spawn`, `subprocess.*(..., shell=...)`, `pickle`/`_pickle`/`cPickle`/`marshal`/`shelve`, and `yaml.{load,load_all,full_load*,unsafe_load*}` without `SafeLoader`/`CSafeLoader`.
  - The duplicate fallback `_scan()` in `lane-13-core-admin-restore-dispvm/tests/test_pc_core_admin_suite.py` was removed; `load_ast_scanner()` now loads `common/py_ast_boundary_check.py` directly.
- **Live adversarial scratch verification (`/tmp/pc_rev_gem2_*`, cleaned up):**
  - Tested a 13-sink adversarial Python module placing all `from ... import ...` statements inside a *later* function (`late_nested_imports`) and all calls inside an *earlier* function (`early_caller`): `py_ast_boundary_check.py --assert-clean` exited `1` and caught **`13/13` findings**.
  - Tested a benign control module (`run(["id"], shell=False)`, `run(["id"])`, `yaml.safe_load`, `yaml.load(..., Loader=yaml.SafeLoader)`): exited `0` (`0` false positives).

### `BLOCKING-3` — `common/pc_guard.h` `MAP_SHARED` canary counter, `msg_valid` / ASan fail-closed reporting, `SIGTRAP`/`SIGSYS`, x86 prefix + `leave` decoding, & `lane-17d` sanitizer isolation: **`PASS`**
- **Code verification (`common/pc_guard.h`, `common/selftest_pc_guard.c`, & `lane-17d`):**
  - `pc_guard_run_forked()` maps a 4 KiB `MAP_SHARED | MAP_ANONYMOUS` page backing `g_pc_canary_shared_ptr`, installs `SIGTRAP` and `SIGSYS` alongside `SIGSEGV`/`SIGBUS`/`SIGILL`/`SIGFPE`/`SIGABRT`, and registers `atexit(pc_guard_write_clean_msg)` so clean `exit(code)` writes a valid report (`msg_valid = 1`) while abrupt `_exit()` / ASan termination leaves `msg_valid = 0` and sets `pc_in_rx_text = 0` on non-zero exits rather than forging `pc_in_rx_text = 1`.
  - `pc_is_x86_indirect_branch_or_ret()` decodes up to 14 legacy/segment/address-size/notrack/REX prefix bytes (`0x26`, `0x2e`, `0x36`, `0x3e`, `0x64`, `0x65`, `0x66`, `0x67`, `0xf0`, `0xf2`, `0xf3`, `0x40..0x4f`) as well as `0xc9` (`leave`) alongside `ret` and `0xff /2..5`.
  - `common/selftest_pc_guard.c` now calibrates **9/9** positive and negative hardware cases under both `gcc` and `clang`.
  - `lane-17d` (`run_test.py` & `test_pc_m9_m10_m11_native.c`) sets `ASAN_OPTIONS=detect_leaks=0:halt_on_error=1:exitcode=86` and `UBSAN_OPTIONS=halt_on_error=1:exitcode=87`, preserves sanitizer stderr via `__sanitizer_set_report_fd()`, and fails closed in `assert_pc_safe()` if `(rep->msg_valid != 1 && rep->exit_status != 0)` or `rep->exit_status` is `86`/`87` or `rep->pc_in_rx_text != 1`.
- **Live adversarial scratch verification under `-fsanitize=address,undefined` (`/tmp/pc_rev_gem2_*`, cleaned up):**
  - `uaf_fnptr`: `exit=86 msg_valid=0 pc_in_rx=0` (no longer forged to `pc_in_rx=1`).
  - `canary_then_int3`: `exit=133 msg_valid=1 hits=1 PC_CTRL=1`.
  - `canary_then_raw_exit`: `exit=1 msg_valid=0 pc_in_rx=0 hits=1 PC_CTRL=1` (`MAP_SHARED` counter survives `_exit(1)`).
  - `clean_libc_exit1`: `exit=1 msg_valid=1 pc_in_rx=1 PC_CTRL=0` (`atexit` distinguishes clean `exit(1)` from ASan `_exit(86)`).
  - `5prefix_noncanon` (`0x66 0x2e 0x3e 0x64 call *%reg`) & `noncanon_leave_pivot` (`leave` with non-canonical `%rbp`, `SIGBUS` `#SS(0)`): both report `ind_br=1 PC_CTRL=1`.
  - `lane17d_simulated_asan_bug`: `exit=86 msg_valid=0 pc_in_rx=0`, deterministically caught by `assert_pc_safe` (`caught_by_assert_pc_safe=1`).

### `BLOCKING-4` — Fail-closed `--require-lab` enforcement across all 21 lanes & removal of `lane-13/results.log`: **`PASS`**
- **Live negative mount-namespace verification (`/tmp/pc_rev_gem2_*`, cleaned up):**
  - Executed all 10 previously-vacuous lane runners (`lane-01`, `lane-03`, `lane-04`, `lane-05`, `lane-06`, `lane-07`, `lane-08`, `lane-09`, `lane-10`, `lane-13`) with `--require-lab` inside `sudo -n unshare -m` with `/srv/qubes-lab` masked by an empty 1 MiB `tmpfs`: **`10/10` failed closed (`rc = 1` with `FileNotFoundError`)**.
- **Repository hygiene:**
  - `reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/results.log` is deleted, `lane-13/tests/run_test.py` defaults `--results-log` to `""`, and recursive hygiene scan across `reproducers/pc-control-proofs/` confirmed **`0` `.log`, `__pycache__`, `.pytest_cache`, `.pyc`, `.o`, `.so`, or `.ko` artifacts**.

### `NON-BLOCKING-1..4` — All 4 Polish & Pre-Push Hygiene Items: **`PASS`**
- **`NON-BLOCKING-1`:** Commented placeholder key-header lines in `lane-17d/tests/vendor_extracts/scripts/qubes-remote-support-provider-post` were removed (`0` PEM key-header regex matches across all 665 modified/untracked files).
- **`NON-BLOCKING-2`:** Direct `run_test.py` reproduction commands in `verification/pc-control-proofs/proofs/lane-*.md` use repo-relative `reproducers/pc-control-proofs/...` paths; `Trace 45` (`traces/45-pc-register-control-absence-and-boundary-proofs.txt`) was re-recorded with `9/9` calibration + Part 1 (`21/21` `--require-lab`) + Part 2 (`21/21` clean-clone `unshare -m`) + Part 3 (`3/3` negative `--require-lab` fail-closed check); and all 67 entries in `verification/pc-control-proofs/SHA256SUMS.txt` verified `OK` via `sha256sum -c`.
- **`NON-BLOCKING-3`:** Duplicate `lane-17d/tests/vendor_extracts/common/` directory was deleted; `common/` is now the single source of truth.
- **`NON-BLOCKING-4`:** `lane-17a/tests/run_test.py` now asserts `"SELFTEST_PASS:" in out`, and `lane-17c/tests/test_pc_obscure_fmt_signext.c` (`model_02_m2_qubes_log_wrappers`) checks `strlen(pos + strlen("Cannot send MSG_SERVICE_REFUSED for ")) > 32U` after the 78-byte log prefix.

---

## 2. Final Integrity & Optional Pre-Push Notes

- **Relative Markdown Links:** `2,682 / 2,682` checked across all modified and new `.md` files (`0` broken).
- **Checksums:** `67 / 67` entries in `verification/pc-control-proofs/SHA256SUMS.txt` verified `OK`.
- **Credential / Machine-ID Patterns (`secret_scan.py` ruleset):** `0` matches across all modified/untracked files and `0` matches in this sign-off report.
- **Two tiny optional notes (non-blocking):**
  1. If `verification/pc-control-proofs/reviews/gemini-4-carbon-round1-review.md` is committed to the public repository, consider redacting the literal lab SSH host address / key filename mentioned in the summary bullet on line `215` (and updating its `SHA256SUMS.txt` entry) so internal lab host metadata is not echoed in the published Round-1 review file.
  2. In `common/elf_cfg_check.py` line `180`, `is_crt_jmp()` treats `ff e0` (`jmp *%rax`) under synthetic section header `.text` (`want is None`) on a stripped binary as CRT startup; all stripped binaries in this repository are paired with unstripped `.fc41` symbol peers and raw `objdump -dr` verification, so zero findings are affected.

**Final Round-2 Sign-Off Verdict: `PASS` — cleared for commit and publication.**

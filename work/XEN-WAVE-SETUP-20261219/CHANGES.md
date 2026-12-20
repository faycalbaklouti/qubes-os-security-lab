# Changes after the tool review (20 Dec)

The Gemini 4 Neon review of these tools (`R/XEN-WAVE-SETUP-20261219-rev/REVIEW.md` on the lab host, VERDICT: changes) found three blocking problems and several small ones. This round fixes all three blocking items and the non-blocking items 1 to 5, and re-classes the code a guest reaches. Chunk ids, files and line ranges did not change. Non-blocking item 6 (calibration blindness) is handled in the finder briefs. Only its note about the zero-function chunk list in SUMMARY.md is fixed here.

Tools are in this directory on both hosts. The pipeline scripts are in `scripts/` on the lab host. The evidence files are in `fixround/`.

## Tests and checks

| Run | Where | Result |
|---|---|---|
| `venv/bin/python -m pytest -v tests/` (`test-output.txt`) | aws2, boot_id `e8ad5338` | 45 passed: `test_ledger_check.py` 24, `test_wave_status.py` 14, `test_xenidx.py` 7 |
| The same tests on the pre-fix tools (`fixround/old-code-test-run.txt`) | aws2 | 17 failed, 28 passed: exactly the 17 new or changed tests fail |
| `fixround/fixround_checks.py` (`fixround/checks.txt`) | lab host, boot_id `01ef7bf1` | PASS: classes, chunk classes, NB notes against `.config`, compiled tools files, hypercall handlers |
| `scripts/chunks.py --reclass` (`coverage-check.txt`) | lab host | 0 errors: 9,340 r44 and 2,357 r43 functions each in exactly one chunk |
| Refactored `chunks.py` on the pre-fix scope (`fixround/chunks-refactor-equivalence.txt`) | lab host | all 508 chunk files, `chunks.tsv`, `coverage-check.txt`, `r43-delta.tsv` and `r43-diff-functions.tsv` byte-identical, in build mode and with `--reclass` |

## One row per review item

| Review item | What changed (file:line) | Test that proves it | Result |
|---|---|---|---|
| Blocking 1: `xenidx.py similar` never returned the named function | `xenidx.py:140` calls `rank()` without an exclude; `xenidx.py:87` drops the parameter | `test_xenidx.py::test_similar_lists_the_named_function_first`, one function each with 1, 3 and 90 windows | pass; all 3 fail on the pre-fix code |
| Blocking 2: `wave_status.py` crashed on a broken symlink and raised a false `XW-NOSTATUS` for an old-mtime file | `wave_status.py:67-68` takes the start from `os.lstat()` of the lane dir and its birth time only; `:60-64` skips a lane dir that vanishes during the read | `test_broken_symlink_in_lane_dir_does_not_stop_the_run`, `test_old_file_in_a_new_lane_dir_is_not_reported`; the existing 3-hour test still passes | pass; both fail on the pre-fix code (the first with the crash the review saw) |
| Blocking 3: `ledger_check.py` took `todo`, `?` and the like in callers and checks on dead rows | `ledger_check.py:101` accepts only `none`, and only with `unreachable` or `not-built` | `test_each_failure_kind_fails[placeholder callers on not-built]`, `[placeholder checks on unreachable]`, `test_none_accepted_in_callers_and_checks_on_unreachable` | pass; the first two fail on the pre-fix code |
| Non-blocking 1: `Index.find` could not name 142 same-name functions | `xenidx.py:99-122` (`find()`, new `parse_spec()`) accepts `tree:path:function:start` and lists candidates in that form; `callers` uses `parse_spec()` (`:144`), so an unknown tree is refused | `test_start_line_selects_one_of_two_same_name_functions[1455]`, `[1489]`, `test_same_name_without_start_lists_both_candidates`, `test_unknown_tree_is_refused` | pass; all 4 fail on the pre-fix code |
| Non-blocking 2a: start after end passed within the slack | `ledger_check.py:95` | `test_close_function_failures[start after end within the slack]` | pass; fails on the pre-fix code |
| Non-blocking 2b: a repeated row could hide a close same-name function | `ledger_check.py:132-135` matches the nearest of all same-name functions and reports a second row for it as `EXTRA` | `test_close_function_failures[row repeated for a close same-name function]`, `test_close_same_name_functions_pass_with_one_row_each` | pass; the first fails on the pre-fix code |
| Non-blocking 3a: a lane dir with an unknown chunk id printed `missing=-1` and counted as finished | `wave_status.py:112-114` (`chunk_ids()`), `:149-150` skips such lanes; the `-1` path in `gate()` is gone | `test_lane_whose_chunk_is_not_in_chunks_tsv_is_ignored` | pass; fails on the pre-fix code |
| Non-blocking 3b: a finished lane without `LEDGER.tsv` passed for a zero-function chunk | `wave_status.py:124` counts a missing `LEDGER.tsv` as `bad=1` | `test_missing_ledger_fails_a_zero_function_chunk`; `test_missing_ledger_fails_the_gate` now expects `bad=1` | pass; both fail on the pre-fix code |
| Non-blocking 3c: a repeated lead id counted twice in `leads=` | `wave_status.py:166-181` counts each lead id once per lane | `test_repeated_lead_id_counts_once` | pass; fails on the pre-fix code |
| Non-blocking 4a: NB notes named the wrong option (shadow paging) | `scripts/scope.py:370-417` (`read_config()`, `makefile_objects()`, `makefile_reason()`) checks the line's own option and the enclosing `ifeq`/`ifdef` blocks against the build's `xen/.config`, from the file's Makefile outwards | `fixround/checks.txt` section 3: 0 NB notes contradict `.config`; `fixround/scope-diff.txt`: 16 shadow rows now name `CONFIG_SHADOW_PAGING`, and `coverage/llvm.c` names `CONFIG_CC_IS_CLANG` (its own line; `CONFIG_COVERAGE` is off too) | PASS |
| Non-blocking 4b: 8 compiled tools files per tree were called "not compiled" and had no `tools-selection.tsv` row | `scripts/scope.py:240-271` lists every source the tools build compiled, from the compiler's `.d` files, and gives each one without a decision a reason (`TOOLS_UNSHIPPED` at `:55`, the directory reasons, `libxl_decision()` at `:203-210`) | `fixround/checks.txt` section 4: all 189 (r44) and 186 (r43) compiled sources have a row and none is NB; `fixround/tools-selection-diff.txt`: 106 and 104 rows added, 2 corrected, none removed | PASS; the 8 files are no longer NB rows in `scope.tsv`, they are `exclude` rows in `tools-selection.tsv` |
| Non-blocking 5a: `mce.h`, and the `amd.c` and `common.c` helpers of `guest_wrmsr()`/`guest_rdmsr()`, were D0 or BOOT | `scripts/scope_rules.py:115-137`: G for `mce.h`, `amd.c`, `common.c`, and for `mce_intel.c`, `mce_amd.c` and `mtrr/generic.c`, which the same search found; the class rule is in the module docstring (`:6-12`) | `fixround/msr-callchains.txt`: before, six non-G files took guest data on the MSR paths; after, only the monitor and vm_event checks that return at once in Qubes, and a ctags artifact in `common/cpu.c` | PASS |
| Non-blocking 5b: hypercall entries that read guest memory before their XSM check | `scripts/scope_rules.py:105-112`: G for `xen/common/sysctl.c` and `xen/arch/x86/(x86_64/)platform_hypercall.c`; `:121-123` and `:140-142` keep `mce.c`, `hypfs.c` and `x86/sysctl.c` D0, with notes | `fixround/checks.txt` section 5: of all handlers in the HVM64, HVM32 and PV64 tables of both trees, only `do_hypfs_op` and `do_mca` are outside G, and both call XSM before reading any argument | PASS |
| Orchestrator item 3: chunk classes in place, ids stable | `scripts/chunks.py:213-216` (`chunk_class()`), `:254-263` (`--reclass`); the coverage check is shared by both modes (`:219`) | `fixround/chunks-diff.txt`: 508 rows, same ids, files, ranges and counts, 11 class and priority changes; `fixround/checks.txt` section 2: 0 mismatches; `coverage-check.txt`: 0 errors | PASS |
| Non-blocking 6, first note: SUMMARY.md listed 9 of the 13 zero-function chunks | SUMMARY.md, "For the pilot" | none needed (prose) | done |

## Class changes in scope.tsv

| Tree | File | Before | After | Why |
|---|---|---|---|---|
| both | `xen/common/sysctl.c`, `xen/arch/x86/platform_hypercall.c`, `xen/arch/x86/x86_64/platform_hypercall.c` | D0 | G | the entry copies the caller's argument and checks its version before the XSM check |
| both | `xen/arch/x86/cpu/mcheck/mce.h`, `mce_intel.c`, `mce_amd.c` | D0 | G | vMCE MSR emulation with the guest's MSR index and value |
| both | `xen/arch/x86/cpu/mtrr/generic.c` | D0 | G | `is_var_mtrr_overlapped()` on the guest's MTRR state |
| both | `xen/arch/x86/cpu/amd.c`, `xen/arch/x86/cpu/common.c` | BOOT | G | `amd_set_legacy_ssbd()`, `ctxt_switch_levelling()`, `set_cpuid_faulting()` from guest MSR and CR4 writes |
| both | `xen/include/xen/coverage.h`; r44 `xen/include/xen/smp.h` | D0 | G | the header rule: its inline functions are used by files that are now G |

These files keep their class, and their notes now say why. `xen/arch/x86/cpu/intel.c` stays BOOT: its masking hook runs only on hosts without CPUID faulting, and it loads masks that Xen or the toolstack chose. `xen/common/hypfs.c`, `xen/arch/x86/cpu/mcheck/mce.c`, `xen/arch/x86/sysctl.c` and the monitor and vm_event files stay D0. PSR context switching (`psr.c`) runs only from the scheduler and does nothing while PSR is off, so it stays D0 as well.

Counts after the change (from `scope.tsv` and `chunks.tsv`):

| Tree | G / D0 / BOOT / NB files | Chunks G / D0 / BOOT |
|---|---|---|
| r44 | 389 / 97 / 128 / 407 (was 378 / 106 / 130 / 415) | 265 / 52 / 70 (was 256 / 59 / 72) |
| r43 | 389 / 89 / 125 / 347 (was 379 / 97 / 127 / 355) | 84 / 16 / 18 (was 82 / 16 / 20) |

The re-classed chunks are X44-0269, X44-0270, X44-0274, X44-0286, X44-0290, X44-0298, X44-0314, X44-0322, X44-0323, X43-0102 and X43-0103. X44-0314 is G only because of the two headers the header rule raised. Its other files (`bsearch.h`, `hypfs.h`, `vm_event.h`, `vpci.h`) are still D0.

## Other corrections in the same code

- `tools-selection.tsv`: `_libxl_save_msgs_callout.c` had the "IDL (de)serialisers" reason, and now has the save-helper reason. The libacpi sources and `dsdt_pvh.c` have the PVH ACPI reason instead of "generated code". `libxl_decision()` now owns every generated-file reason (`scripts/scope.py:203-210`).
- I split `scripts/chunks.py` into functions, so that `--reclass` reuses the file selection and the coverage check of the build mode. The output of the build mode is unchanged (see the refactor equivalence run above).

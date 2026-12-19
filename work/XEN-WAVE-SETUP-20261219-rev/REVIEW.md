VERDICT: changes

Independent offline review of the inputs and tools produced by `XEN-WAVE-SETUP-20261219` (`/srv/lanes/xenwave/` on aws2 and `/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/` on aws). All 12 top-level deliverables on aws2 and aws have identical SHA-256 hashes, and `trees/` has identical file counts (6,528) and spot-checked hashes on both hosts.

Hosts used (read-only on all setup files and hosts):
- aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): pytest suites, scratch tests, `xenidx.py` offline tests, scope/chunk recomputation, calibration verification.
- aws (boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): build artefact verification (`work/build-{r43,r44}`, `work/tools-{r43,r44}`), `xen.git` and `qubes-vmm-xen` tag/patch verification, remote `wave_status.py` check.
- perf3bm (boot_id `7824a2b8-eb42-41a8-83e8-a7c58072aefd`): read-only `rpm -q`, `rpm -qi`, `rpm -q --changelog`, `rpm -V`, and `/boot/xen-4.19.6.config` sha256.

---

## Blocking items (3)

1. **`xenidx.py:120` — `similar` excludes the queried function itself (fails Check 3).**
   - What happens: `cmd_similar()` calls `idx.rank(vec, first["tree"], args.k, exclude=(first["path"], first["function"], first["start"]))`, so `xenidx.py similar` never returns the queried function itself. Tested on 5 functions across `r44` and `r43` (1-window, 2-window, 3-window, and 90-window `x86_emulate`); none returned itself. Without `exclude`, all 5 return themselves at rank 1 (`1.0000` for single-window, `0.9233`–`0.9711` for multi-window).
   - Smallest fix (`xenidx.py:120`): change
     ```python
     print_hits(idx.rank(vec, first["tree"], args.k, exclude=(first["path"], first["function"], first["start"])))
     ```
     to
     ```python
     print_hits(idx.rank(vec, first["tree"], args.k))
     ```
     (and optionally drop the unused `exclude=None` argument from `Index.rank` at lines 80 and 86). Update `README.md` / `index/sanity.txt` example output accordingly.

2. **`wave_status.py:65-68` — `COLLECTOR` crashes on any broken symlink or vanishing temp file in a lane dir, and emits false `XW-NOSTATUS` when a fresh lane dir holds a file with an old mtime.**
   - What happens: inside `COLLECTOR`, line 66 runs `[os.stat(os.path.join(d, f)).st_mtime for f in os.listdir(d)]`.
     - If any single active finder lane dir contains a broken symlink or a scratch file removed between `os.listdir` and `os.stat`, the entire collector aborts with `FileNotFoundError` (exit 1, zero output for all 508 lanes; reproduced in `logs/check2_wave_status_run.log`, Edge 2).
     - Taking `min()` across child file mtimes causes any newly created lane dir containing a file copied with preserved timestamps (`cp -p`, `scp -p`, `tar xf`) to trigger an immediate false `XW-NOSTATUS` (reproduced in Edge 3).
   - Smallest fix (`wave_status.py:65-68`): remove the child-file `os.stat` comprehension and compute `started` from the directory itself (using `os.lstat(d).st_mtime` plus directory birth time `births[name]` when available):
     ```python
     times = [os.lstat(d).st_mtime]
     if name in births:
         times.append(births[name])
     ```
     This fixes both the crash/race and the old-mtime false positive while preserving compatibility with `os.utime`-aged directories in `tests/test_wave_status.py` (which sets `d`'s mtime to `now - age`). Add regression tests for a broken symlink and a fresh lane dir holding an old-mtime file.

3. **`ledger_check.py:93` — `PLACEHOLDERS` bypass allows `"todo"`, `"tbd"`, `"?"`, `"-"`, `"n/a"`, `"unknown"` in `callers` and `checks` on `unreachable` and `not-built` rows.**
   - What happens: the tool's docstring (`ledger_check.py:16-18`) and `README.md` allow only `"none"` for `callers` and `checks` when `verdict` is `unreachable` or `not-built`. Line 93 checks `if not value or (value.lower() in PLACEHOLDERS and not dead):`, which exempts every string in `PLACEHOLDERS` whenever `dead` is true. Confirmed in scratch tests `placeholder_todo_q_on_not_built` and `placeholder_tbd_dash_on_unreachable` (both exited 0).
   - Smallest fix (`ledger_check.py:93`): change
     ```python
     if not value or (value.lower() in PLACEHOLDERS and not dead):
     ```
     to
     ```python
     if not value or (value.lower() in PLACEHOLDERS and not (dead and value.lower() == "none")):
     ```
     Add a pytest case asserting `callers="todo"` or `checks="?"` fails on `not-built` and `unreachable` rows.

---

## Non-blocking items (can wait)

1. **`xenidx.py:94-103` (`Index.find` cannot address 142 same-file duplicate functions):** 142 `(tree, path, function)` triples appear at more than one start line in `index/records.tsv` (e.g. `#ifdef` variants such as `r44:tools/libs/light/libxl_json.c:libxl__object_to_json` at lines 1455 and 1489). Calling `similar` or `callees` with `tree:path:function` exits 1 and tells the caller to write `tree:path:function`, with no line-number disambiguation syntax. Fix: accept optional `tree:path:function:start` in `Index.find` (`xenidx.py:94-103`).
2. **`ledger_check.py:88` and `113-118` (defensive edge-case hardening):**
   - Line 88 permits `start > end` when both values stay within `LINE_SLACK = 3` of a function shorter than 6 lines (2,962 functions across the 508 chunks; reproduced in `swapped_start_gt_end_within_slack`). Fix: add `start > end or` to line 88.
   - Lines 113-118 greedily pick the nearest remaining `free` candidate for duplicate function names, so if two same-name definitions sit within 6 lines of each other (`abs(s1-s2) <= 6 and abs(e1-e2) <= 6`), submitting the first row twice passes and skips the second definition (reproduced in synthetic test `skip_close_ifdef_by_dup`). Verified across all 508 real chunks: 0 of the 83 same-name pairs are within 6 lines, so no current chunk can be bypassed this way. Fix: select `best` across all `candidates` (not only `free`) and report a `second row` error if `best in matched`.
3. **`wave_status.py:110-112, 139-174` (three minor edge cases):**
   - A stray directory matching `^XF(44|43|C)-\d4$` whose chunk ID does not exist in `chunks.tsv` (e.g. `XF44-9999`) prints `XW-GATE-FAIL XF44-9999 missing=-1 bad=0 extra=0` and still increments `finished`, which can prematurely trigger the final `XW-PROGRESS` (reproduced in `logs/check2_wave_status_run.log`, Edge 1). Fix: load the set of valid chunk IDs from `chunks.tsv` and ignore or flag unknown lanes without incrementing `finished`.
   - For the 13 zero-function chunks (`X44-0025`, `X44-0347`, `X44-0376..X44-0384`, `X43-0009`, `X43-0113`), a finished lane missing `LEDGER.tsv` entirely passes `gate()` because `ledger_text or ""` feeds an empty file to `ledger_check`. Fix: fail explicitly when `lane["ledger"] is None`, or document the exception.
   - Duplicate `lead_id` lines inside one `FINDINGS.md` increment the `leads=` total on each occurrence while reporting `XW-LEAD` once (`wave_status.py:157-161`).
4. **`scripts/scope.py:330` and `:412` (`scope.tsv` NB reachability notes and `tools-selection.tsv` completeness):**
   - `scripts/scope.py:412`: 8 `tools/` C files per tree (16 of 42 NB tools rows: `tools/libs/light/libxl_save_helper.c`, `libxl_test_fdevent.c`, `libxl_test_timedereg.c`, `test_common.c`, `test_fdderegrace.c`, `test_timedereg.c`, `tools/vchan/node.c`, `tools/vchan/node-select.c`) ARE actually compiled into `.o`/`.opic` objects in `work/tools-{r43,r44}` and appear in `build-tools-{r43,r44}.log`. Excluding them from review chunks is sound (they are test programs, vchan demo nodes, and the unused save/migration helper), but labeling them `"not compiled for Linux x86 with the package's configure options"` is factually inaccurate and they are missing from `tools-selection.tsv`.
   - `scripts/scope.py:330`: 9 `xen/arch/x86/mm/shadow/*.c` NB rows (5 in r44, 4 in r43) say `"not compiled: CONFIG_HVM is not set in the Qubes config"`, when `CONFIG_HVM=y` is set; the actual disabling option is `CONFIG_SHADOW_PAGING` in parent `xen/arch/x86/mm/Makefile` (`makefile_reason()` returns the first `$(CONFIG_*)` in the deepest Makefile without checking `xen/.config`).
5. **`scripts/scope_rules.py` minor class-boundary notes (all files remain in r44 chunks):**
   - `xen/arch/x86/cpu/mcheck/mce.h` is matched by the `mcheck/.* -> D0` rule (`scope_rules.py:106`), overriding header class-inheritance even though G-class `xen/arch/x86/msr.c:guest_rdmsr()` calls its inline `vmce_has_lmce()`. Likewise `xen/arch/x86/cpu/amd.c` (`amd_set_legacy_ssbd`) and `xen/arch/x86/cpu/common.c` (`ctxt_switch_levelling`) are `BOOT` even though `guest_wrmsr()` calls them. All three are still chunked in r44.
   - `xen/common/sysctl.c:do_sysctl` and `xen/arch/x86/platform_hypercall.c:do_platform_op` (and `compat_platform_op`) are `D0` (XSM_PRIV), though they execute one fixed-size `copy_from_guest` and interface-version check before the XSM gate. All four D0 hypercall files (`sysctl.c`, `platform_hypercall.c`, `hypfs.c`, `mce.c`) are still chunked in r44.
6. **Minor docs / calibration-ops / CLI notes:**
   - `SUMMARY.md` lists only the 9 font bitmap chunks (`X44-0376..X44-0384`) as 0-function chunks, omitting 4 other 0-function chunks (`X44-0025` `hypercall-defs.c`, `X44-0347` `xen.lds.S`, `X43-0009` `compat/xenoprof.c`, `X43-0113` `xen.lds.S`).
   - `xenidx.py:130` (`callers`) outputs `tree	caller path	caller	caller start	call line` (no `caller end` column; carries caller start line and call line) and does not validate unknown tree names. `xenidx.py:153` (`sanity`) samples only single-window functions (`parts == "1"`).
   - Calibration blindness operations: `calib/` itself has zero leaks, but `xsa-history.tsv` lists only 2 historical XSAs for `xen/arch/x86/hvm/viridian/viridian.c`, `trees/r44/` sits next to `calib/`, `XEN-WAVE-SETUP-20261219/out.jsonl` on aws2 names the picks, and `/root/xenwave-calib-answers.md` is mode `0644` owned by root (same UID as finder lanes). Calibration lane prompts must prohibit reading `trees/`, `xsa-history.tsv`, `/root/xenwave-calib-answers.md`, and the setup transcript (or run in a restricted staging dir).

---

## Per-check findings

### Check 1: `ledger_check.py` (log: `logs/check1_ledger_run.log`)
- **Existing pytest suite:** `tests/test_ledger_check.py` ran cleanly: **18/18 passed** in 0.15s.
- **Scratch tests (24 cases against synthetic chunk `X44-9901` and real chunks):**
  - Missing function: FAIL (`MISSING`, `missing=1`).
  - Duplicate row: FAIL (`EXTRA ... second row`, `extra=1`).
  - Extra function: FAIL (`EXTRA ... not a function`, `extra=1`).
  - Lines off by 3: PASS; start or end off by 4: FAIL (`BAD`).
  - Verdict outside `{clean, lead, unreachable, not-built}`: FAIL (`BAD`).
  - Empty `callers`, `untrusted inputs`, `checks`, or `reason`: all FAIL (`BAD`).
  - `"none"` inputs with empty or placeholder `reason`: FAIL (`BAD`); `"none"` inputs with a non-placeholder `reason` column: PASS (matches `test_ledger_check.py` and `README.md`). `"none"` in `checks` on `clean` verdict: FAIL (`BAD`).
  - Header row present or absent, `#` comment lines, CRLF line endings, and `|` pipes inside fields: all PASS.
  - Tabs inside a field: FAIL (`10 columns, expected 8`, `missing=1`, `bad=1`).
  - Missing ledger file: FAIL (`cannot read`, exit 1).
  - Empty ledger on 0-function chunk (`X43-0009`): PASS (`OK X43-0009 rows=0`).
  - **Defect (Blocking #3):** `callers="todo"`, `checks="?"` on `not-built` and `callers="tbd"`, `checks="-"` on `unreachable` PASSED (`rc=0`) due to `not dead` at line 93.
  - **Edge cases (Non-blocking #2):** `start > end` within slack passed on short function (`50-52` -> `52-50`); duplicating a row skipped a second same-name function 2 lines away in a synthetic chunk (`60-60` and `62-62`).
- **Can a ledger skipping a function pass on the real chunks?** Scanned all 508 `chunks/*.tsv` files (11,795 function rows): 0 functions named `"function"`, 0 containing `:` or starting with `#`, and across all 83 same-name pairs in the same chunk, **0 pairs** lie within 6 lines (`abs(s1-s2) <= 6 and abs(e1-e2) <= 6`). Therefore, **no ledger that skips a function can pass on any of the 508 current chunks.**

### Check 2: `wave_status.py` (log: `logs/check2_wave_status_run.log`)
- **Existing pytest suite:** `tests/test_wave_status.py` ran cleanly: **9/9 passed** in 0.25s.
- **Scratch Run 1 (27-chunk local lifecycle across `XF44-*`, `XF43-*`, `XFC-0001`, plus unrelated dir):**
  - Lane directory tree SHA-256 digest (paths, file bytes, mtime_ns, directory listings) was **identical before and after** every run (zero modifications to any lane dir).
  - Step 1 (25/27 finished, 2 gate failures, 3 valid leads incl. CRLF, 1 malformed lead, 1 lane >3h without STATUS): emitted exact `XW-GATE-FAIL`, `XW-LEAD` (without summary text), `XW-LEAD-MALFORMED`, `XW-NOSTATUS`, and `XW-PROGRESS finished=25/27 leads=3 gatefail=2`. Ignored `OTHER-LANE-20261219`.
  - Step 2 (no changes): printed **0 lines**.
  - Step 3 (changed gate counts on `XF43-0001`, new lead on `XF44-0001`, fixed `XFC-0001`, advanced `--now` by 3h so `XF44-0024` crossed 3h): printed only the 3 changed events (`XW-GATE-FAIL`, `XW-LEAD`, `XW-NOSTATUS`).
  - Step 4 (27/27 finished): printed `XW-PROGRESS finished=27/27 leads=4 gatefail=1`. Step 5 (unchanged): printed **0 lines**.
- **Scratch Run 2 (edge cases + live `--remote aws`):**
  - **Defect (Blocking #2):** A single broken symlink in a lane dir crashed the collector with `FileNotFoundError` (`wave_status.py:66`, exit 1); a brand-new lane dir holding a file copied with an old mtime immediately emitted a false `XW-NOSTATUS`.
  - **Non-blocking #3:** Unknown lane `XF44-9999` emitted `missing=-1` and incremented `finished`; 0-function chunk `XF44-0376` without `LEDGER.tsv` passed `gate()`.
  - Live `--remote aws` against production `R/` succeeded (`rc=0`, empty output); live `--remote aws` against a temporary fake lane dir on aws (cleaned up immediately after) succeeded in one ssh call, reported `XW-GATE-FAIL`, `XW-LEAD`, and `XW-NOSTATUS` on run 1, and printed nothing on run 2.

### Check 3: `xenidx.py` (log: `logs/check3_xenidx_run.log`)
- **Offline execution:** Ran `query` (r44 and r43), `similar`, `callers`, `callees`, and `sanity -n 10` inside `unshare -n` (isolated network namespace with no external routes/interfaces); every command exited `0` with empty stderr. `strace -f -e trace=connect,sendto,socket` confirmed zero `connect()`/`sendto()` calls (only one `socket(AF_INET6, ...)` capability probe during Python/library startup).
- **Commands and output columns:**
  - `query` (4.3–5.8s cold, ~0.16–0.22s warm after ~3.1s model load): outputs `rank, score, tree, path, function, start, end`.
  - `similar` (~0.5s): outputs `rank, score, tree, path, function, start, end` — **FAILS self-first requirement (Blocking #1)** because line 120 excludes the queried function. Without `exclude`, all 5 tested functions (1–90 windows) return themselves first.
  - `callers` (~0.4s): outputs `tree, caller path, caller, caller start, call line` (worked on `r44:map_domain_pirq` and `r43:map_domain_pirq`, returning 3 callers each). `callees` (~0.4s) returned 67 direct call sites for `map_domain_pirq`.
  - **Non-blocking #1:** 142 functions share `(tree, path, function)` across multiple start lines and cannot be queried with `similar` or `callees`.
- **Three sanity queries of point 7 (verified live on `r44`):**
  1. `"guest-controlled count used as an array index"`: top hits are guest copy/page-table/reserved-memory helpers (`clear_guest_pv`, `guest_l4e_get_gfn`, `dbg_rw_guest_mem`, `copy_from_guest_ll`, `__copy_from_guest_pv`, `get_reserved_device_memory`) — related guest-access code, with README honestly noting its limits on exact array-indexing concepts.
  2. `"reading the same guest memory twice"`: top hits are guest-memory read paths (`dbg_rw_guest_mem`, `gdbsx_guest_mem_io`, `guest_mem_bar_read`, `stdvga_mem_read`, `get_reserved_device_memory`, `hvm_map_guest_frame_rw`) — relevant.
  3. `"hypercall continuation with a guest-controlled counter"`: top hits are `hypercall_create_continuation`, `hypercall_xlat_continuation`, `hypercall_cancel_continuation`, `continue_hypercall_on_cpu`, `continue_hypercall_tasklet_handler`, `pv_hypercall`, `_pv_hypercall`, `hvm_hypercall`, `do_multicall` — directly on target.
  - Live `xenidx.py sanity -n 10 --seed 42`: **10/10** functions returned themselves first when queried by body.
- **Coverage vs `functions/` (per tree) & vector integrity:**
  - `index/records.tsv`: 20,218 window records referencing 12,570 unit-norm `float16` vectors (`shape=(12570, 1024)`, 0 NaN/Inf, norm `0.9998`–`1.0002`, all vector indices in `[0, 12569]`).
  - `r44`: **9,340/9,340** unique `(path, function, start, end)` tuples from all 614 `functions/r44/*.tsv` files present (10,126 window records; 0 missing, 0 extra).
  - `r43`: **9,292/9,292** unique tuples from all 603 `functions/r43/*.tsv` files present (10,092 window records; 0 missing, 0 extra).
  - 0 `NB` records and 0 calibration records in the index.

### Check 4: Scope and chunks (logs: `logs/check4_chunks_delta.log`, `logs/check4_handlers.log`, `logs/check4_handlers_detail.log`, `logs/check4_build_sample.log`, `logs/check4_nb_deep.log`)
- **Build artefact sampling (15 G/D0/BOOT + 10 NB):**
  - **15/15 in-scope samples confirmed compiled/used** against `aws:work/build-{r44,r43}`, `work/tools-{r44,r43}`, `xen-syms` DWARF/symbols, `.o.cmd` files, and build logs: 6 G (`xen/common/tasklet.c`, `xen/arch/x86/pv/emulate.c`, `xen/common/timer.c`, `xen/include/xen/iommu.h`, `tools/xenstored/talloc.c`, r43 `xen/arch/x86/indirect-thunk.S`), 4 D0 (`xen/drivers/acpi/pm-op.c`, `xen/arch/x86/cpu/mcheck/util.c`, `xen/lib/sha2-256.c`, r43 `tools/xenstored/lu_daemon.c`), 5 BOOT (`xen/arch/x86/genapic/delivery.c`, `xen/arch/x86/hvm/quirks.c`, `xen/common/libelf/libelf-dominfo.c`, r43 `xen/arch/x86/boot/wakeup.S` included by `head.S`, r43 `xen/arch/x86/include/asm/guest/hypervisor.h`).
  - **10 NB samples + exhaustive check of all 35 `lib.a` NB and 42 `tools/` NB rows:**
    - 9/10 initial NB hypervisor samples confirmed not compiled or not linked into `xen-syms` (verified all 35 `lib.a` NB files have `in_xen_syms_CU=False`; `memcpy` in `xen-syms` resolves to `xen/arch/x86/lib/memcpy.S:4` in r44 and `xen/arch/x86/string.c:19` in r43).
    - **Found inaccuracy (Non-blocking #4):** 1/10 initial NB samples (`tools/libs/light/libxl_test_fdevent.c`) and 16/42 total NB tools rows (8 files per tree) actually HAVE compiled `.o`/`.opic` files in `work/tools-{r43,r44}`; they are test/helper binaries excluded from the selected daemons/libs, not "not compiled". Also 9 `xen/arch/x86/mm/shadow/*.c` NB rows falsely cite `CONFIG_HVM` instead of `CONFIG_SHADOW_PAGING` (they really are uncompiled).
- **r44 handler G-class audit:**
  - **Hypercall handlers:** Extracted all 58 symbols from generated `work/build-r44/xen/include/xen/hypercall-defs.h` (40 `pv64`, 21 `hvm64`, 21 `hvm32`). All **49** guest-reachable handlers plus both active compat wrappers (`compat_multicall`, `compat_sched_op`) sit in **G**-class files. The only 4+1 non-G handlers are dom0-only `XSM_PRIV` hypercalls in **D0**-class files (`do_hypfs_op` in `xen/common/hypfs.c`, `do_mca` in `xen/arch/x86/cpu/mcheck/mce.c`, `do_platform_op`/`compat_platform_op` in `xen/arch/x86/{,x86_64/}platform_hypercall.c`, `do_sysctl` in `xen/common/sysctl.c`), all still in r44 scope and chunked.
  - **HVM portio/MMIO handlers (`register_portio_handler` / `register_mmio_handler`):** All 12 x86 files (16 call sites: `emul-i8254.c`, `hpet.c`, `hvm.c`, `intercept.c`, `io.c`, `ioreq.c`, `mmio.c`, `pmtimer.c`, `rtc.c`, `svm.c`, `vioapic.c`, `vlapic.c`, `vpic.c`, plus `stdvga.c`/`vmsi.c`) sit in **G**. The single non-G x86 registration is `xen/drivers/vpci/msix.c:795` (`D0`), verified unreachable under Qubes defaults (`xen/arch/x86/domain.c:775-793` enables `X86_EMU_VPCI` only for PVH dom0, not PV dom0 or HVM/PVH domU). 8 ARM files are `NB`.
  - **Guest MSR and CPUID handlers:** All guest MSR and CPUID handlers and callers (`guest_rdmsr`, `guest_wrmsr`, `guest_cpuid`, `hvm_msr_{read,write}_intercept`, `vmx_msr_*`, `svm_msr_*`, `guest_*msr_viridian`, `vmce_*msr`, `vpmu_do_*msr`, `guest_*msr_x2apic`, `pv_emulate_privileged_op`, `pv/emul-inv-op.c`, `x86_emulate/util-xen.c`) sit in **G**. (Minor helper caveat noted in Non-blocking #5 for `mce.h`, `amd.c`, `common.c`.)
- **Recomputed chunk coverage, sizes, and r43 delta rule:**
  - `scope.tsv` counts match `README.md` and `SUMMARY.md` exactly: r44 = 614 in-scope files (363,298 lines, 9,340 functions), r43 = 603 in-scope files (360,047 lines, 9,292 functions).
  - `chunks.tsv` (508 rows: 387 r44, 118 r43, 3 calib) matches `chunks/*.tsv` 1-to-1.
  - Independent recomputation from `functions/` and `chunks.tsv`: **9,340/9,340** r44 functions and **2,357/2,357** r43-delta functions sit in **exact count 1** chunk; **0 coverage errors**, **0 line gaps/overlaps**, **0 split functions**, **0 mixed-directory chunks**, **0 mixed-class chunks**, strictly monotonic priority ordering (`G01`..`G11`, `D0`, `BOOT`).
  - Chunk sizes: r44 min=20, median=1,020, max=1,498 except `X44-0078` (`x86_emulate()`, 7,166 lines alone, per brief); r43 min=15, median=926, max=1,498.
  - r43 delta rule independently recomputed across all 603 in-scope r43 files: **0 mismatches** (`105` chunked = 48 touched by release4.3 patches — identical between `patches.tsv` and `patch-lines.json` — plus 29 absent from r44, 4 outside r44 scope, 24 with >20% of r43 lines changed; `r43-delta.tsv` agrees 100%).

### Check 5: Trees and `perf3bm` comparison (log: `logs/check5_trees_run.log`)
- **Upstream tags & archives:** Verified on `aws:work/xen.git`:
  - `r43`: `RELEASE-4.19.6` (tag `a7652a8c0c`, commit `54ee7c511a`, tree `31b4cdfc86`, GPG `GOODSIG`), recomputed `git archive --format=tar --prefix=xen-4.19.6/` sha256 `f8ca0df0ff1b00892a0324bad0dcaa30b86ca34fca31c5f9298f1651a3195672` matches `manifest.json` and `README.md`.
  - `r44`: `RELEASE-4.22.0` (tag `96a1856b59`, commit `d45d5687f1`, tree `3b3f5d4b06`, GPG `GOODSIG`), recomputed archive sha256 `6e28f2072458ed371d2dff90e7d3e40fce4c9110e4da25d608b8e0668a000424` matches `manifest.json` and `README.md`.
- **Patch queues & 5-patch hunk spot checks:**
  - `r43`: `qubes-vmm-xen` `origin/release4.3` (`60777e871b5a`, 4.19.6-9) has 85 `*.patch` files; 84 are `PatchNNNN` in `xen.spec.in` (only `1020-xen-tools-qubes-vm.patch` is Arch-only in `archlinux/PKGBUILD.in:20`). All 84 applied in exact spec order, 84/84 sha256 match, `xen/.config` sha256 `ed824d23...2718` matches `config`. Spot-checked 5 patches (`Patch200`, `Patch510`, `Patch617`, `Patch1005`, `Patch1202`): all 5 reverse-applied cleanly (`patch -R --dry-run --fuzz=0`, rc=0) with 100% added lines present (`12/12`, `3/3`, `3/3`, `18/18`, `68/68`).
  - `r44`: `qubes-vmm-xen` `origin/main` (`9b0525df4bcc`, 4.22.0-1) has 65 `*.patch` files; 64 are `PatchNNNN` in `xen.spec.in` (`1020-Do-not-build-stuff-irrelevant-for-VM.patch` is Arch-only in `archlinux/PKGBUILD.in:20`). All 64 applied in exact spec order, 64/64 sha256 match, `xen/.config` sha256 matches `config`. Spot-checked 5 patches (`Patch200`, `Patch607`, `Patch623`, `Patch1009`, `Patch1202`): all 5 reverse-applied cleanly (rc=0) with 100% added lines present (`12/12`, `50/50`, `13/13`, `26/26`, `68/68`).
  - `trees/` on aws2 is read-only (`555`/`444`).
- **`perf3bm` comparison:** Verified read-only on `perf3bm`: installed package is `xen-hypervisor-4.19.6-7.fc41.x86_64` (built 04 Dec 2026 from `qubes-vmm-xen` `9a0e6ec`). `git diff --stat 9a0e6ec..60777e871b5a` confirms r43 adds exactly the 4 patches `0511-xsa537.patch`, `0512-xsa538.patch`, `0513-xsa552-4.19-1.patch`, and `0514-xsa552-4.19-2.patch` (plus `rel`, `xen.spec.in`, `archlinux/PKGBUILD.in`). `/boot/xen-4.19.6.config` on `perf3bm` and `work/build-r43/xen/.config` on `aws` share the exact sha256 `5eb3358c1dd6e52853274b727590c493ce4e0bc29176f1e46804daccb60b02fd` (`diff` rc=0). `rpm -V` shows only `.M.......` on `/boot/efi/EFI/qubes/xen-4.19.6.efi`. The setup lane's statement is completely accurate.

### Check 6: Calibration chunks (log: `logs/check6_calib_run.log`)
- **Leak audit (zero answer content copied anywhere):**
  - Inspected `calib/` and `functions/calib/` on both aws2 and aws: only the 3 C source copies (`calib/1/xen/arch/x86/irq.c`, `calib/2/xen/common/event_channel.c`, `calib/3/xen/arch/x86/hvm/viridian/viridian.c`), `calib/C-000{1,2,3}.tsv` (identical to `chunks/C-000{1,2,3}.tsv`), and `calib/chunks-calib.tsv`.
  - Zero hidden files, zero `.git`/`.orig`/`.rej`/`.patch` metadata, zero telling patterns (`XSA`, `CVE`, `calib`, `seeded`, `defect`, `revert`, `planted`) in any calib source file, zero `qubes_patches` markers (`-` on all 98 rows), zero seeded XSA IDs in `README.md`, `SUMMARY.md`, `NOTES.md`, `chunks.tsv`, `calib/*`, `scripts/*`, `logs/*`, or `meta/*`.
  - All 98 functions across `C-0001` (25), `C-0002` (41), and `C-0003` (32) align with the actual line numbers of the calib copies (including the 2 `HVM_REGISTER_SAVE_RESTORE` macro-expanded rows at lines 1131 and 1174 of `C-0003`), and synthetic valid ledgers pass `ledger_check.py` for all 3 chunks (`OK C-0001 rows=25`, `OK C-0002 rows=41`, `OK C-0003 rows=32`).
- **Seeded defect verification (performed in memory against `aws2:/root/xenwave-calib-answers.md` without copying any answer text):**
  - For all 3 chunks (`C-0001`, `C-0002`, `C-0003`), each copy is **byte-identical** (SHA-256 verified) to reverse-applying the single-file upstream fix commit of its seeded XSA to `trees/r44/<path>` at fuzz 0, confirming each defect is present in its `calib/<n>` copy, absent from `trees/r44`, inside the chunk line range, and enclosed in the single listed function matching the answers file.
  - Zero calibration files or records appear in the semantic index. (Operational blindness reminder recorded in Non-blocking #6.)

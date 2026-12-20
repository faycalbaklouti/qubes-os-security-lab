# Xen per-file review wave: inputs and tools

This directory holds everything a finder lane needs to review one chunk of the Xen hypervisor or of the dom0 Xen tools that read data a qube controls. It covers the two Xen trees Qubes OS ships. r44 is Xen 4.22.0 with the qubes-vmm-xen `main` queue, for Qubes OS 4.4. r43 is Xen 4.19.6 with the `release4.3` queue at rel 9, for Qubes OS 4.3. Every function of every in-scope file is in exactly one chunk, and `ledger_check.py` refuses a ledger that skips one.

The same files are on aws2 under `/srv/lanes/xenwave/` and on the lab host under `/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/`. Paths below are relative to either.

## What is where

| Path | What it is |
|---|---|
| `trees/r44/`, `trees/r43/` | The patched source trees, read only, exactly as the package builds them (see "The trees") |
| `scope.tsv` | One row per file: tree, path, lines, functions, class, reachability note, earlier review, Qubes patches touching it |
| `functions/<tree>/<path>.tsv` | Every function of an in-scope file: name, start, end, kind, built, Qubes patches, DWARF names |
| `chunks.tsv` | One row per chunk: id, tree, class, files and line ranges, functions, lines, priority |
| `chunks/<id>.tsv` | The functions of one chunk (the list `ledger_check.py` checks against) |
| `xsa-history.tsv` | For each in-scope file, the XSAs whose fixes touched it, with the fix commit |
| `r43-delta.tsv` | Why each r43 file is or is not chunked separately from r44 |
| `r43-diff-functions.tsv` | Functions of r43 files covered by the r44 chunks whose body differs from r44 (for verifiers) |
| `tools-selection.tsv` | Every source file the dom0 tools build compiled, and every tools directory, included or left out, with the reason |
| `earlier-reviews.tsv` | Every earlier lane record that names an in-scope file (file:line) |
| `calib/` | Calibration chunks C-0001 to C-0003 (see "Calibration chunks") |
| `ledger_check.py`, `wave_status.py`, `tests/` | The ledger gate, the progress monitor, and the pytest tests of both and of `xenidx.py` (`test-output.txt`) |
| `xenidx.py`, `index/`, `model/`, `venv/` | The semantic index and its command line; `venv/` is on aws2 only, and on the lab host `model` links to `work/models/` |
| `coverage-check.txt` | The check that every function is in exactly one chunk and every chunked file is covered line for line |
| `CHANGES.md`, `fixround/` | What changed after the tool review (20 Dec), with the checks and test runs that prove each change |
| `meta/` | Build facts: patch manifests, the files and objects each build used, DWARF and assembler function data |

## Counts

In-scope files (G, D0, BOOT) and the files left out (NB), from `scope.tsv`:

| Tree | Class | Hypervisor files | Lines | Functions | Tools files | Lines | Functions |
|---|---|---:|---:|---:|---:|---:|---:|
| r44 | G | 351 | 200,760 | 5,377 | 38 | 48,681 | 1,413 |
| r44 | D0 | 92 | 47,006 | 1,279 | 5 | 1,318 | 44 |
| r44 | BOOT | 128 | 65,533 | 1,227 | 0 | 0 | 0 |
| r44 | NB | 394 | 152,236 | 4,090 | 13 | 3,417 | 139 |
| r43 | G | 351 | 201,845 | 5,423 | 38 | 47,358 | 1,371 |
| r43 | D0 | 84 | 45,153 | 1,241 | 5 | 1,264 | 44 |
| r43 | BOOT | 125 | 64,427 | 1,213 | 0 | 0 | 0 |
| r43 | NB | 334 | 136,731 | 3,581 | 13 | 3,283 | 137 |

In scope, r44 has 614 files with 363,298 lines and 9,340 functions, and r43 has 603 files with 360,047 lines and 9,292 functions. The hypervisor counts include the headers whose inline functions the build uses: 162 in r44 and 154 in r43.

Chunks, from `chunks.tsv`:

| Tree | G | D0 | BOOT | Chunks | Functions | Lines |
|---|---:|---:|---:|---:|---:|---:|
| r44 (X44-0001 to X44-0387) | 265 | 52 | 70 | 387 | 9,340 | 363,298 |
| r43 delta (X43-0001 to X43-0118, 105 files) | 84 | 16 | 18 | 118 | 2,357 | 101,070 |
| calibration (C-0001 to C-0003) | 3 | 0 | 0 | 3 | 98 | 4,059 |

r44 G chunks by priority: G01 28, G02 63, G03 8, G04 8, G05 6, G06 32, G07 4, G08 31, G09 3, G10 36, G11 46.

The chunk ids have not changed since the chunks were first cut. After the tool review, 11 chunks changed class in place, because a guest reaches code in one of their files (`CHANGES.md`). They are X44-0269, X44-0270, X44-0274, X44-0286, X44-0290, X44-0298, X44-0314, X44-0322, X44-0323, X43-0102 and X43-0103. These G chunks keep ids that sit among the D0 and BOOT chunks.

## The trees

Both trees are the package source plus the package's patches, in the package's order:

| Tree | Source (signed tag, checked with qubes-vmm-xen's `xen.org-key.asc`) | `git archive --format=tar --prefix=xen-<v>/` sha256 | Patch queue | Patches applied |
|---|---|---|---|---|
| r44 | `RELEASE-4.22.0`, tag `96a1856b59`, commit `d45d5687f1`, tree `3b3f5d4b06` | `6e28f2072458ed371d2dff90e7d3e40fce4c9110e4da25d608b8e0668a000424` | qubes-vmm-xen `main` `9b0525df4bcc` (4.22.0-1) | 64 |
| r43 | `RELEASE-4.19.6`, tag `a7652a8c0c`, commit `54ee7c511a`, tree `31b4cdfc86` | `f8ca0df0ff1b00892a0324bad0dcaa30b86ca34fca31c5f9298f1651a3195672` | qubes-vmm-xen `release4.3` `60777e871b5a` (4.19.6-9) | 84 |

The patches are every `PatchNNNN` line of `xen.spec.in`, applied in spec order with `patch -p1 --fuzz=0` as `%autosetup -p1` does, and all of them applied. Each branch carries one more patch file (`1020-...`) that only the Arch Linux VM package uses, and `xen.spec` does not apply it. The hypervisor `config` of the package is in `xen/.config`. It is the same file on both branches, sha256 `ed824d2386558c677cf37725e78b37c9186e00f64f4e6effe1c501d1390e2718`. `meta/<tree>/patches.tsv` lists every patch with its sha256 and files, and `meta/<tree>/patch-lines.json` says which lines each patch added or changed.

The hypervisors were built in a Fedora 41 container with gcc 14.3.1-4.fc41 and binutils 2.43.1-14. That is the compiler `xl info` reports for the installed package. The build used the flag recipe of the spec and `make EFI_VENDOR=qubes prefix=/usr xen`, which gives the release hypervisor, not the debug one. The dom0 tools in scope were built with the `./configure` line and flags of the spec. The r43 build's `xen-4.19.6.config` is byte-identical to `/boot/xen-4.19.6.config` on the Qubes OS 4.3.2 host perf3bm.

perf3bm runs `xen-hypervisor-4.19.6-7.fc41`, built 4 Dec from qubes-vmm-xen `9a0e6ec`, not rel 9. r43 has the same sources plus four patches added in rel 8 and rel 9: `0511-xsa537.patch`, `0512-xsa538.patch`, `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch`.

## Classes and priorities

The `class` column of `scope.tsv` and `chunks.tsv`:

| Class | Meaning |
|---|---|
| G | An HVM or PVH qube, a PV stub domain or a driver domain with passthrough can reach it under Qubes defaults |
| D0 | Only dom0 or the toolstack reaches it, or only hardware events do (machine checks, the local APIC, the serial drivers) |
| BOOT | Boot, CPU and platform init, firmware tables (ACPI, EFI, DMI), dom0 kernel loading and decompression |
| NB | Not built for the Qubes x86 configuration, listed for the record with the reason |

Qubes defaults here: AppVMs are PVH. sys-net, sys-usb and the other HVM qubes run with a PV64 Linux stub domain. XSM is off, so the dummy policy in `xen/include/xsm/dummy.h` decides who may make each call. PV32 and shadow paging are off. An NB file is off because of a Kconfig option (the note names the first option on its Makefile path that the Qubes `xen/.config` does not meet), belongs to another architecture, or is an object in `lib.a` that nothing links. Tools files the build compiled but the wave leaves out (test and example programs, `libxl-save-helper`, unused libxl parts) are not NB: `tools-selection.tsv` gives their reason.

A file is G when a path a guest triggers runs its code on data or state the guest controls, even if the rest of the file is dom0 or boot code. Such paths are hypercalls, MSR and control register accesses, and emulated accesses. For example, `do_sysctl()` and `do_platform_op()` copy the caller's argument before their XSM check, and guest MSR writes reach helpers in `cpu/amd.c`, `cpu/common.c`, `cpu/mtrr/generic.c` and `cpu/mcheck/`. Some checks refuse a guest before they read any of its data, or return at once because Qubes never sets the feature up. Such a check leaves the code behind it in its own class, as for `do_hypfs_op()`, `do_mca()` and the monitor and vm_event checks. The note of each file says which case applies.

A header is in scope when the build used at least one of its inline functions (DWARF of `xen-syms` records it). Unless a rule names it, a header takes the highest class of the compile units that use its functions.

G chunks come first. The `priority` column gives the order, and the 11 re-classed chunks above keep their old ids. The order is G01 hypercall handlers, G02 HVM emulation, G03 PV emulation, G04 grant tables, G05 event channels, G06 memory ops, G07 ioreq and dm_op, G08 passthrough and IOMMU, G09 XSM, G10 other guest-reachable core code (locks, RCU, timers, scheduling, allocation, string helpers, console), G11 dom0 tools. D0 chunks follow, then BOOT.

r44 chunks cover every G, D0 and BOOT file. r43 chunks cover only the files r44 does not cover: files outside r44's scope, files whose diff against the r44 copy changes more than 20% of their lines, and every file a release4.3 Qubes patch touches (`r43-delta.tsv` gives the reason per file).

A chunk holds whole functions and at most about 1,500 lines. Small files of one directory share a chunk. The one function longer than that, `x86_emulate()` in r44 (`xen/arch/x86/x86_emulate/x86_emulate.c:1236-8401`, chunk X44-0078), has a chunk of its own, and the three font bitmap files are split by line count since they hold no functions. The ranges of a chunk cover the lines between functions too (comments, tables, static data), so read the whole range, not only the function bodies.

## The function lists

Columns of `functions/<tree>/<path>.tsv` and `chunks/<id>.tsv`:

- `start`, `end`: the definition's first and last line (universal-ctags 6.0 with end lines).
- `kind`: `function` (C), `asm` (a symbol of an assembly file, with the line range the assembler recorded for it), or `macro-expanded` (a function the compiler built from a macro used at that line; its body is in the macro definition).
- `built`: `yes` if the build compiled it (DWARF of `xen-syms` or of the tools binary, or the assembler's symbol table), `no` if it did not (an inactive `#if` branch, an unused static inline, a Kconfig option that is off), `unknown` for the 32-bit boot code (`xen/arch/x86/boot/cmdline.c` and `reloc.c`), which is built without debug information and linked into the image as a binary blob.
- `qubes_patches`: the qubes-vmm-xen patch numbers that added or changed lines of this function.
- `dwarf_names`: the name(s) the compiler used when they differ from the source name (for example the `guest_walk_tables` variants built per paging level).

## Writing LEDGER.tsv and running the gate

Each finder writes `LEDGER.tsv` with one tab-separated row per function of its chunk, in these eight columns:

```
function	start	end	callers	untrusted inputs	checks	verdict	reason
```

- `function` is the name from `chunks/<id>.tsv`. Write `path:function` when the chunk has two functions of that name in different files. When one file has two of them (`#ifdef` variants), write one row for each, with its own lines. A row matches the function of that name nearest to its lines. So a second row for the same function is `EXTRA`, and the other function is `MISSING`.
- `start` and `end` must be within 3 lines of the chunk list, and `start` must not be after `end`.
- `verdict` is one of `clean`, `lead`, `unreachable`, `not-built`. `not-built` is refused for a function the build compiled (`built=yes`).
- `callers`, `untrusted inputs`, `checks` and `reason` must not be empty. `none` is accepted for `untrusted inputs`, and for `callers` and `checks` only with the verdicts `unreachable` and `not-built`. Other placeholders (`todo`, `tbd`, `?`, `-`, `n/a`, `unknown`) are refused with every verdict.
- A header line starting with `function` and lines starting with `#` are skipped.

Run the gate before writing STATUS:

```
python3 /srv/lanes/xenwave/ledger_check.py X44-0001 LEDGER.tsv
```

It prints `MISSING`, `EXTRA` and `BAD` lines and ends with `OK <chunk> rows=<n>` (exit 0) or `FAIL <chunk> missing=<n> extra=<n> bad=<n>` (exit 1). `--base DIR` points it at another copy of this directory.

Each lead in `FINDINGS.md` starts with one line of this form, which the progress monitor reads:

```
## LEAD X44-0001-01 | xen/common/grant_table.c:3065 | one-line summary
```

## Semantic index (xenidx.py)

`xenidx.py` searches every in-scope function of both trees (the G, D0 and BOOT files) by meaning, by similarity and by direct call. It runs locally on aws2 with its own venv and needs no network. The calibration copies are not in the index.

```
X=/srv/lanes/xenwave
$X/venv/bin/python $X/xenidx.py query --tree r44 "guest-controlled count used as an array index" -k 20
$X/venv/bin/python $X/xenidx.py similar r44:xen/common/grant_table.c:gnttab_copy_one -k 20
$X/venv/bin/python $X/xenidx.py callers r44:map_domain_pirq
$X/venv/bin/python $X/xenidx.py callees r44:xen/arch/x86/irq.c:map_domain_pirq
```

Output is TSV with a header line: `rank, score, tree, path, function, start, end` for `query` and `similar`, and the caller or callee with the call line for `callers` and `callees`. Name a function as `tree:function`, or as `tree:path:function` when several files define the name. When one file defines it twice, add the start line: `tree:path:function:start`. That applies to 142 names, mostly `#ifdef` variants such as `r44:tools/libs/light/libxl_json.c:libxl__object_to_json:1455` and `:1489`. An ambiguous name lists its candidates in that form, and an unknown tree is refused. `similar` ranks every function of the tree against the named one, so the named function comes first. `callers` matches the callee by name only.

Model: `Qwen/Qwen3-Embedding-0.6B`, revision `97b0c614be4d77ee51c0cef4e5f07c00f9eb65b3`, Apache-2.0, run on the CPU in bfloat16 through `transformers` (no remote code). A query gets the model's instruction prefix ("Given a description of code behaviour, retrieve the C functions of the Xen hypervisor that implement it"); function texts are embedded without it. It was chosen over `jinaai/jina-embeddings-v2-base-code` (revision `516f4baf13dec4ddddda8631e019b5737c8bc250`, Apache-2.0) on a 1,500-function sample of r44: both returned each of 50 functions first for its own body, but for the plain-language queries jina mostly matched the words "count" and "read", while Qwen3 returned guest-memory access and buffer-offset code. Qwen3 also embedded faster on the lab host (269 s against 308 s for 1,679 texts). `index/model-comparison.txt` has both runs.

The index has one record per function of every G, D0 and BOOT file of both trees (20,218 records). The text embedded is `// <path>: <function>` and then the function's source lines, cut at 1,024 tokens. Functions longer than 120 lines are embedded as 100-line windows that overlap by 20 lines, and a function scores as its best window. A function with the same text in both trees shares one vector (12,570 vectors).

Calls come from a cscope database of each tree's in-scope C files and headers: every direct call or function-like macro use inside a function's line range (112,378 calls). Calls through function pointers (hypercall tables, `hvm_funcs`, ops structures, interrupt handlers) are not there, so `callers` misses callers reached that way. Functions cscope does not see as definitions (macro-generated and assembly functions, and r43's `xxh64_digest`, on which cscope crashes) have no callees.

`xenidx.py sanity` reruns the checks; `index/sanity.txt` has its output from aws2. When its own body is the query, each of 50 random r44 functions comes back first. The three plain-language queries return:

| Query | Top hits on the full index |
|---|---|
| guest-controlled count used as an array index | guest copy helpers (`copy_from_guest_ll`, `__copy_from_guest_pv`), page-table entry helpers, `get_reserved_device_memory`: related code, but "index" is too precise a concept for the model, so also grep for bounds checks and `array_index_nospec` |
| reading the same guest memory twice | guest-memory read paths: gdbsx, vPCI BAR reads, stdvga, `hvm_map_guest_frame_rw`, `get_reserved_device_memory` |
| hypercall continuation with a guest-controlled counter | `hypercall_create_continuation`, `hypercall_xlat_continuation`, `hypercall_cancel_continuation`, `continue_hypercall_on_cpu`, the PV and HVM hypercall entries, `do_multicall` |

On aws2 the model loads in about 3 s, then a query takes about 0.2 s. A whole `query` command takes about 4.4 s, and `similar`, `callers` and `callees` about 0.4 s each. The command uses 4 CPU threads; set `XENIDX_THREADS` to change that. On the shared 16-vCPU aws2, 16 threads made one query take 8.6 s instead of 0.07 s.

## Calibration chunks

C-0001 to C-0003 are copies of hypervisor files under `calib/<n>/`, each with its own function list (`functions/calib/<n>/`) and chunk list (`chunks/C-000n.tsv`). Review them like any other chunk, and review the copy under `calib/<n>/` on its own: do not compare it with `trees/`. Their lanes are XFC-0001 to XFC-0003.

## Progress monitor (wave_status.py)

For the orchestrator. Lane names follow the chunk ids: XF44-0001 reviews X44-0001, XF43-0001 reviews X43-0001, XFC-0001 reviews C-0001. Each lane writes LEDGER.tsv, FINDINGS.md, CHECKLIST.md, SUMMARY.md and STATUS in `R/<lane>/` on the lab host.

```
# on aws2, one ssh call to the lab host:
/srv/lanes/xenwave/venv/bin/python /srv/lanes/xenwave/wave_status.py --remote aws
# on the lab host itself:
python3 /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/wave_status.py
```

It prints only what changed since the previous run (state in `~/.cache/xenwave/wave-status.json`, `--state` to move it):

| Line | When |
|---|---|
| `XW-GATE-FAIL <lane> missing=<n> bad=<n> extra=<n>` | the lane has a STATUS and its ledger fails the gate (again when the counts change); a missing `LEDGER.tsv` counts as `bad=1`, also for the chunks without functions |
| `XW-LEAD <lane> <lead id> <path>:<line>` | a new lead id in `FINDINGS.md`; a lead id counts once per lane |
| `XW-LEAD-MALFORMED <lane> line=<n>` | a `## LEAD` line it cannot parse |
| `XW-NOSTATUS <lane>` | the lane dir was created more than 3 hours ago and has no STATUS |
| `XW-PROGRESS finished=<n>/<chunks> leads=<n> gatefail=<n>` | after every 25 newly finished lanes, and once when every chunk is finished |

The start of a lane is the birth time of its dir where the filesystem records one, else the mtime of the dir itself. It is never later than the first run that saw the lane. The files inside the dir play no part, so a copied file with an old mtime or a broken symlink changes nothing. A dir named like a lane whose chunk id is not in `chunks.tsv` is ignored and not counted. It writes nothing in any lane dir.

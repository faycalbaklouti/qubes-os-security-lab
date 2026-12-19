# XEN-WAVE-SETUP-20261219: summary

The per-file wave over Xen is ready for its tool review and the pilot. Both trees are assembled exactly as the packages build them, the scope comes from the builds themselves, and every one of the 9,340 r44 functions and of the 2,357 functions in r43's delta files sits in exactly one chunk (508 chunks in all, 0 coverage errors). The ledger gate and the progress monitor pass their tests, and the semantic index answers its sanity queries on aws2.

Deliverables are in `/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/` on aws and in `/srv/lanes/xenwave/` on aws2; `README.md` there explains each file for finders. Nothing was posted, pushed or queued.

## Counts

| Tree | In-scope files | Lines | Functions | G / D0 / BOOT files | NB files | Chunks (G / D0 / BOOT) |
|---|---:|---:|---:|---|---:|---|
| r44 | 614 | 363,298 | 9,340 | 378 / 106 / 130 | 415 | 387 (256 / 59 / 72) |
| r43 | 603 | 360,047 | 9,292 | 379 / 97 / 127 | 355 | 118 for 105 delta files (82 / 16 / 20) |
| calibration | 3 | 4,059 in chunks | 98 | 3 / 0 / 0 | - | 3 |

The in-scope files include 43 dom0 tools files per tree (38 G, 5 D0) and the headers whose inline functions the build uses (162 in r44, 154 in r43). `coverage-check.txt`: every r44 function (9,340) and every function of the 105 r43 delta files (2,357) is in exactly one chunk, and every chunked file is covered line for line, with 0 errors. 239 of the 647 in-scope paths have at least one XSA in `xsa-history.tsv`.

## Trees and the installed package

r44 is `RELEASE-4.22.0` (commit `d45d5687f1`) with the 64 patches of qubes-vmm-xen `main` `9b0525df4bcc` (4.22.0-1). r43 is `RELEASE-4.19.6` (commit `54ee7c511a`) with the 84 patches of `release4.3` `60777e871b5a` (4.19.6-9). Both tags carry a good Xen.org signature checked with the package's own key, every patch applied at fuzz 0, and the tag ids from xenbits (the package's source) match the GitLab mirror I cloned from. Archive sha256 values and per-patch hashes are in README.md and `meta/<tree>/`.

The brief counted 85 and 65 patches. Those are the `.patch` files in each branch; one file per branch (`1020-xen-tools-qubes-vm.patch`, `1020-Do-not-build-stuff-irrelevant-for-VM.patch`) belongs to the Arch Linux VM package and is not in `xen.spec`, so the dom0 package applies 84 and 64.

perf3bm does not run r43. It has `xen-hypervisor-4.19.6-7.fc41` (signed by the Qubes key, built 4 Dec from qubes-vmm-xen `9a0e6ec`); r43 is rel 9, which adds `0511-xsa537.patch`, `0512-xsa538.patch`, `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch` and changes nothing else in the sources. The configuration matches exactly: the r43 build's `xen-4.19.6.config` and perf3bm's `/boot/xen-4.19.6.config` have the same sha256 (`5eb3358c1dd6...02fd`). `rpm -V xen-hypervisor` on perf3bm reports only a mode change on the EFI binary. Read-only commands only; no lock was taken.

## Decisions

- Source: the signed `RELEASE-<version>` tag exported with `git archive`, as `.qubesbuilder` fetches it (the spec's tarball URL is not what the builder uses). The recorded sha256 is that of the uncompressed archive with the `xen-<version>/` prefix; the git tree id identifies the content independently of compression.
- Builds: a Fedora 41 container with the package's exact compiler (gcc 14.3.1-4.fc41), the spec's CFLAGS recipe including the main branch's `-mtune` removal (without it the 4.22 boot code fails its size check, which is why the spec strips it), `make EFI_VENDOR=qubes prefix=/usr xen`. Only the release hypervisor counts for scope; the spec's second, debug build is not what Qubes boots.
- Scope from the build: sources are what the kbuild `.cmd` files record as compiled and DWARF of `xen-syms` shows as linked; included `.c`/`.S` files count; `lib.a` members whose symbols are not in the image are NB; the 32-bit boot code (`cmdline.c`, `reloc.c`, built as `head-bin-objs` in 4.19 and as `.32.o` objects in 4.22, then linked into the image as a blob) is in scope with `built=unknown` because it has no debug info; the EFI sources are the `xen/common/efi/` files the build symlinks. Headers count when DWARF records at least one of their functions as defined in some unit.
- Classes: a first-match rule table (`scripts/scope_rules.py` on aws, a note per rule) plus usage for headers (a header takes the highest class among the units that use its inline functions). D0 also holds runtime code only hardware events reach (MCE, LAPIC, serial drivers). vPCI is D0 (only a PVH dom0 uses it; Qubes dom0 is PV). vm_event and monitor code is D0 (dom0 introspection sets it up, Qubes does not).
- Priority: the brief's order, with one group added after XSM and before the tools, G10 "other guest-reachable core code" (locks, RCU, timers, credit/credit2, allocators, string helpers, console), which fits none of the named groups.
- dom0 tools: every file compiled into C xenstored, xenconsoled, the xenconsole client, vchan-socket-proxy and libxenvchan; from libxl, the 20 files that read xenstore, register watches or receive QMP/JSON, minus device types and features Qubes never configures (PV USB, vkb, 9pfs, pvcalls, vdispl, vsnd, vtpm, virtio, save/migration, COLO, Remus). `tools-selection.tsv` gives the reason for every file and directory, included or not. xenstored `control.c`, `lu.c`, `lu_daemon.c` and xenconsoled `main.c`, `utils.c` are D0.
- r43 delta: "absent from r44" means not in r44's scope (a file that exists in r44 but is not built there still needs an r43 chunk). The changed share is measured on the r43 file's own lines (lines without an identical counterpart in the r44 copy). Every file a release4.3 patch touches is chunked, even when the same patch is in main.
- Functions: universal-ctags end lines, merged with DWARF by name first and by line containment second (so macro-renamed variants such as the per-level `guest_walk_tables` count as built); the definitions ctags misses (`char *(strstr)(...)` style, 9 in r44 and 12 in r43) are recovered by brace matching, and 135 per tree that a macro generates are listed as `macro-expanded` at the macro's line. Assembly functions are the assembler's own symbols with the line range of their code, attributed to the included file when the code comes from one (for example `trampoline.S` inside `head.S`).
- Chunks: whole functions, at most about 1,500 lines, same-directory packing for small files; `x86_emulate()` (7,166 lines) is one chunk, as the brief allows; the three font bitmap files (no functions) are split by line count.
- Earlier review: every lane record under `completion-20261212/` (Markdown, JSON, TSV and text files up to 2 MB, three levels deep, except this lane, the GitHub snapshot and the judge queue; 15,548 files) that names an in-scope path. `scope.tsv` cites up to four per file, ENTRY-XEN-20261217 INVENTORY rows first, and `earlier-reviews.tsv` has all of them (3,674 rows; 1,052 of the 1,217 in-scope file rows have at least one).
- XSA history: `xsa.git` answers at none of four published locations, so the history comes from commit messages naming XSA-NNN on every upstream branch (with renames carried forward through staging) and from the XSA patch files of both qubes-vmm-xen queues. Each XSA shows its first staging commit and how many other commits (backports) name it.
- Calibration: three single-file fixes from different subsystems (IRQ/passthrough, HVM viridian, event channels), each reverse-applied to the r44 copy at fuzz 0; the chunk is the function-aware range around the defect. The copies were made by an inline script that is not stored anywhere, and the answers are only in `aws2:/root/xenwave-calib-answers.md`.

## Left out, and why

- The debug hypervisor (`CONFIG_DEBUG`, `FRAME_POINTER`, `TRACEBUFFER`): the spec builds it second, but Qubes boots the release build.
- Headers the build includes without using any of their function bodies (types, macros, prototypes): no functions to review; finders open them as context. Macro bodies such as `copy_from_guest()` are not functions in the lists, so finders must read them where a function uses them.
- Generated files (compat headers, `hypercall-defs.h`, `asm-offsets.h`, `built-in-32.S`, `config_data.S`): derived mechanically from in-scope sources (`hypercall-defs.c` itself is in scope); `meta/<tree>/generated.txt` lists them.
- r43 files under the 20% threshold and untouched by a release4.3 patch (498 of 603): the r44 chunks cover them. Their changed functions are not reviewed separately; `r43-diff-functions.tsv` lists the 1,094 functions whose bodies differ from r44, for verifiers to check per lead. The 105 chunked r43 files are 48 touched by release4.3 patches, 29 absent from r44, 24 changed by more than 20% and 4 outside r44's scope.
- Dom0 tools outside the selection: OCaml xenstored (not built), firmware (runs in the guest), xl, helpers, hotplug scripts, the Python bindings (qmemman's parsing of guest-written values is in qubes-core-admin), pygrub (disabled), 9pfsd, kdd, the client libraries (libxenstore, libxenctrl, libxenguest and the thin wrappers) and the unused libxl device types; `tools-selection.tsv` gives each reason. Qubes' own dom0 daemons (qrexec, qubesdb, the GUI daemon) and QEMU in the stub domain are outside this Xen wave.
- Calls through function pointers are not in the call graph (cscope sees direct calls only), and r43's `xxh64_digest` has no calls because cscope 15.9 crashes on that query even in a fresh process.

## For the tool review and the pilot

- The review lane (another model family) should cover `ledger_check.py`, `wave_status.py` and `xenidx.py` with their tests, and the scope and chunk scripts (`scripts/scope_rules.py`, `scope.py`, `chunks.py` on aws), whose output `coverage-check.txt` checks.
- Calibration blindness: a diff of `calib/<n>/<path>` against `trees/r44/<path>` shows the seeded change at once, so the calibration brief must forbid comparing with `trees/` (or give those lanes no trees). `xsa-history.tsv` lists the seeded XSAs among the many that touched the same files. This lane's own transcript (`/srv/lanes/XEN-WAVE-SETUP-20261219/out.jsonl` on aws2) names the picks, so finder lanes must not read it. The index does not contain the calibration copies.
- X44-0078 is `x86_emulate()` alone, 7,166 lines; it may need a longer session than the other chunks. X44-0376 to X44-0384 are the font bitmaps: data only, no functions, an empty ledger passes.
- `macro-expanded` rows point at the line that invokes a macro; the body is in the macro's definition, which the finder has to open. 634 r44 functions have `built=no`; finders can give them `not-built`, which the gate refuses only for `built=yes`.
- The progress monitor's wording for "none left waiting": it prints `XW-PROGRESS` once when every chunk in `chunks.tsv` has a finished lane. Lanes still running without STATUS get `XW-NOSTATUS` after 3 hours.

## Models used

| Step | Model |
|---|---|
| Tree assembly, both builds, scope rules and classification, function lists, chunks, coverage check, XSA history | anthropic/claude-opus-5-5 |
| Calibration picks, the calibration copies and the answers file | anthropic/claude-opus-5-5 |
| `ledger_check.py`, `wave_status.py` and their tests | anthropic/claude-opus-5-5 |
| `xenidx.py`, the index build scripts and the model comparison | anthropic/claude-opus-5-5 |
| README.md, SUMMARY.md, NOTES.md | anthropic/claude-opus-5-5 |
| Function embeddings (a tool, not an author) | Qwen/Qwen3-Embedding-0.6B; jinaai/jina-embeddings-v2-base-code in the comparison only |

From the transcripts: all 785 assistant messages of this attempt (`/srv/lanes/XEN-WAVE-SETUP-20261219/out.jsonl`, counted before STATUS) and all 17 of attempt 1 came from `claude-opus-5-5` through the `anthropic` provider. No refusal fallback answered any turn, and no other model family has reviewed this work yet; the plan's review lane (Gemini 4 Neon) does that next.

style-check (`--kind issue`) on README.md and SUMMARY.md: its FAIL lines are only the rules for public posts, in four categories: the disclosure sentence, the title tag, internal names (hosts, lane ids, paths, process words) and model names. They do not apply to these internal wave documents, whose job is to name hosts, paths and the models used, and nothing here is posted. The bold-label list it flagged in README.md is now a table. The remaining WARN lines are 34 in README.md (10 long sentences or semicolons, 7 stacked parentheses, 15 identifier-dense sentences, 2 possessives) and 70 in SUMMARY.md (38, 12, 16 and 3 of the same, and 1 other); most are table cells, commands and file lists that the reader needs verbatim, and I split the long sentences where splitting helped.

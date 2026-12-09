# Round-3 independent re-verification — `PC` / `RIP` / `EIP` proof suite

- **Reviewer:** direct Anthropic `claude-opus-5-5`. This does not replace the required `claude-fable-5-2` review.
- **Date:** 2026-12-09 UTC
- **Target (read-only):** `/srv/qubes-lab/runs/pc-control-20261209/tracker-wt`. The `git status` hash and a SHA-256 over `reproducers/pc-control-proofs/`, `verification/pc-control-proofs/` and `traces/45-*` were identical before and after my runs.
- **Scope:** every Round-2 item (`B1`–`B6`, `T1`–`T9`, `D1`–`D10`), plus checks for problems the Round-3 edits introduced.

## Verdict: **`NEEDS-CHANGES`** (four small, wording-only fixes left)

Most of Round 2 is fixed:
- The tool bugs `T1`, `T2`, `T4`, `T6`, `T8` and `T9` are fixed; I re-ran my exploit probes against them.
- The logs, Trace 45 and `SHA256SUMS.txt` were regenerated and agree with each other.
- The top-level summaries are now honest: `README.md`, the ledger, the folder READMEs, `00a`, `00c`, `01-HIGH`, `WORKAROUNDS.md` §18.9 and the reproducers README.

What remains is consistency. Some published proof documents and verdict JSONs still contradict the corrected summaries. One Round-3 edit added a new false statement (Proof 07), and another mislabels findings that were never analysed (`R3`). All four remaining fixes (`R1`–`R4`) are text or JSON edits; no tool change is needed.

## 0. What I ran (on `aws`, scratch `/tmp/pc_rev_opus3_*`, since removed)

| Check | Result |
|---|---|
| `selftest_pc_guard.c` (10 cases) | **10/10** under gcc and clang at `-O2` and `-O0`, gcc with ASan+UBSan, gcc with UBSan, and clang with ASan+UBSan plus `-fno-sanitize=function`. Without that flag, clang UBSan still fails case 5; this is expected, and is why the flag is needed. |
| `run_all_pc_proofs.py --require-lab`, run directly from `tracker-wt` | **21/21 PASS** (192.44 s). The calibration now runs native **and** ASan+UBSan builds for both compilers. |
| Clean clone (`unshare -m`, empty `tmpfs` over `/srv/qubes-lab`, run as unprivileged `ubuntu`) | **21/21 PASS** (150.15 s) |
| `SHA256SUMS.txt` | **68/68 OK** |
| Secret / lab-host scan: `secret_scan.py` patterns + lab IPv4 range + lab SSH key name, over all 668 modified or untracked files | **0 hits.** `D9` is fixed: the Gemini Round-1 review now shows `<redacted-lab-ip>` and `<redacted-ssh-key-name>`. |
| Trace 45 `.cast` | 136 events and 413.6 s in total. The gaps between lines match each lane's reported run time, and the text matches the `.txt` line for line. It now carries real run timing, not evenly spaced replay timing. |

## 1. Item-by-item status

| Item | Status | Evidence (re-checked today) |
|---|---|---|
| **B1** XSA-543 as a third pre-fix case | **PARTIAL** | Fixed in `README.md:83`, the reproducers README, the ledger `Class D` row, `advisories/README.md`, the folder-01 README and `00c:13`. Still contradicted elsewhere, see `R1`: `verdicts/lane-04` keeps `"verdict": "ZERO_RING_MINUS1_OR_QUBES_R43_CROSS_BOUNDARY_PC_CONTROL…"` (l.95), `qubes_r43_cross_boundary_pc_controlled_pre_fix: 0` (l.98), `pc_controlled_pre_fix: 0` (l.104), and the `00c` entry `"pc_control_class": "Class C …"` (l.128). Its top-level `pc_control_class` now says `Class D`, so the file contradicts itself. `proofs/lane-04:5,8` still says "ZERO Ring -1 Hypervisor `RIP` Control … Pre-Fix" and "`11327-01` … Class C … never controls Xen Ring -1 `RIP`". |
| **B2** "Xen `RIP` never controlled" | **PARTIAL** | Fixed everywhere I listed in Round 2: `README.md:82`, `advisories/README.md:14`, folder-01 README, `00a` `PC` section, ledger, and Proof 02 title / §1 / table total. The same claim survives in places I had not listed: `proofs/lane-17e:8` heading "M6b … (`#11327-01` … `#11325`): **ZERO Ring -1 Hypervisor `RIP` Control Pre/Post-Fix**"; `verdicts/lane-17e:76` and `verdicts/lane-02:17` `ring_minus_1_xen_hypervisor_rip_controlled_pre_fix: 0`; the `verdicts/lane-02` token `…ZERO_HYPERVISOR_RIP…`; the summary-table row of `proofs/lane-02` ("`PC_CONTROLLED = 0` (pre-fix and post-fix)"); and the lane-04 JSON summary ("never controls"). |
| **B3** no SMEP in PV dom0, frontend-chosen queue bound | **MOSTLY FIXED** | All user-facing text is fixed (README, folder-01, `01-HIGH:135`, ledger M4b, Proof 17b §1.3, verdict 17b), and the classifier was renamed. Leftovers, see `R4`: the lane-17b harness still **prints `smep_blocked=1`** (published `logs/lane-17-…-slub-callbacks.log` lines 8 and 24); the subtest is still labelled `m4b_smep_upper32_wrap`; "SMEP #PF!" comments remain at `test_pc_obscure_slub_callbacks.c:593-602`; and `run_all_pc_proofs.py:21` still says "SMEP upper-word wrap". |
| **B4** stale logs, proofs and verdicts | **PARTIAL** | The logs (11:17–11:21) and Trace 45 (11:24) postdate every tool change (last one 11:05), and no log line uses the old field meaning. But (see `R2`):<br>(a) The verdict JSONs of lanes 04, 05, 06, 07, 08, 12, 15 and 17c say `"pc_in_rx_text_pre_fix": 1`, while their regenerated logs contain **92** pre-fix lines with no telemetry (`exit≠0 sig=0 pc=0x0 pc_in_rx_text=0`).<br>(b) `proofs/lane-09:92,94,108` and `proofs/lane-15:64` still embed old-format lines; the current lane-15 log prints `pc_in_rx_text=0` for that case.<br>(c) **New error:** `proofs/lane-07:11` says the native pre-fix run "all 16 cases report `pc_in_rx_text = 1`". The regenerated log shows **5 of 16** with `pc_in_rx_text=0` (the harness exits itself with `exit=1`/`5` and leaves no telemetry) and 3 of 16 exiting 0, for both gcc and clang. |
| **B5** Trace 33 citation | **FIXED** | Now "`PROBE_MAPPED = 0` (live, Trace 33) and `PC_CONTROLLED = 0` (standalone model)" in `README.md:82`, the reproducers README, the ledger and `00a`. |
| **B6** coverage scoping and QWT F3 | **PARTIAL** | "Analyzed findings" scoping is in place, and F3 is now modelled (`harness_qwt_log_f3.c`). **New mislabel** (see `R3`): QWT `F4`–`F7`, `F9` and `PV-F5`..`F8` are called "non-memory-corruption … logic/ACL/installer hardening" at `README.md:84`, advisory `40:41`, `proofs/lane-12:115` and reproducers `README.md:13`. Advisory 40's own text describes them as NUL-termination fixes (F4, F7), keycode bounds (F5), message-size checks (F6), full-buffer pipe reads (F9), unpulled OOB-write, Ring-0 UAF and buffer-overrun fixes (PV-F7) and xenvif RX/TX bounds (PV-F8). Only PV-F5 (WMI SDDL), and arguably PV-F6, are not memory items. |
| **T1** ELF-header fast path | **FIXED** | A hijack to `__executable_start+0x40` / `+0x300` now reports `pc_in_rx_text=0 PC_CONTROLLED=1` (gcc and clang). Self-test case 10 added. |
| **T2** clang `-fsanitize=function` | **FIXED, one leftover** | With `-fno-sanitize=function`: wild call reports `PC_CONTROLLED=1`, typed poisoned callback reports `canary_hits=1`. Lanes add the flag automatically, except lane-15's clang ASan+UBSan build (the log shows it is missing). That lane's gcc native run covers it (`N2`). |
| **T3** no-telemetry reported as "not controlled" | **PARTIAL (acceptable)** | `pc_unknown` is now computed and documented. It is not printed, and no lane checks it; the header comment claiming "printing `msg_valid=%d` explicitly" is false (`N3`). |
| **T4** `.o`/`.ko` RIP-relative calls | **FIXED** | `ET_REL` files now use empty section ranges. A writable-global call and tail-jump in a `.o` give `--assert-zero-indirect-calls` rc=1. |
| **T5** stripped `ff e0` treated as CRT | **PARTIAL (documented)** | The 0x250-byte window still treats the user function `hop()`'s `jmp *%rax` (offset 0x13e) as CRT in a small stripped binary. Documented: "whole-binary checks should run on unstripped binaries". |
| **T6** missing `--fn` ignored | **FIXED** | Now rc=2; `--allow-missing` is documented. Lane-02 checks the count (11/12). Lane-03 allows 1 inlined helper (`xenvif_select_queue_hash`), and its real `.ko` matches 24/24. |
| **T7** switch base redefinition | **PARTIAL (documented)** | An overwrite in straight-line code is rejected. An overwrite followed by `jmp 1f` to the dispatch block is still accepted as a `.rodata` switch (asm probe). Documented as "straight-line basic block only". |
| **T8** AST blind spots | **FIXED (documented limits)** | 12 of my 14 probes are now flagged, and the benign file stays clean. Still missed: `os.spawnlp("sh","-c",…)` and `**kw` passed via a named dict; the README documents the general limit. |
| **T9** per-TU static state | **FIXED** | Weak globals: a canary planted in another translation unit now gives `canary_hits=1` (gcc and clang). |
| **D1** "6 cases" | **FIXED** | Now 10/10 everywhere. |
| **D2** timings | **FIXED** | 249.71 s / 157.55 s match across Trace 45, the `.cast`, `traces/README.md` and the JSON files. |
| **D3** generated `.cast` | **RESOLVED** | The `.cast` now carries real run timing. Optionally add a one-line note to `traces/README.md` saying so. |
| **D4** absolute wording | **FIXED at listed spots** | Ledger, 17a, 17b, 02 and README are clean. Leftovers in unlisted proofs: `lane-01:17` ("guarantees … zero `PC` control"), `lane-05:5`, `lane-08:13` ("…Is Impossible"), `lane-08:98` ("PROVEN"), `lane-17e:26-33,140` (`N6`). |
| **D5** evidence tier and plain English | **FIXED** | Done in `README.md:78`, the ledger and the reproducers README. |
| **D6** §18.9 heading, non-root | **FIXED** | |
| **D7** QWT mock wording, lane-07 | **FIXED, see B4(c)** | Mock and "no live Windows qube" are stated everywhere. Lane-07 now has native pre-fix runs, but its proof text misdescribes them. |
| **D8** M3 scoping | **FIXED, one nit** | "Signed RPM vs lab-built" is now distinguished. The "shipped FC41 RPM `qubesdb-daemon` 4.3.4 … verified" claim has no recorded artifact in lane-17a or Trace 45 (`N8`). |
| **D9** lab host leak | **FIXED** | 0 hits (see §0). |
| **D10** exact Trace 45 commands | **FIXED** | Parts 2 and 3 show `sudo -n unshare -m … runuser -u ubuntu …` verbatim. |

## 2. Required before sign-off (text and JSON only)

- **R1 — B1/B2 consistency.** Edit `verdicts/lane-04` (l.95, 98, 104, 118, 128 and the `00c` summary), `proofs/lane-04:5,8`, `proofs/lane-17e:8`, `verdicts/lane-17e:76`, `verdicts/lane-02:16-17` and the summary-table row of `proofs/lane-02`. They must say what the summaries now say: `00c`/XSA-543 is a modelled `Class D` case, and for `#11325` and `#11327-01` "hypervisor `RIP` control was not demonstrated; reuse of the freed page by Xen itself was not tested". Use a null value or an explicit "not demonstrated" field instead of `0`.
- **R2 — B4 residue.** Regenerate the eight verdict JSONs listed in B4(a), or change `pc_in_rx_text_pre_fix` to reflect the no-telemetry runs. Refresh the embedded excerpts in `proofs/lane-09` and `proofs/lane-15`. Correct `proofs/lane-07:11`: natively, 11/16 report `pc_in_rx_text=1`, while 5/16 exit without telemetry and 3/16 exit 0.
- **R3 — B6 mislabel.** In the four places listed under B6, replace "non-memory-corruption … logic/ACL/installer hardening" with: "not analysed by any lane; several are memory-safety fixes (F4/F7 NUL termination, F5 keycode bounds, F6 message size, F9 pipe reads, PV-F7 unpulled OOB-write/UAF/overrun fixes, PV-F8 xenvif bounds); PV-F5 is an ACL item".
- **R4 — B3 leftovers.** Rename the `smep_blocked=1` output token and the `m4b_smep_upper32_wrap` label. Fix the "SMEP #PF!" comments and the `run_all_pc_proofs.py:21` docstring. Re-run lane-17b and update its log and `SHA256SUMS.txt`.

## 3. Non-blocking notes

- **N1 (new regression).** `run_all_pc_proofs.py` line 1 is `import re`, placed *before* the shebang.
  - Running `./run_all_pc_proofs.py` directly is handled by `/bin/sh`, which prints "import: not found". On hosts with ImageMagick installed, `import` is its screen-grab tool.
  - The module docstring is also lost.
  - The documented `python3 -B …` command is unaffected. Fix: move `import re` below the docstring.
- **N2.** Lane-15's clang ASan+UBSan build lacks `-fno-sanitize=function`, although the README says every clang-UBSan lane passes it.
- **N3.** `pc_unknown` is neither printed nor checked by any lane, and the `pc_guard.h` header comment claims it is printed.
- **N6.** The leftover absolute wording listed under D4.
- **N7.** The ledger's `Class D` row cites `test_pc_obscure_dma_iommu_emul.c`; the real file is `test_pc_obscure_dma_xen_emul.c`.
- **N8.** For the M3 claim about the RPM `qubesdb-daemon` 4.3.4:
  - Add that binary to lane-17a's ELF matrix.
  - Note that the repository's own Fable pre-push review found `qubes-db-4.3.4` only in R4.3 `current-testing`.
- **N9.** `README.md:84` and the folder-02 README state the UCRT `%n` containment of F3 as fact. It is a Linux model of a documented Windows default and assumes QWT links the UCRT `printf`. Say "modelled; not run on Windows".

## 4. What holds up

- **Calibration:** gcc and clang pass the native and sanitizer self-tests.
- **Full suite:** 21/21 lanes pass in lab mode and in clean-clone mode.
- **Fixed tools:** T1, T2, T4, T6 and T9 hold against my adversarial probes.
- **Integrity:** checksums are consistent, and no secrets, lab IPs or host names appear in the 668 changed files.
- **Honest headline claims:** the user-facing text now states the evidence tier and scopes coverage to the analysed findings. It lists the three pre-fix `Class D` cases with the right caveats: lab-assisted for `00a`, modelled and backed by QSB-126 for `00c`, and a mock with no Windows run for advisory 40. It also no longer relies on SMEP for PV dom0.

## 5. Cleanup

All scratch files were under `/tmp/pc_rev_opus3_*` on `aws` and have been removed. Nothing under `tracker-wt` was modified. This report contains no PEM key headers and no lab IPv4 addresses.

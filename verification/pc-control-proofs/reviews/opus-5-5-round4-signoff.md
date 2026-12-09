# Round-4 focused re-verification (`R1`–`R4`, `N1`–`N9`) — `PC` / `RIP` / `EIP` proof suite

- **Reviewer:** direct Anthropic `claude-opus-5-5`. This does not replace the `claude-fable-5-2` review.
- **Date:** 2026-12-09 UTC
- **Target (read-only):** `/srv/qubes-lab/runs/pc-control-20261209/tracker-wt`. The `git status` hash and a SHA-256 over the suite, ledger and Trace 45 were identical before and after my runs.

## Verdict: **`NEEDS-CHANGES` — two leftovers, both quick edits; everything else passes**

Of the 13 items, 11 are fixed or acceptably resolved. `R2` and `R4` each still have one leftover:

1. **R2 leftover (evidence integrity):** three "console output" lines in Proof 09 match no real run. Details in §2.
2. **R4 leftover (cosmetic):** the `run_all_pc_proofs.py` docstring still says "SMEP upper-word wrap".

Once both are fixed I would sign `PASS`; no re-run of the suite is needed beyond refreshing the Proof 09 excerpt.

## 0. What I ran (on `aws`, scratch `/tmp/pc_rev_opus4_*`, since removed)

| Check | Result |
|---|---|
| `run_all_pc_proofs.py --require-lab`, directly from `tracker-wt` | **21/21 PASS** (171.42 s). Calibration: **11/11** under gcc and clang, native and ASan+UBSan. |
| Clean clone (`unshare -m`, empty `tmpfs` over `/srv/qubes-lab`, unprivileged `ubuntu`) | **21/21 PASS** (124.88 s) |
| `SHA256SUMS.txt` | **71/71 OK** (checked from `verification/pc-control-proofs/`) |
| Trace 45 / `.cast` / JSON / `traces/README.md` | Consistent: 168.37 s and 129.89 s; negative gate 3/3 fail closed. |
| Secret / lab-host scan (`secret_scan.py` patterns + lab IPv4 range + lab key name) | **0 hits** across 671 changed files |
| Proof excerpts vs. regenerated logs (field-by-field, ignoring addresses) | **0 mismatches**, except Proof 09 (3 lines, see §2) |

## 1. Item-by-item

| Item | Status | Evidence |
|---|---|---|
| **R1** | **FIXED** | **Lane-04 verdict JSON:** now `CLASS_D_MODELED_XSA543_…` with `pc_controlled_pre_fix: 1`. The `00c` entry is "Class D pre-fix on 11327-01", and its summary says hypervisor `RIP` control was "not demonstrated; reuse untested". **Lane-04 proof** lines 5 and 8 are rewritten. **Lane-17e:** the proof heading is rewritten, and the JSON has `ring_minus_1_xen_hypervisor_rip_status_pre_fix: not_demonstrated (…)`. **Lane-02:** the JSON token is `…HYPERVISOR_RIP_NOT_DEMONSTRATED…` with a matching status field, and the proof table row reads "Not demonstrated". |
| **R2** | **PARTIAL** | **Done:** the eight listed verdict JSONs now carry a structured `pc_in_rx_text_pre_fix` object instead of `1`. The no-telemetry runs are printed as `msg_valid=0 pc_unknown=1 PC_CONTROLLED=UNKNOWN` (97 lines in total). Proof 07 line 11 now matches its log (native: 8 signalled, 5 `UNKNOWN`, 3 exit 0, under both gcc and clang). Proof 15 matches its log. **Leftover:** Proof 09 (§2). |
| **R3** | **FIXED (one nit)** | "non-memory-corruption" is gone from all four places. The new text names the memory-safety items (F4/F7, F5, F6, F9, PV-F7, PV-F8). **Nit:** it calls PV-F6 "build/INF hardening" and groups it with the unmodelled items. PV-F6 is actually the grant handle-0 rollback fix (`pvdrivers-xenbus.patch` 2/2), and lane-17e subtest 4 models it. |
| **R4** | **PARTIAL** | **Done:** the harness now prints `non_ktext_wrapped=1` and labels the subtest `m4b_non_ktext_upper32_wrap`, both visible in the published log. The comments read "lower-half non-ktext; no PV SMEP". **Leftover:** the `run_all_pc_proofs.py` docstring (lines 20–21) still says "Linux SLUB +512 freeptr & SMEP upper-word wrap". |
| **N1** | **FIXED** | Line 1 is the shebang and `import re` sits in the import block. Running `./run_all_pc_proofs.py --help` directly exits 0, and the module docstring is back. |
| **N2** | **FIXED** | Lane-15 passes `-fno-sanitize=function`. All 9 logged clang sanitizer compile commands include it. |
| **N3** | **FIXED** | `pc_guard_print_report` prints `msg_valid=%d pc_unknown=%d PC_CONTROLLED=UNKNOWN`, and the header comment now matches. The self-test adds an 11th case (`negative_raw_exit_unknown_telemetry`). Lane-07 accepts `UNKNOWN` only on expected raw-abort lines. |
| **N4 / N5** | **ACCEPTED (documented)** | The limits are still documented in the reproducers README: stripped-binary window, straight-line switch-base check, AST pattern list. A `pc_guard` limit was also added honestly: a jump into already-mapped `r-xp` code is not detected unless it faults or hits the canary. |
| **N6** | **FIXED (one verbatim token)** | The listed absolute phrases are gone: lane-01 "guarantees", lane-05, and lane-08 "Impossible" / "PROVEN". `VERDICT_POST_FIX=M6_AND_M12_ISOLATION_PROVEN` at lane-17e line 140 remains, but it is a verbatim token printed by the harness (log lines 47 and 62), which is acceptable. |
| **N7** | **FIXED** | The ledger now cites `test_pc_obscure_dma_xen_emul.c`. |
| **N8** | **FIXED (by removing the claim)** | The unrecorded "shipped RPM `qubesdb-daemon` 4.3.4 verified" claim is gone. M3 now cites only lane-17a's `readelf` matrix: signed RPM `qubes-guid` plus the lab-built binaries. **Nit:** the parenthetical lists only `xenstored` and `pacat-simple-vchan` as "shipped RPM RELRO not checked"; `qubesdb-daemon` belongs on that list too. |
| **N9** | **FIXED** | `README.md:84` and the folder-02 README now say F3 "is modeled on Linux after Windows UCRT's documented default … not run on Windows". |

## 2. Remaining issues

### Required before PASS

- **R2 — Proof 09 excerpt does not match any run.**
  - The excerpt lines are `proofs/lane-09-11316-p4-gui-daemon.md` lines 92, 94 and 108 (`T3b-QSB127-clipboard-malformed-len`, `T5-P4-02-NET_WORKAREA-short`).
  - They print `pc=0x0 pc_in_rx_text=0 msg_valid=0 pc_unknown=1 PC_CONTROLLED=UNKNOWN`.
  - In the regenerated `logs/lane-09-…log` all 24 such runs are `pc_in_rx_text=1 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0`: the harness exits through `exit(1)`, so the `atexit` telemetry is delivered. A fresh run of lane-09 gives the same result.
  - The proof and its JSON (11:56:38) were edited before the log was regenerated (11:57:50). The lane-09 JSON's `pc_in_rx_text_pre_fix` object likewise implies no-telemetry runs, and lane-09 has none.
  - The error is in the conservative direction, but the block is presented as console output. **Fix:** paste the real lines from the log, and set lane-09's `pc_in_rx_text_pre_fix` back to `1`.
- **R4 —** `reproducers/pc-control-proofs/run_all_pc_proofs.py` lines 20–21: replace "SMEP upper-word wrap" with "non-kernel-`.text` upper-32-bit wrap", to match everything else.

### Optional (same edit pass)

- **Lane-17e verdict token.** `verdicts/lane-17-obscure-m6-m12-dma-iommu-xen-emul.json` still reads `"verdict": "ZERO_XEN_RING_MINUS1_EMULATOR_OR_IOMMU_CROSS_DOMAIN_PC_CONTROL__…_ISOLATED_POST_FIX"`. The same file records `class_d_stale_ept_grant_code_overwrite_pre_fix_modeled: 1`. Scope the "ZERO … CROSS_DOMAIN" clause to post-fix or to M6a/M12. I noticed this only now; it was not in my Round-3 list.
- **R3 nit:** describe PV-F6 as the grant handle-0 rollback fix, modelled in lane-17e subtest 4.
- **N8 nit:** add `qubesdb-daemon` to the "shipped RPM RELRO not checked in this lane" list.

## 3. Cleanup

All scratch files were under `/tmp/pc_rev_opus4_*` on `aws` and have been removed. Nothing under `tracker-wt` was modified. This report contains no PEM key headers, no lab IPv4 addresses and no Markdown link pairs.

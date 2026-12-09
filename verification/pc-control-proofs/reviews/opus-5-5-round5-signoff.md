# Round-5 final sign-off — `PC` / `RIP` / `EIP` proof suite (`claude-opus-5-5`)

- **Reviewer:** direct Anthropic `claude-opus-5-5`. This sign-off does not replace the `claude-fable-5-2` review.
- **Date:** 2026-12-09 UTC
- **Target (read-only):** `/srv/qubes-lab/runs/pc-control-20261209/tracker-wt`. The `git status` hash and a SHA-256 over the suite, ledger and Trace 45 were identical before and after this review.
- **Scope:**
  - Both Round-4 leftovers and all three optional notes.
  - A consistency pass over every other file changed after Trace 45, including Fable's string edits and a re-run of lane-07, whose harness changed.

## Verdict: **`PASS`**

All Round-2, Round-3 and Round-4 items are now fixed or explicitly documented as tool limits. Nothing new came up.

## Evidence

| Check | Result |
|---|---|
| `sha256sum -c SHA256SUMS.txt` (run from `verification/pc-control-proofs/`) | **74/74 OK**. The entries cover the touched lane-09 proof and JSON, the lane-17e JSON, and the lane-07 and lane-09 logs. |
| **R2 leftover** — Proof 09 excerpt | **Fixed.** All 14 result lines in `proofs/lane-09-11316-p4-gui-daemon.md` are byte-identical to lines in `logs/lane-09-11316-p4-gui-daemon.log`. The log has 0 `pc_unknown=1` runs. `T3b` and `T5` now correctly show `msg_valid=1 pc_unknown=0 PC_CONTROLLED=0`. |
| **R2 leftover** — `verdicts/lane-09` | **Fixed.** `pc_in_rx_text_pre_fix` is `1`, with no UNKNOWN or no-telemetry wording, matching the log. |
| **R4 leftover** — `run_all_pc_proofs.py` docstring | **Fixed.** The docstring now says "non-kernel-.text upper-32-bit pointer wrap", and the file has 0 `SMEP` mentions. It also describes the 11-case self-test, sanitizer matrix and UNKNOWN class correctly. The file parses, its docstring is present, the shebang is on line 1, and running it directly with `--help` exits 0. |
| **Optional** — lane-17e verdict token | **Fixed.** It now reads `M6A_SYSUSB_IOMMU_AND_M12_EMUL_VPID_ZERO_CROSS_DOMAIN_PC_CONTROL__M6B_PRE_FIX_CLASS_D_STALE_ALIASES_CLOSED_POST_FIX`. That matches `class_d_stale_ept_grant_code_overwrite_pre_fix_modeled: 1` and `ring_minus_1_xen_hypervisor_rip_status_pre_fix: not_demonstrated (…)`. |
| **Optional** — PV-F6 | **Fixed in all 4 places** (`README.md:84`, advisory 40 line 41, `proofs/lane-12:115`, reproducers `README.md:13`). The text now reads "PV-F5, PV-F7, PV-F8 were not modeled … PV-F6 handle-0 grant rollback is modeled in Lane 17e subtest 4". |
| **Optional** — M3 note (ledger `README.md:25`) | **Fixed.** It reads "shipped RPM RELRO for `qubesdb-daemon`, `xenstored`, and `pacat-simple-vchan` was not checked in this lane". |
| Other files changed after Trace 45 (proofs 01/06/12/17e; verdicts 01/05/07/12/13/14; `README.md`; advisory 40; reproducers README) | All verdict and run-all JSON files parse. None reintroduces absolute or SMEP wording ("guarantee", "impossible", "never controlled", "ruled out", `smep_blocked`). |
| Lane-07 harness edit plus regenerated log | A fresh `--require-lab` run passes (`rc=0`, 139 report lines, same as the published log). The only per-line differences are the two native heap-read UAF cases already disclosed in Proof 07 as varying between runs. All runs show `canary_hits=0` and no `PC_CONTROLLED=1`. The pre-fix summary now prints `observed_PC_CONTROLLED_0=13, PC_CONTROLLED_UNKNOWN=3` instead of claiming 0 for all cases. |
| Secret / lab-host scan (`secret_scan.py` patterns + lab IPv4 range + lab key name) | **0 hits** across all 674 modified or untracked files and in this report. |

## Carry-forward context (unchanged, documented)

- **Evidence tier:** standalone C/Python models plus static ELF/DWARF disassembly on the AWS build host. No new live Qubes test was run for this suite. Most recently, Round 4 confirmed 21/21 lanes in both lab mode and clean-clone mode.
- **Pre-fix `Class D`, three cases:**
  - `00a`: lab-assisted; hypervisor `RIP` control not demonstrated; reuse of the page by Xen itself not tested.
  - `00c` / XSA-543: modelled; QSB-126 impact cited.
  - Advisory 40: mock `ShellExecuteExW` in a Linux harness; no Windows run.
- **Tool limits** (T5 stripped-binary window, T7 straight-line switch-base check, T8 AST pattern list, and the `pc_guard` already-mapped-`r-xp` case) remain documented in the reproducers README.

## Cleanup

All scratch files were under `/tmp/pc_rev_opus5_*` on `aws` and have been removed. Nothing under `tracker-wt` was modified. This report contains no PEM key headers, no lab IPv4 addresses and no Markdown link pairs.

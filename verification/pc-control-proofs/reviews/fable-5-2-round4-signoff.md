# Round-4 focused diff check — Cross-boundary & obscure-mechanism `PC` / `RIP` / `EIP` proof suite

- **Reviewer:** direct Anthropic `claude-fable-5-2` (same reviewer as Round 3; focused re-check of the files touched since then, not a new full audit).
- **Date:** 2026-12-09 UTC
- **Target (read-only):** `/srv/qubes-lab/runs/pc-control-20261209/tracker-wt` on the AWS verification host.
- **Read-only check:** a hash of `git status --porcelain` and a SHA-256 over every file in `reproducers/pc-control-proofs/`, `verification/pc-control-proofs/`, `traces/`, and the four top-level documents were identical before and after my runs. `sha256sum -c SHA256SUMS.txt` passed for all 71 entries. Lane 13 no longer touches the tree: its directory time did not move during my run.
- **Evidence tier of this review:** re-runs of standalone C/Python models and static checks on the build host, plus reading the documents. No live Qubes test, no contact with `dom0`, package freshness not checked.

## Verdict: **`NEEDS-CHANGES` (minor — wording only; nothing technical is open)**

All four blocking items from Round 3 (R1–R4) are fixed and verified, R7 is fixed, and every note N1–N11 except N8 was acted on. Every run I made passed. Two of the seven required changes were applied only in part: one line of R5 and several lines of R6 are still in the tree, so I cannot record "all seven applied" as a clean `PASS`.

What is left is six small text edits, listed in §2 with file and line. §3 gives three commands whose expected output is empty once they are done. If those come back empty and `SHA256SUMS.txt` is refreshed, treat this review as a `PASS`; I do not need to see it again.

---

## 1. What I verified

| Item | Status | How I checked |
|---|---|---|
| **R1** lane 04 vs XSA-543 | **Fixed** | Verdict JSON: `verdict` is now `CLASS_D_MODELED_XSA543_…`, the old `qubes_r43_cross_boundary_pc_controlled_pre_fix = 0` field is gone, new `xsa543_11327_01_modeled_…_pre_fix` fields exist, and `advisory_verdicts` entry 0 says Class D with "not demonstrated; `!SEPARATE_XENHEAP` reuse untested". Proof 04 line 8 says the same and quotes QSB-126. No "never controls" left. |
| **R2** lane 15 Clang flag | **Fixed** | `run_test.py` line 228 adds `-fno-sanitize=function`; the regenerated lane-15 log shows it on the compile line. The self-test compiled with lane 15's exact flag set now passes 11/11. No published log has a Clang UBSan compile line without the flag. |
| **R3** unknown state | **Fixed in the tool**, one summary line left (§2 item 6) | `pc_guard_print_report()` prints `msg_valid`, `pc_unknown` and `PC_CONTROLLED=UNKNOWN`. Self-test case 11 asserts it. The header comment is now true. Published logs: 111 lines read `PC_CONTROLLED=UNKNOWN`, 0 lines combine `pc_unknown=1` with `PC_CONTROLLED=0`. Lane 05 summaries now say `UNKNOWN`. Five lanes read `pc_unknown`. |
| **R4** stale verdict fields | **Fixed** | `pc_in_rx_text_pre_fix` in lanes 05, 06, 07, 08, 12, 15 and 17c is now split by run type (faulting runs `1`, no-telemetry runs `0`, with `pc_unknown` `1`). 32 of 42 proofs and verdicts were rewritten at 11:56. |
| **R5** SMEP and case list | **Partly** (§2 item 1) | The six C comments at `test_pc_obscure_slub_callbacks.c` lines 593–602 are corrected. The `run_all` docstring is not. |
| **R6** absolute wording | **Partly** (§2 items 2–5) | Fixed: Proof 01 heading, Proof 05 line 5 and its verdict label, the lane-17c class label, Proof 12 heading, Proof 17e lines 6, 11 and 14. Not fixed: see §2. |
| **R7** shebang | **Fixed** | `#!/usr/bin/env python3` is line 1; `import re` is with the other imports. |
| N1 folder-01 README | Fixed | Now scoped to the two named functions in `events_base.o`. |
| N2, N3, N4 tool limits | Fixed | The suite README states all three. `subprocess.getoutput`, `getstatusoutput` and `os.spawnlp` with `sh -c` are now flagged; the README says the scanner is a pattern list, not a proof. |
| N5 lane-07 non-determinism | Fixed | Proof 07 line 11 names both cases and says they vary. |
| N6 QWT `F3` tier | Fixed | Root README now says "modeled on Linux … not run on Windows". |
| N7 harness-only hits | Fixed | Root README lists the lane 06, lane 10 and lane 04 cases and why they are not counted. |
| N8 plain English | Unchanged | The three long bullets are still dense. Non-blocking. |
| N9 Proof 17a | Fixed | Signed RPM and lab-built binaries are now named separately. |
| N10 small items | Fixed | Lane 05 prints `19/19`; the self-test prints a separate line on non-x86-64. |
| N11 lane 13 temp directories | Fixed | All 12 `TemporaryDirectory` calls use the system temp directory with a `pc_lane13_` prefix. |

### Runs (scratch under `/tmp/pc_rev_fable4_*`, removed afterwards)

| Check | Result |
|---|---|
| `selftest_pc_guard.c`, `gcc` and `clang`, five optimisation levels, `-no-pie`, `-static`, `-static-pie`, CET, `-std=c11 -pedantic` | **11/11 in all 20 builds** |
| `gcc` ASan+UBSan (three variants); `clang` ASan+UBSan with `-fno-sanitize=function` (three variants, including lane 15's flags) | **11/11 in all 6 builds** |
| `clang` ASan+UBSan without the flag | rc=5, as documented |
| `run_all_pc_proofs.py --require-lab` on lanes 04, 05, 13, 15, 17b | Calibration 4/4, **5/5 PASS** (44.97 s) |
| My 5 lane logs vs the published logs (addresses, temp paths, timings normalised) | Lanes 04, 05, 17b: 0 differing lines. Lanes 13 and 15: only the pytest root-directory path, start timestamp and process IDs differ. |
| Trace 45 | `.cast` text equals `.txt`; 136 events, 51 distinct gaps, ends at 303.16 s. Totals `168.37 s` and `129.89 s` match both `run-all-*.json` files and `traces/README.md`. All four calibration lines say 11/11. |
| Case count across documents | Root README, suite README, `WORKAROUNDS.md` §18.9, `traces/README.md` and Trace 45 all say 11. No stale "10/10" outside the intended non-x86-64 message. |
| Python scanner | Round-2 probes still flagged; two benign files stay clean. |

---

## 2. Remaining edits

1. **`reproducers/pc-control-proofs/run_all_pc_proofs.py` line 20** still reads "Linux SLUB +512 freeptr & **SMEP** upper-word wrap". This exact line was named in Round 2 (B3) and Round 3 (R5). Every other file now says PV `dom0` has no hardware SMEP. Suggested: "non-kernel-`.text` upper-word wrap". Lines 6–11 of the same docstring still list 6 calibration behaviours; the self-test has 11. Either list them or say "11 cases, see `selftest_pc_guard.c`".
2. **`proofs/lane-01-11315-blkback.md`**
   - line 11: "is **structurally absent**" (Round 3 named lines 3 and 11; only line 3 was changed);
   - line 17: "is **mechanically disproven**".
   - The advisory this proof supports says "not observed on the tested paths and binaries". Use that, or "no post-free path in the disassembled functions loads a function pointer from `xendev`", which is what the evidence shows.
3. **`verdicts/lane-01-11315-blkback.json` line 25:** "structurally absent" and "**guaranteeing** zero post-free dereference and zero PC control".
4. **`verdicts/lane-07-11329-linux-frontends-usbip.json` line 49:** "direct PC/RIP control is structurally absent". Lane 07 covers kernel memory-safety bugs, and its own proof now says 5 of 16 native pre-fix cases are `UNKNOWN`.
5. **`verdicts/lane-13-core-admin-restore-dispvm.json` line 278:** "Both pre-fix and post-fix **guarantee** 0 memory corruption, 0 PC control …" (named in Round 3).
6. **`lane-07-11329-linux-frontends-usbip/tests/test_pc_11329_linux_drivers.c` line 1123** prints "SUITE PASS (PRE-FIX (unpatched)): 16/16 cases verified (canary_hits=0, PC_CONTROLLED=0)" for the ASan pre-fix builds, directly under three per-case lines that say `PC_CONTROLLED=UNKNOWN`. Lane 05 was changed to report this honestly; lane 07 was not. Print the count of unknown cases in that line (for example "13 observed `0`, 3 `UNKNOWN`"), then regenerate the lane-07 log and its checksum.

Optional, same kind of wording but on findings that are logic bugs or by-design statements, where the phrase is defensible:
- `verdicts/lane-05-xen-s1-p1.json` line 24 "post-fix guaranteed bounds rejection";
- `proofs/lane-06-11326-qemu-s2-p3.md` line 18 "Post-Fix Guarantee";
- `proofs/lane-09-11316-p4-gui-daemon.md` line 9 and `verdicts/lane-09-…json` line 31 "structurally absent";
- `verdicts/lane-14-firewall-nft-vpn.json` line 35 "structurally impossible";
- `proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md` line 70 heading "Can Never Enter a Ring -1 Stub".

Cosmetic:
- The suite README says "All 16 Clang UBSan lanes pass `-fno-sanitize=function`". 17 `run_test.py` files contain the flag, and fewer than 16 lanes actually compile with Clang. Drop the number: "every lane that builds with Clang UBSan".
- The `EIP` path is still unverified by me (no 32-bit headers on the host). The suite README now says so.

---

## 3. Self-check after the edits (run from the repository root; each should print nothing)

```bash
grep -n "SMEP upper-word" reproducers/pc-control-proofs/run_all_pc_proofs.py
grep -noiE "structurally absent|mechanically disproven|guaranteeing zero|guarantee 0 memory" \
  verification/pc-control-proofs/proofs/lane-01-11315-blkback.md \
  verification/pc-control-proofs/verdicts/lane-01-11315-blkback.json \
  verification/pc-control-proofs/verdicts/lane-07-11329-linux-frontends-usbip.json \
  verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json
awk '/PC_CONTROLLED=UNKNOWN/{u=1} /SUITE PASS \(PRE-FIX/{ if (u && /PC_CONTROLLED=0\)\.$/) print FILENAME": "$0; u=0 }' \
  verification/pc-control-proofs/logs/lane-07-11329-linux-frontends-usbip.log
```

Then `cd verification/pc-control-proofs && sha256sum -c SHA256SUMS.txt` should report every entry `OK`.

---

## 4. What holds up

- The guard now distinguishes three outcomes (`0`, `1`, `UNKNOWN`) in the struct, in the printed line and in its own self-test, in 26 build configurations.
- No published log line reports `PC_CONTROLLED=0` for a run the guard did not observe, apart from the one lane-07 summary line in §2 item 6.
- The lane-04 files now agree with advisory `00c`, the ledger, the READMEs and lane 17e on XSA-543.
- The five lanes I re-ran pass and reproduce the published logs.
- Trace 45, both run summaries, the checksum manifest and the documents agree with each other on counts and timings.
- No lab address, key file name or private-key material appears in the suite, ledger, reviews or Trace 45.

## 5. Cleanup

Scratch files were under `/tmp/pc_rev_fable4_work` on the AWS host and have been removed. No file under `tracker-wt` was modified. This review file is outside `tracker-wt`.

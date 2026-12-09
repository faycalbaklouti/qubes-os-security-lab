# Round-4 Hostile Adversarial Sign-Off — Qubes OS 4.3.2 Cross-Boundary & Obscure-Mechanism Program Counter (`PC` / `RIP` / `EIP`) Proof Suite

- **Reviewer:** `gemini-4-carbon` — Round-4 hostile adversarial verification
- **Date:** 2026-12-09 UTC
- **Target Worktree (audited strictly READ-ONLY):** `/srv/qubes-lab/runs/pc-control-20261209/tracker-wt`
- **Read-Only Integrity Proof:** Pre-audit and post-audit SHA-256 digests of `git status --porcelain -uall` (`49a285a07716cfb62f23ac8850b04df53e6de4894e639f5ee0e022d10cbe22e9`) and all `809` files across `reproducers/pc-control-proofs/`, `verification/pc-control-proofs/`, `traces/`, `README.md`, and `advisories/` (`d6ee15a86a6256ebe9e28603cc6bcbec1436584d225557b2d4edfbafb14c36e5`) matched byte-for-byte — even after running live lanes directly against `tracker-wt`.
- **Round-4 Final Verdict:** **`PASS`** — `0` blocking issues remaining; all Round-3 cross-family items from `fable-5-2-round3-signoff.md`, `opus-5-5-round3-signoff.md`, and `gemini-4-carbon-round3-signoff.md` are verified resolved.

---

## 1. Live Scratch & Read-Only Execution Checks on Build Host

All scratch compilations ran inside `/tmp/pc_rev_gem4_*` and were deleted before sign-off:

| Check | Verified Result |
|---|---|
| `selftest_pc_guard.c` across `gcc` & `clang` × native `-O2` & `-fsanitize=address,undefined` with `-fno-sanitize=function` on Clang | **`11/11` cases `PASS` (`rc = 0`) in all 4 builds**, including Case 11 `negative_raw_exit_unknown_telemetry` printing `msg_valid=0 pc_unknown=1 PC_CONTROLLED=UNKNOWN` |
| Direct executable shebang `./run_all_pc_proofs.py --help` and `./run_all_pc_proofs.py --require-lab --lane lane-13 --lane lane-15 --lane lane-17-obscure-m4b` | **`4/4` calibration builds `PASS` (`11/11`), `3/3` lanes `PASS` (`20.21s`, `rc = 0`)**, with `0` temporary directories or mtime changes inside `tracker-wt` |
| `Trace 45` `.txt` vs `.cast` parity & `logs/run-all-*.json` timings | **Byte-identical stream (`11,016` bytes, `136` real-time events ending at `303.16s`)**, matching `168.37s` (`--require-lab`) and `129.89s` (mount-isolated clean clone) across `traces/README.md` and `run-all-*.json` |
| `sha256sum -c verification/pc-control-proofs/SHA256SUMS.txt` | **`71 / 71` entries `OK`** — includes all 21 regenerated logs, 21 synced verdict JSONs, 21 proof reports, 2 run-all JSONs, and 6 Round-1..3 review files |
| Relative Markdown link validation across all `671` modified/untracked files | **`2,694 / 2,694` links valid (`0` broken)** |
| `secret_scan.py` & lab-host IP/SSH-key scan across all `671` modified/untracked files | **`0` secret, PEM header, EC2 ID, machine-ID, lab IPv4, or SSH key-name hits** |

---

## 2. Item-by-Item Resolution of Round-3 Cross-Family Findings

1. **`B1` / `B2` Hypervisor & `Class D` Consistency (`Fable R1`, `Opus R1`, `Gemini Polish #3`) — `RESOLVED`:**
   - `verdicts/lane-04-11327-xen-ring-minus1.json` and `proofs/lane-04-11327-xen-ring-minus1.md` now consistently classify `#11327-01` / XSA-543 / QSB-126 as `Class D` pre-fix across top-level `verdict`, `pc_control_class`, `pc_controlled_pre_fix: 1`, `advisory_verdicts` entry `0` (`00c`), `findings` entry `0`, and `proofs/lane-04` §1–§2, citing QSB-126's cross-qube/`dom0` impact note and `!SEPARATE_XENHEAP`.
   - `verdicts/lane-02-11325-xen-ioreq.json`, `proofs/lane-02-11325-xen-ioreq.md`, `verdicts/lane-17-obscure-m6-m12-dma-iommu-xen-emul.json`, and `proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md` removed `ring_minus_1_xen_hypervisor_rip_controlled_pre_fix: 0` and `"ZERO Ring -1 Hypervisor RIP Control Pre-Fix"`, replacing them with `"not_demonstrated"` (`0` indirect branches in audited hypervisor symbols; `!SEPARATE_XENHEAP` shared-heap page reuse by Xen untested).
2. **`lane-15` Clang `-fno-sanitize=function` & `lane-13` Repo-Clean Scratch Dir (`Fable R2`, `Fable N11`, `Opus N2`, `Gemini Polish #2`) — `RESOLVED`:**
   - `lane-15/tests/run_test.py:228` passes `"-fno-sanitize=function"` on Clang sanitizer builds, so all 16 Clang UBSan lanes now match `reproducers/pc-control-proofs/README.md:32`.
   - `lane-13/tests/test_pc_core_admin_suite.py` creates all `TemporaryDirectory(prefix="pc_lane13_")` directories in `/tmp` rather than `LANE_DIR`, keeping read-only checkouts untouched.
3. **Explicit `UNKNOWN` Telemetry Printing & 11th Self-Test Case (`Fable R3`, `Fable N10`, `Opus N3`) — `RESOLVED`:**
   - `pc_guard.h` header comments and `pc_guard_print_report()` now emit `msg_valid=%d pc_unknown=%d PC_CONTROLLED=UNKNOWN` whenever a child exits non-zero without pipe telemetry and `canary_hits == 0`.
   - `selftest_pc_guard.c` adds Case 11 (`negative_raw_exit_unknown_telemetry`, reporting `11/11` on `x86_64` and `10/10` on non-`x86_64`). Across all 21 regenerated `logs/*.log`, `111` sanitizer/raw-exit lines now explicitly print `PC_CONTROLLED=UNKNOWN` and `0` stale no-telemetry `PC_CONTROLLED=0` lines remain.
4. **Synced Verdicts, Embedded Proof Telemetry, & `lane-07` Native Breakdown (`Fable R4`, `Fable N5`, `Opus R2`) — `RESOLVED`:**
   - All 21 `verdicts/*.json` files were updated (`2026-12-09T11:55:00Z`), with the 9 lanes that have sanitizer/raw-exit no-telemetry runs recording structured `pc_in_rx_text_pre_fix` (`native_or_signaled_fault_runs: 1`, `sanitizer_or_raw_exit_no_telemetry_runs: 0`, `pc_unknown_on_no_telemetry_runs: 1`).
   - `proofs/lane-09:88-109` and `proofs/lane-15:59-66` embed verbatim Round-4 `PC_CONTROLLED=UNKNOWN` lines, and `proofs/lane-07:11` accurately breaks down the 16 native pre-fix outcomes (`8..11/16` in-`.text` faults, `5/16` no-telemetry `UNKNOWN` assertion exits, `3..5/16` `exit=0` without ASan, including the 2 non-deterministic heap-read UAF cases).
5. **Removal of Remaining `SMEP` Code/Log Tokens, Scoped Wording, & Direct Shebang (`Fable R5–R7`, `Opus R3–R4`, `Gemini Polish #1`) — `RESOLVED`:**
   - `test_pc_obscure_slub_callbacks.c` and `logs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.log` renamed `m4b_non_ktext_upper32_wrap` and `non_ktext_wrapped=1` and removed the `SMEP #PF!` comments.
   - `README.md:84`, `advisories/02-.../README.md:48`, `40-MEDIUM-OPTIN:41`, `proofs/lane-12:100`, and `reproducers/pc-control-proofs/README.md:13` accurately note that unmodeled QWT/PV items `F4–F7, F9, PV-F5..F8` include memory-safety fixes (`F4/F7` NUL termination, `F5` keycode bounds, `F6` message size, `F9` pipe reads, `PV-F7` unpulled OOB-write/UAF/overrun fixes, `PV-F8` `xenvif` bounds) alongside `PV-F5` WMI ACL and `PV-F6` build/INF hardening, and state QWT `F3` `%n` as modeled on Linux after Windows UCRT's documented default rather than run on Windows.
   - `run_all_pc_proofs.py` begins with `#!/usr/bin/env python3` on line 1 (`import re` moved to line 35) and executes directly; non-blocking documentation refinements from Round 3 (`advisories/01-.../README.md:24` `events_base.o` scoping, `reproducers/pc-control-proofs/README.md:32-36` tool scope limits, `README.md:85` unit-harness callback note, `proofs/lane-17a:19` signed-RPM vs lab-built CET phrasing, and `verification/pc-control-proofs/README.md:17` `test_pc_obscure_dma_xen_emul.c` filename) are all in place.

---

## 3. Trivial Non-Blocking Cosmetic Note

- `reproducers/pc-control-proofs/run_all_pc_proofs.py` module docstring lines `8–13` and `20` still show the older 6-bullet summary and `"SMEP upper-word wrap"` phrase inside the Python comment header (whereas line `72`'s runtime banner, `lane-17b`'s C source and output, and all user-facing Markdown/JSON files reflect `11/11` cases and PV-`dom0` non-SMEP). No runtime output, test behavior, or published Markdown/JSON claim is affected.

**Final Round-4 Verdict: `PASS` — approved for commit and publication.**

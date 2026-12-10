# Round-2 QA Re-Verification: Multi-Step Cross-Boundary `PC` / `RIP` Chain Suites (`lane-19`..`lane-27`), `Trace 46`, `Trace 47`, and Documentation

- **Verdict:** **`NEEDS-CHANGES`** (2 small mechanical items remaining; `B1`, `B3`, `B5`, `Trace 47`, and almost all of `B4` verified `PASS`)
- **Worktree audited (read-only):** `/srv/qubes-lab/runs/pc-chains-20261210/tracker-wt`

## Executive Summary

Round 2 resolved `B1` (`.gitignore`), `B3` (broken `-2646` section anchors), `B5` (`40-MEDIUM-OPTIN` `PV-F2` & `F2/F8 -> F1` verdict consistency), the `run_all_pc_proofs.py` `flush=True` stdout ordering and re-recorded `Trace 47` (`.txt` and `.cast`), all four broken file-path references and six stale runner/solver SHA-256 digests from `B4`, the 31-row §3 artifact table in `verification/pc-control-proofs/README.md`, and all cross-review scope refinements (`qubesd` writer note on `#11322`, `vmlinux` / plain-counter note on `lane-20`, single-label BFS scope note on `lane-27`, and Stage-1/Stage-2 qualifiers on `00a` and `40-MEDIUM-OPTIN`). `SHA256SUMS.txt` passes `107/107 OK` on disk, and all Markdown links and `#anchor` targets across all 26 modified and newly added `.md` files resolve cleanly (`0` broken links, `0` broken anchors, `0` secrets or private host/IP leaks).

Two small mechanical items remain on disk before `PASS`:

1. **`R2-1` (`B2` still unapplied on disk):** `advisories/02-outside-threat-model-worth-fixing/README.md` line 19 (row `33-MEDIUM-OPTIN`) still carries the accidental `22/22` -> `31/31` replacement (`GraphicsMagick 31/31, and video-companion 31/31 suites` instead of `22/22` each). Because that line is the only modification in `advisories/02-outside-threat-model-worth-fixing/README.md`, `git checkout -- advisories/02-outside-threat-model-worth-fixing/README.md` fixes it immediately.
2. **`R2-2` (`verdicts/lane-27` embedded `proof_markdown.sha256` drift after Round-2 edit to `proofs/lane-27`):** Editing `verification/pc-control-proofs/proofs/lane-27-chain-graph-reachability-solver.md` in Round 2 changed its SHA-256 to `21235fb99e52859f84d1b9cc68ee3bf24ae0bd7149f7e2c545f5d5f37895865e`, while `artifacts.proof_markdown.sha256` inside `verification/pc-control-proofs/verdicts/lane-27-chain-graph-reachability-solver.json` still holds the Round-1 digest `985b3dd0a401ea8a78212c68bbdd4fc940bd87d6c4d4c9faa82f4bef072814ca`. Refresh that embedded digest (and regenerate `SHA256SUMS.txt` so `verdicts/lane-27` stays in sync).

*(Optional 1-line polish while touching those files: in `reproducers/README.md` line 613, the first sentence now says `31 self-contained C/Python verification lanes`, while the second sentence on the same line still says `Verified 22/22 PASS` instead of `Verified 31/31 PASS`; and in `proofs/lane-27-chain-graph-reachability-solver.md` line 3, `an systematic` -> `a systematic`.)*

---

## Item-by-Item Round-2 Verification Matrix

| Item | Description | Round-2 Status | Evidence Verified on Disk |
|---|---|---|---|
| **`B1`** | `.gitignore` unignores `verification/pc-control-proofs/logs/*.log` | **`PASS`** | `.gitignore` line 28 adds `!verification/pc-control-proofs/logs/*.log`; `git status --ignored -s` shows all 9 `logs/lane-{19..27}-*.log` files under `??` (unignored) and `0` ignored log files. |
| **`B2`** | Restore `33-MEDIUM-OPTIN` GraphicsMagick & `video-companion` `22/22` counts in `advisories/02-outside-threat-model-worth-fixing/README.md` | **`OPEN` (`R2-1`)** | `advisories/02-outside-threat-model-worth-fixing/README.md` line 19 (blob `9a80ace`, unchanged from Round 1) still reads `GraphicsMagick 31/31, and video-companion 31/31 suites` instead of `22/22`. |
| **`B3`** | Fix `#post-fix-frontier-and-post-saturation-traces-2646` anchors in `README.md` and Advisory `18-MEDIUM` | **`PASS`** | Both `README.md` line 27 and `18-MEDIUM-qubesdb-dom0-stack-aslr-leak.md` line 8 now target `#post-fix-frontier-and-post-saturation-traces-2647`; automated link/anchor scan across 26 `.md` files found `0` broken links or anchors. |
| **`B4`** | Fix broken paths (`lane-22,26,27`), stale runner/solver SHA-256s (`lane-19,21,25,27`), §3 table (`lane-19..27`), & `SHA256SUMS.txt` | **`PARTIAL` (`R2-2`)** | All 4 broken file paths fixed; all 6 runner/solver SHA-256s in `lane-19,21,25,27` fixed; `verification/pc-control-proofs/README.md` §3 lists all 31 lanes (`lane-01`..`lane-27`); `SHA256SUMS.txt` passes `107/107 OK`. Only `verdicts/lane-27` `artifacts.proof_markdown.sha256` drifted after Round-2 edits to `proofs/lane-27`. |
| **`B5`** | Align `PV-F2` & `F2/F8 -> F1` verdict lines in Advisory `40-MEDIUM-OPTIN` | **`PASS`** | `40-MEDIUM-OPTIN` lines 41–44 cleanly separate 2-step `Class D` pre-fix chains (`F2/F8 -> F1` `SYSTEM` and 2-step `PV-F2` page reuse -> `0` post-fix) from 1-step function isolation (`PC_CONTROLLED = 0`), and accurately note both `F1` and `F2/F8` fixes are required. |
| **Polish & `Trace 47`** | `flush=True` in `run_all_pc_proofs.py` + re-recorded `Trace 47` + `"31-lane Trace 46"` + cross-review wording refinements | **`PASS`** | `Trace 47` (`2,749` lines/events, `0` non-monotonic timestamps, exact `.txt` == `.cast` match) prints the 31-lane banner and 4 `CALIBRATION PASS` lines at lines 6–13 before `lane-19`. Cross-review scope caveats on `#11322` `qubesd`, `lane-20` `vmlinux`, `lane-27` single-label BFS, `00a`, `03-HIGH`/`21-MEDIUM`, `verdicts/lane-18`, and `WORKAROUNDS.md` §18.9 are clear and accurate. |

# PX1: raw logs of the live lab runs behind four perf PRs

All four runs existed on AWS (`/srv/qubes-lab/runs/perf2-batch2-20261209/lanes/{coreadmin,adminclient,appmenus,qrexec}/`,
2026-12-09, nested Qubes OS 4.3.2 lab). Nothing was re-run. They are now public in
`faycalbaklouti/qubes-os-performance-review` commit `6b3d17ada400f3082ff1086589324228000488b3` (signed, pushed after
`git pull --rebase` onto `2873d56`, new files only, text only so no LFS needed, exact-secret and pattern scan: 0 hits
in 494 files). Each folder's README.md starts with a short preface (what ran, which file, result), then the lab node's
full record. Tested code was compared with each PR head on 2026-12-12: the non-test `+`/`-` lines are identical.

| PR | source | permalink (README) | numbers vs body |
|---|---|---|---|
| core-admin#1007 | found: `coreadmin/lab` + `LAB-RESULTS.md` | impl/maintenance/evidence/live-lab-tarwriter | match (same stream sha256 `613fcea0`, backup rc 0, verify rc 0) |
| core-admin-client#540 | found: `adminclient/lab` + `LAB-RESULTS.md` | impl/maintenance/evidence/live-lab-qvm-template | match (`rpm2archive -n -` x2, root sha256 `3bd59fca` both); "template boots" needed the qrexec feature set by hand after `--skip-start` (stock start not tried) |
| core-qrexec#259 | found: `qrexec/lab` + `LAB-RESULTS.md` | impl/vm-idle/evidence/live-lab-qrexec-agent | match (stock 60-64 in 4 windows, patched 0 in 3) |
| desktop-linux-common#83 | found: `appmenus/lab2` + `LAB-RESULTS2.md` (round 0 `lab/` tested the dropped two-commit version, not published) | impl/vm-startup/evidence/live-lab-appmenus | match (2 updates + 1 removal -> removal only; named 3/3) |

Planned bodies: `planned-body/<repo>-<n>.md` (not posted).

Caveats for the orchestrator:
- These are nested-lab runs with changed files copied over installed packages (hashes recorded and restored), not
  RPM builds on bare metal. Only #259 already has a bare-metal RPM run (security-lab tracker f1115627).
- Timing numbers in #1007 and #540 bodies come from AWS runs outside Qubes on 9-10 Dec, not from a KSM-free bare-metal
  host. KSM was turned on at the AWS host on 12 Dec (BRIEF; `full_scans` was only 64 at 12:07 UTC), so it was most
  likely off then, but that was not recorded at the time. The lab runs published here claim no timing.

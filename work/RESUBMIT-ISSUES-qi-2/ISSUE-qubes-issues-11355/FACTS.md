# Fact lists for the eight bodies (D1.1), with the source of each claim

Tracker = faycalbaklouti/qubes-os-security-lab. Snapshot = GITHUB-SNAPSHOT of 14 Dec 19:17 UTC. "PR fold 1" = the first `<details>` of the PR body in that snapshot. Every excerpt in a body was cut by script from the named file and line range; renamed strings are listed.

## #11355 (bug:low, unchanged)

- Run quoted: tracker f2c4e6f `proofs/QubesOS__qubes-notification-proxy__24/raw/run-n24.log` (bare-metal Qubes OS 4.3.2, agent 1.1.2-1.fc44, dom0 daemon 1.1.2-1.fc41). Actual = the error line of the command (log line 8), then four consecutive journal lines (16-19), without the indentation of the test script.
- Step 1 is the `gdbus` command of the run with `test` and `'test 1'` in place of its application name and summary. Step 2 is the journal command.
- Steps run as printed by this lane on 14 Dec 21:43 UTC (steps-rerun.log): new qube based on `fedora-44-xfce` on a Qubes OS 4.3.2 system in a VM, stock packages (agent 1.1.2-1.fc44, dom0 daemon 1.1.2-1.fc41, qubes-core-dom0 4.3.53-1). Same `NoReply: Remote peer disconnected` error, same panic line (`notification-proxy-client.rs:356:63`, `not yet implemented`), restart counter 1. That system is slow: its second notification came after the restart and went through, so it says nothing about the moment right after the exit. The body quotes only the published run.
- Second notification of the published run (log lines 10-12, labelled "plain notification right after", one second later by the timestamps) fails with `NameHasNoOwner`; the one at 11:26:30 goes through (lines 23-25). The body gives no interval: "right after" and "a few seconds later", as one observation ("In my test").
- Why dom0 rejects the category is left out; the PR explains it.
- Model line: finding unknown and earlier review unknown (attribution-11355.json); verification is the record of QubesOS/qubes-notification-proxy#24, whose run the body quotes.
- Fold (cut by script, carriage returns removed): tracker f2c4e6f `proofs/QubesOS__qubes-notification-proxy__24/raw/run-n24.log`, lines 4-25; a `[...]` line marks each gap. Renamed in the excerpt: `e2e-l1-nstock` to `test-qube` (2), `e2e-l1-ntpl` to `test-template` (1), `Notify e2e 0` to `Notify test 0` (2), `'L1 test 1 (before)'` to `'test 1'` (1), `'L1 test 2 (before)'` to `'test 2'` (1).

## Round-3 change (Claude Opus 5.5, 15 Dec 2026)

- Model line: Gemini 4 Carbon returned valid critiques in plan council round 3, which covered all eight issues; plan decision 11 now names plan-council critics. "model line by Claude Opus 5.5" records who changed the line.

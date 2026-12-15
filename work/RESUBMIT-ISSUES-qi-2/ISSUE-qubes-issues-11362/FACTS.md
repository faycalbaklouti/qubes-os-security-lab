# Fact lists for the eight bodies (D1.1), with the source of each claim

Tracker = faycalbaklouti/qubes-os-security-lab. Snapshot = GITHUB-SNAPSHOT of 14 Dec 19:17 UTC. "PR fold 1" = the first `<details>` of the PR body in that snapshot. Every excerpt in a body was cut by script from the named file and line range; renamed strings are listed.

## #11362 (bug:low, unchanged)

- Run quoted: tracker 7a5375e `proofs/QubesOS__qubes-core-agent-windows__19/runs/pr19-before-stock-c.txt`. Actual = lines 13, 16, 17 and 20 (the two lines between each pair are the `[...]`), with the name of the standard user replaced as in the fold. Windows 11 qube, stock QWT 4.3.0-1, bare-metal Qubes OS 4.3.2: QubesOS/qubes-core-agent-windows#19 body.
- Steps: `l7b-pr19.ps1` lines 6-8, 38 and 41 with placeholders and the variables written out (`$p = Start-Process ... -PassThru` as in line 41). The wait in step 2 is the script's `Wait-Marker` (up to 25 s). Step 3 is the second pass of the script's loop, which also wrote one file per request. This lane did not run the steps again.
- `(null)` selects SYSTEM: QubesOS/qubes-core-agent-windows#19 body ("`(null)` means `SYSTEM`") and output lines 13-16.
- Accounts: the administrator `user` was logged on (output line 6). The standard user was started with `-Credential` from the administrator's session ("not logged on" in the output).
- Third request (lines 21-24): the standard user named its own account; the client exited with 0 and no result file appeared within 25 s. The script checks for the file, not for a process, so the body says only that.
- `qubes.NotifyTools` to dom0 is allowed for every qube by default: qubes-core-admin v4.3.53 (16d5a733) `qubes-rpc-policy/90-default.policy` line 28 (source-excerpts.txt). The steps were not run with that call: "I didn't test with that service."
- Not a security issue in Qubes terms: in-VM only (D4.2); the current body already says so.
- Model line: finding unknown, verification Claude Opus 5.5 (the issue's record and the record of QubesOS/qubes-core-agent-windows#19 agree), earlier review unknown (attribution-11362.json); then the critics of this council that returned a review (Gemini 4 Carbon joined in round 2, when Claude Opus 5.5 returned nothing).
- Dropped: the Wine run of 10 Dec and its "no live Windows HVM" note, overtaken by the run above.
- Fold (cut by script, carriage returns removed): tracker 7a5375e `proofs/QubesOS__qubes-core-agent-windows__19/runs/pr19-before-stock-c.txt`, lines 13-24; a `[...]` line marks each gap. Renamed in the excerpt: `e2e-l7-mgmt` to `other-qube` (3), `e2e.L7Echo` to `test.Echo` (3), `l7-who-` to `who-` (4), `e2euser` to `testuser` (3), `E2EUSER` to `TESTUSER` (4).

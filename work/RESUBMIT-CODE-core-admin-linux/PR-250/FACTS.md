# FACTS for QubesOS/qubes-core-admin-linux#250 (D1 fact list for the prose step)

For the Opus prose step that writes the PR body, if the judge pushes this revision. Written from the final diff
(a6a034e, tree 997702d4, one commit on main 2532b67) and the proof README, after the shape round. Placement: V
visible, F fold, P proof folder only, X leave out. This is a one-commit PR: the body may reuse the commit body plus
one verification sentence (D2.1); merged human PRs here have a median of 17 visible words, p90 62.

## Title

`vmupdate: accept only progress values from 0 to 100 [bug:low]` (the commit subject plus the tag; the kind and the
priority are the priority judge's: a broken or compromised template can only disturb its own progress line and the
updater's run, so `bug`, not `sec`; DoS-only is not a security issue under the Qubes policy).

## 1. Symptom, who and when (V)

- A template whose update agent prints "nan" on stderr makes the terminal run of qubes-vm-update stop with
  "ValueError: cannot convert float NaN to integer", and the template it started stays running.
- With `--just-print-progress`, which the updater GUI reads, an "inf" reaches the GUI as "updating inf", and the
  GUI's line handler raises OverflowError on that line.
- A line of only spaces makes qubes-vm-update report the update of that qube as an error.
- Who: only a broken or compromised template or standalone qube; the agent itself prints 0.00 to 100.00.

## 2. Cause (V, one sentence)

qubes-vm-update takes the last word of each stderr line of the agent as progress if `float()` accepts it, and a
line of only spaces raises IndexError in the reader.

## 3. The change (V)

Only a number from 0 to 100 at the end of a line counts as progress; any other line goes on as text. One function
(`QubeConnection._collect_stderr()`), 8+/9-, plus one parametrized test in the existing test file.

## 4. Verification (V: one sentence; F: the traces)

- V: Run on Qubes OS 4.3.2 with the updater built from main and from this commit, with two test templates whose
  agents print odd values: main fails as above, this commit finishes both updates, and normal 25/50/75/100 progress
  prints the same lines. Proof: PROOF_URL.
- F: the results table and the decisive lines (main's ValueError and "template stays running"; "updating inf" and
  the OverflowError from the GUI's handler; "done error" and exit code 26 against "done no_updates"); CI
  (`./run-tests.sh` 47 passed, main 45, the new test fails on main's code in both of its cases; lint and mypy clean).
- Environment line for a fold: bare metal, KSM off; the vmupdate package of each arm was loaded from its RPM with
  `PYTHONPATH`, with core-admin-client main's qubesadmin, because main 2532b67 imports `qubesadmin.utils.shutdown`
  that python3-qubesadmin 4.3.36 lacks.

## 5. Limits (V: at most one; the rest F)

- F: the updater GUI window was not run; only its line handler, on the captured output.
- F: the dom0 update path (`qubes-dom0-update --just-print-progress`) was not run live; its line form is in the test.

## 6. What changed since the last push (for the judge; no reply is owed)

The second commit ("print only the progress bar that changed") left the PR: it cited QubesOS/qubes-issues#10473,
whose out-of-memory crash comes from the GUI's details text view and was fixed in qubes-desktop-linux-manager
571655e and c2981c3. It is a tracker note now (PR-250/TRACKER-NOTE-print-changed-bars.md). The remaining commit is
rebased onto main 2532b67, its message was written again from the live run, and both tool co-author trailers are
gone. Nobody commented on the PR, so there is no reply file.

## 7. References and trailer

- Issue line: none. The current body's "Related to QubesOS/qubes-issues#10473 (not a fix)" must go (X).
- Proof: PROOF_URL (new folder `proofs/QubesOS__qubes-core-admin-linux__250-progress-values/`).
- Models line: RESUBMIT-ATTRIB has no record of the finding step or of the original review ("finding by unknown").
  `Models used: verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by <the council and shape critics,
  see the queue item>, text by <the prose step's model>.` with the unknown finding step stated as the attribution
  record has it if the prose step keeps that step. Then `Written with AI assistance.` last.

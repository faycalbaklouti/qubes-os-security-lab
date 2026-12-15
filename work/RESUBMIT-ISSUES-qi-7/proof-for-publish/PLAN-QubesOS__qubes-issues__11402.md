# Plan: proof README for qubes-issues#11402 (tracker folder proofs/QubesOS__qubes-issues__11402)

Author: anthropic/claude-fable-5-2. Readers: a maintainer or user who opens the proof folder in our tracker. A judge publishes the folder; this lane can't.

## Problem
The new body of #11402 rests on a run of 14 Dec whose script and unedited log exist only in the lane folder. The bare-metal record of the PR kept only the last four output lines of each command, so the error lines of the restore aren't in it.

## Facts the README carries
- What the run shows: `qvm-backup-restore` ends with `-> Done.` and exit code 0 although one archive failed to extract, and the restored qube has `action=accept` where the backup has `action=drop`; `--verify-only` reports nothing.
- What was run: three steps (create and back up a qube with one rule, make two copies with the published `craft545.py`, verify and restore each copy).
- Result: a two-row table (unchanged copy, copy with the broken archive).
- Environment: R4.3.2 dom0 in KVM, stock client 4.3.36, `rpm -V` clean before and after; KSM off in dom0 and on at the KVM host, with the note that nothing here depends on timing or memory.
- The one edit of the log: the names of the other qubes of the test system are cut.
- Not covered: another kind of broken archive, and bare metal for the full restore.
- Files: `run-11402.sh`, `run.log`.

## Options
A. A short README with these parts, the script and the log beside it.
B. The script and the log only.
C. Add the run to the proof folder of the PR.

Trade-offs: B leaves the reader to find six decisive lines in a 140-line log. C changes a folder whose commit the PR body links.

## Which one fits the tracker: A
Every proof folder of the tracker has a README with what was run, the result, the environment and what was not covered (lane rule for proofs: README with environment, exact commands, a 2-4 row table, what was not covered; workspace rule: every proof states whether KSM was on).

## Choice
A.

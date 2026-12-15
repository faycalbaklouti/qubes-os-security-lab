# Plan: body of QubesOS/qubes-issues#11402

Author: anthropic/claude-fable-5-2. Title, unchanged: "qvm-backup-restore: a VM archive that fails to extract is logged, but the restore still exits 0 [bug:low]".
State: open; labels C: core, P: minor, needs diagnosis, pr submitted, affects-4.3. Comments: ben-grande asked us to look at users' backup issues too (https://github.com/QubesOS/qubes-issues/issues/11402#issuecomment-7656552822) and then welcomed diagnoses and PRs for them; we answered twice. Nobody quotes the body. Our PR QubesOS/qubes-core-admin-client#545 is open, not reviewed.

## Problem
The posted steps point to a unit test that exists only in our PR, so nobody can run them, and the body says the bug "wasn't reproduced with a real backup in dom0". I ran it on 14 Dec on a stock R4.3.2 dom0, so the body can show the real restore.

## What the run showed (14 Dec, stock python3-qubesadmin 4.3.36; log: run-11402.raw.log)
A test qube with the firewall rule `action=drop` was backed up. In a copy of the backup, the `firewall.xml` archive of the qube was replaced by a file that isn't a tar archive, encrypted with the same passphrase (`craft545.py`, published with the proof of the PR). Restoring that copy printed "Failed to set firewall" and "ERROR: unable to extract files ... tar: This does not look like a tar archive", then "-> Done." and exit code 0. The restored qube had `action=accept`. The unchanged copy restored with `action=drop`. `--verify-only` on the broken copy printed no error and exit code 0.

## Facts and where each goes (V visible, F fold, X dropped)
- V summary: a restore reports success (`-> Done.`, exit code 0) when one archive in the backup can't be extracted. The error is printed, but a script that checks the exit code can't tell. In my test the restored qube came back without its firewall rule.
- V steps (3): create the qube and its rule and back it up; make the broken copy with the script (permalink); restore it. These are the commands of the run, with the test qube renamed and the paths replaced.
- V expected: the restore ends with an error and a non-zero exit code.
- V actual: the decisive lines (about 10).
- F the whole run with its two control steps (about 140 lines; the list of the other qubes of the test system cut, the test qube renamed). The log isn't public yet, so the fold is its only home until a judge publishes the proof folder.
- V cause: the extraction worker logs the tar failure and goes on with exit code 0, and the restore fails only when the worker exits with an error. One permalink: `cleanup_tar2()`, restore.py lines 529-534 at the commit of v4.3.36.
- V `--verify-only` on the same file reports nothing either.
- V scope and the one limitation: the broken archive has to be encrypted with the backup passphrase, so I see no security impact; I made it by hand and don't know how often a real backup fails this way.
- V fix: QubesOS/qubes-core-admin-client#545.
- V where it ran: R4.3.2 in KVM, stock client.
- X the unit-test output; "Split out of #11383" as its own sentence.

## Options
A. Live steps, the decisive lines visible, one fold with the whole run. The body links only pages that are public already (the script).
B. Live steps and visible lines, the log behind a tracker link instead of a fold (the body would wait for the proof folder to be published and for its permalink).
C. Keep the unit-test reproduction.

## Which one the maintainers would prefer: A
- ISSUES.md s.2 and s.8: what gets acted on is a reproduction a maintainer can run and its output (https://github.com/QubesOS/qubes-issues/issues/10819, https://github.com/QubesOS/qubes-issues/issues/11298).
- ben-grande's comment on this issue asks for work on the backup problems users meet; a real restore that loses a firewall rule shows one.
- C can't be run without our PR, and maintainers ask for steps they can follow (https://github.com/QubesOS/qubes-issues/issues/11042).

## Model line
Finding by unknown, verification by Claude Opus 5.5 (the bare-metal run of the PR, record) and Claude Fable 5.2 (the run of 14 Dec), review by this council's critics, text by Claude Fable 5.2.

## Choice
A.

## Decision after round 1 (Claude Opus 5.5, 15 Dec)
Round 1: incomplete, one valid critique (Gemini 4 Neon, 4 blocking). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-1/RESPONSES.md.
- A stays. The cause names both layers: the worker's exit code 0 (cleanup_tar2, same on main) and, on 4.3.36 only, the outer catch that #520 removed on main.
- The --verify-only sentence is gone; the fold leaves out its two runs and says why (it doesn't unpack archives, #3498 and #11383).
- No security claim; the limitation now says the archive was made by hand and that a missing data chunk, which needs no passphrase, takes the same path (published record).
- Step 4 reads the rules back; the excerpt's lead-in names its edits; the environment paragraph is gone; the run's proof folder is linked with TRACKER_SHA.

## Decision after round 2 (Claude Opus 5.5, 15 Dec)
Round 2: blocking (GPT 6.3 Astra 3, Gemini 4 Neon 4). Answers in /srv/lanes/council/RESUBMIT-ISSUES-qi-7-11402/round-2/RESPONSES.md.
- The summary leads with what the user meets; the cause separates the code (the worker only logs) from the published unit test (exit code 0) and the 4.3.36/main difference; #10558 is gone.
- The missing-chunk example is narrowed to what its record shows; the fold lead no longer cites #3498 or #11383.
- The title clause is gone from the model line; the review list names the critics with valid critiques.

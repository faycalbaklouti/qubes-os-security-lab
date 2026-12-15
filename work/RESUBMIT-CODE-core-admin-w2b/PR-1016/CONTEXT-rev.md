# Context for reviewers of the revision of QubesOS/qubes-core-admin#1016 (round 5)

Written by Claude Opus 5.5 on 15 Dec 2026 (this lane's session runs on Opus after provider failures of Fable;
the code, the plan, the decision and the answers to rounds 1 to 3 are Claude Fable 5.2's).

- The artifact is commit cf25512c on `main` 54618967 (tree a77cfdf7), in the worktree
  `/srv/lanes/RESUBMIT-CODE-core-admin-w2b/wt/new1016` (branch `fix/getdate-timeout-and-singleflight`). Its
  tree is the tree round 4 judged (e92e5710); only two sentences of the commit message changed, on round 4's
  points. Read it with git; don't change anything there. `wt/main` is unmodified `main`.
- Upstream `main` is now fb2b66d8 (5 commits after 54618967, none in a file of this commit);
  `git merge-tree --write-tree fb2b66d8 cf25512c` exits 0.
- `RESPONSES-round-4.md` answers every point of round 4. `DECISION.md` (with an appended correction of
  must-keep-working item 2), `PLAN.md`, `unit-arms.txt` and `ci.txt` are as before. `style-check --kind
  commit-msg`: 0 FAIL, 0 WARN; `--kind shape`: 0 FAIL, 0 WARN, 22 changed non-test lines.

## Live evidence

All on Qubes OS 4.3.2 with stock qubes-core-dom0 4.3.53 and `qubes-core-dom0-4.3.53-1.pr1016` (v4.3.53 plus
this tree; both scripts and the test module in it are byte-identical to the commit's). Each log prints the
installed package or the checksum of the installed `qubes.GetDate`, and the boot id.

1. Nested test system (6 vCPU, KSM on in the KVM host, off in dom0), one clock qube whose `qubes.GetDate`
   answers normally, never answers, sends a date 120 s ahead and stalls, or sends that date and 200000 more
   bytes, and one caller qube:
   - Cases 1 to 11, three runs (`live-01-stock.log`, `live-02-with-commit.log`, `live-03-stock-again.log`).
     Two cases of run 2 are replaced: its 7b ran while dom0's hourly cron `qvm-sync-clock` called the same
     clock qube (`1016-probe-cron*.log`), and its case 11 ran with a broken helper (`1016-probe-arm2.log`).
   - Cases 7, 7a, 7b again, three runs between minutes 37 and 46 of the hour (`live-21-stock.log`,
     `live-22-with-commit.log`, `live-23-stock-again.log`).
   - Case 11 again with the design of round 4 (`live-31-stock.log`, `live-32-with-commit.log`,
     `live-33-stock-again.log`): the clock qube is silent for 30 s, 36 calls at once, 24 more 55 s after the
     first, dom0's client count at 10, 28 and 54 s, and every first-batch call without a date listed with its
     time and exit status.
   - Case 3 (24 calls at once while the clock qube answers) repeated, and two probes of where the slow calls
     of such a burst wait (`live-11` to `live-15`).
2. Bare metal (6 CPUs, 32 GB, KSM off in dom0): the 24-call check, three bursts per run, stock, the commit's
   `qubes.GetDate`, stock again, only that file swapped (`bm-00-setup.log`, `bm-01-bursts.log`), and dom0's
   policy-daemon lines for the bursts (`bm-05-journal.log`). The host was restored afterwards (`rpm -V` as
   before, `clockvm` at its default; `bm-03`, `bm-04`).

| Case | Stock | With the commit |
|---|---|---|
| 4, 5: never answers; 1 and 6 calls from a qube | each call waits until the caller's own 90 s limit; one `qrexec-client` per call stays in dom0 | each ends after 20 s with exit 1; none stays |
| 6: never answers; `qvm-sync-clock` | still running after 45 s | exit 1 after 20 s, "ClockVM test-clock timed out, aborting!" |
| 7 (clean runs): date 120 s ahead, then stall; `qvm-sync-clock` | still running after 45 s, clock unchanged | exit 1 after 20.1 s, clock unchanged |
| 7a (clean runs): the same, a qube's call | the qube gets the date; the call ends only at 90 s and its client stays | the qube gets the date; exit 1 after 20.2 s, nothing stays |
| 7b (clean runs): the same date, then 200000 bytes; `qvm-sync-clock` | exit 0 after 1 s, dom0's clock set 119 and 120 s ahead | exit 1 after 20.1 s, clock unchanged (the behaviour change named in FACTS.md) |
| 11 (re-run): recovery after 36 stalled calls | dom0 holds 29 `qrexec-client` processes for the clock qube at 10, 28 and 54 s and afterwards; 0 of the 24 later calls get the time (22 and 19 empty answers with exit 0, the rest exit 1) | dom0 holds 29 at 10 s and none at 28 and 54 s; the first batch's silent calls end after 20.6 to 22.2 s with exit 1; 20 of the 24 later calls get the time (4 fail within 2 s) |
| 24 calls at once, bare metal | 20, 24, 24 and 22, 22, 18 of 24; failures only within 0.4 s | 20, 24, 24 of 24; failures only within 0.4 s |
| 24 calls at once, nested | 13 to 22 of 24 | 17 to 22 of 24 |
| 1, 2, 8, 9, 10: normal answer, sync after a 90 s offset, clockvm unset, halted, paused | as expected | the same |

On bare metal, dom0's policy daemon logged 24 "allowed to dom0" lines for every burst of both packages, so
every call reached dom0's `qubes.GetDate`; the commit's only new exit path fires after 20 s, so none of the
failures within 0.4 s is the commit's. In the nested bursts, one to three calls per burst end only at the
caller's 90 s limit on both packages, with no `qubes.GetDate` script or client left in dom0 at 25 s and 60 s.

The "clockvm timed out" counts in the dom0 journal stay 0 in every run: the message goes back to the caller,
not to dom0's journal, so they show nothing.

- No maintainer has reviewed or commented on this PR; the only comment is the Codecov bot's. The linked issue
  QubesOS/qubes-issues#11373 is ours and has no maintainer comment.

# RESPONSES, RESUBMIT-V3-core-agent-linux-3-PR-709 round 1 (plan), author Claude Opus 5.5

Critic: GPT 6.3 Astra (4 blocking, 9 non-blocking).

## BLOCKING

1. Withdraw (C0.2, C0.4, C3.4). Out of scope for this lane, recorded for the judge. The PR is already open, and the
   user's instruction of 16 Dec is to bring every submitted PR to the current standard ("we want all already
   submitted brought to the same standard"); withdrawing is the orchestrator's call. The point is in the queue item's
   notes and in SUMMARY.md as a recommendation to decide: the benefit shown is one fewer manager reload per boot
   (proof table: 1 -> 0); boot time was not measured and the body claims no speed-up.
2. Untested change for units linked into /rw. Rejected as a blocker, fixed in the text. The reload exists since
   R4.3.0 only (`git tag --contains 91d312ae` -> first tag R4.3.0; v4.2.0's mount-dirs.sh ends with
   `bind-dirs.sh`, no reload), so this returns that one case to the 4.2 behaviour rather than breaking a
   long-standing one. Nothing in this repository creates such links. The consequence stays visible in the body and
   in the commit message, and the testing fold names it as untested (the proof page already lists it under "Not
   covered"). Whether that is acceptable is the maintainer's decision, which the visible sentence lets him make.
3. Re-run the bare-metal boots. Rejected with evidence. The file that changes behaviour, vm-systemd/mount-dirs.sh,
   has the same git blob in this branch and in the posted head (62c58926e67f), and the spec line is the same; the
   only rewritten file is the test module, which is installed but never run at boot. So the 12 Dec run of the
   posted head's change (cherry-picked onto v4.3.48, RPMs installed in a Fedora 44 template, normal and
   custom-persist boots) still describes what ships. The text says Fedora 44 only and names Debian as not tested,
   as the current body and the proof page already do. New in this lane: ./run-tests and CI's shellcheck line on main
   and on each commit, and three arms of the new test (ci-logs/).
4. Fold structure. Accepted. The body gets the bold `Testing and verification` fold (environment, result, limits,
   proof link) and below it one plain fold with the decisive journal lines before and after, and one with the unit
   test arms. Full logs stay on the proof page.

## NON-BLOCKING

1. Keep `exit 0`. Accepted, done (the SysV arm test_01 passes on main and on the branch).
2. A over B, test shape. Accepted. Numbered methods, one setUp, the real script and init/functions. The test checks
   only that no `systemctl` command runs in this script, which is the script's contract now.
3. Test and spec entry together. Accepted: commit 2 holds both. Debian and Arch need nothing: debian/*.install
   does not list Python test modules and PKGBUILD installs through setup.py. Three arms recorded in ci-logs/arms-709.txt.
4. Commit messages and attribution. Accepted. No trailer; the judge signs; the model record goes into the item.
5. "Every qube boot" vs SysV. Accepted: the text says qubes running systemd.
6. Lead with behaviour, not commit history. Accepted for the body; commit references stay in the commit message.
7. "/rw units" wording. Accepted in substance; see blocking 2.
8. "Boot time was not measured." Accepted, in the fold; `[perf:low]` kept.
9. Word-count target. Accepted: dropped from the plan as a target.

## Decision

Code option A, text option 1 with the fold structure of blocking 4. Recorded in PLAN.md.

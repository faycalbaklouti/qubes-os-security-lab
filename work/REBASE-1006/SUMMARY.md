# REBASE-1006: QubesOS/qubes-core-admin#1006 rebased onto main

Status: done. #1006 is rebased onto main `e4f81ba1` and re-proven on bare-metal Qubes OS 4.3.2 (KSM off). The judge
item is `JUDGE-QUEUE/items/REBASE-1006-revision.json` (kind `pr-revision`): force-push of two unsigned commits, a
body replacement and a two-sentence reply. Nothing was posted, pushed or mailed by this lane.

Paths below are relative to this lane dir (`/srv/qubes-lab/runs/completion-20261212/REBASE-1006/`). `proof/` means
`proof-for-publish/QubesOS__qubes-core-admin__1006-rebased/`.

## What I found

- Main does not already do what #1006 does. With four test qubes and 22-26 GiB free, main rebalanced 762 and 770
  times per 240 s and wrote 3,812 and 3,860 `memory/target` values, none of them new (`proof/raw/run1/logs/run.log`,
  `proof/raw/run1/target-value-changes.txt`). So I rebased instead of drafting a closing note.
- The thread has nothing new since ben-grande's 10 Dec review (split the commits, readable texts, one inline question
  that was answered). API re-check at 11:46:58 UTC: head `8b194aea`, `mergeable_state` dirty, no comment, review or
  review comment after our 10 Dec reply, and only our own events in the timeline (`logs/gh/final-*.json`). Upstream
  main was still `e4f81ba1` at 11:21 UTC (`git ls-remote`).
- The conflicts were with ben-grande's reboot reservation (`7b50ef36`) and number separators (`4db39d6c`). The
  rebase keeps the reservation: `del_domain()` still returns early for a reserved domain before #1006 drops its
  per-domain balance state (`logs/notes/range-diff-8b194aea-to-556875ea.txt`).
- The rebase needed two behaviour changes in commit 2, both covered by new tests:
  - A successful `claim` (restart after a reboot) sets `got_memory` like a memory request, so a postponed balance
    waits until XSWatcher has added the restarted qube. Without it, `test_020_domain_list_refresh_only_after_memory_for_new_domain`
    fails (`logs/unit/unit-recheck.log`).
  - The postponed balance also runs when a reboot reservation expires. On the first rebase (`2b7c0adc`), an unclaimed
    reservation on an idle host was still held about 75 s later, because #1006 removed the frequent balances that
    used to release it (`proof/raw/run3/logs3/run3.log`, `X rbprfix-idle-2`). With the timer it is released 15.0 s
    after the save in 3 of 3 tries (`proof/raw/run4/logs4/run4.log`). The two new tests fail on the first rebase's
    code (`logs/unit/unit-recheck.log`).
- Main's own reboot path doesn't reach qmemman: `_domain_stopped_coro()` calls `self._check_reboot_counter()`,
  which doesn't exist (`git grep` on `e4f81ba1`: call at `qubes/vm/qubesvm.py:1952`, only
  `_check_and_increment_reboot_counter` defined at 1983), and `save_mem()` compares an int domid with a str one
  (`proof/unit/main-reboot-bugs-unit.txt`). On a reboot the qube is not started again and its old domain stays in Xen
  (`proof/raw/run3/logs3/run3.log`, `B rbmain`). This is outside #1006; see "Follow-up".
- Commit 1 still cherry-picks cleanly onto release4.3 (`d092db8b`); commit 2 conflicts there in `systemstate.py` and
  `qmemmand.py`, because release4.3 has no reboot reservation (checked in a throwaway worktree this session).

## Decisions and why

1. Commit 2 got a shorter message (body 32 to 20 lines; the reviewed head had 26), because ben-grande asked on 10 Dec
   for readable commit messages. Its tree is unchanged: `556875ea` has tree `1f3fc017`, the tree built and tested as
   `c8ec85a1` (`git diff c8ec85a1 556875ea` is empty). Commit 1 (`d5ecd3e8`) is unchanged.
2. I did not run another count window on perf3bm in this session. The final tree differs from the first rebase only
   in the reservation-expiry timer, run 4 measured the final tree in the same setup (0 rebalances, 0 writes, 779
   meminfo updates), and three other lanes' qubes were running on the host, so restarting qubesd for a duplicate
   window would have disturbed them for little gain. The proof says which window ran which build.
3. The PR body is a full replacement. The live body describes head `8b194aea`, a 13-qube run on the old base, "both
   commits cherry-pick cleanly" and "Conflicts with #810", all stale now. The new one follows the 14 Dec description
   budgets: 223 visible words, one 2-row table, four folds (one per run plus unit/CI). Lab qube names, release tags and
   the host name are mapped to short names in the folds (`proof/README.md`, "Environment").
4. A reply is planned because commit 2 changed in behaviour, not only in conflict resolution (`revision/reply.md`,
   two sentences).
5. The main reboot-path bug is kept out of #1006. The PR body names it in one sentence, because it explains why the
   reboot test needed a test-only patch on both builds.

## Evidence

| Claim | Where |
|---|---|
| Commit 1: 15 qmemman tests pass on main; commit 2: 48 pass | `logs/unit/unit-recheck.log` (11:24 UTC today) |
| Commit 2's tests: 33 fail with main's qmemman code, 2 with the first rebase's, 1 without the `claim` line | same file |
| Full suite: main 415 passed, final head 456 passed, the same 790 container failures on both | `logs/unit/unit-arms-v2.log`, `logs/unit/full-tests-*.fails` |
| pylint 4.0.5 10.00/10 with 0 messages, black 26.5.1 clean, mypy 1.18.2 clean | `logs/unit/unit-recheck.log`, `logs/unit/unit-arms-v2.log` |
| Rebalances per 240 s: main 762, 770; final tree 0; first rebase 1, 1 | `proof/raw/run1/logs/run.log`, `proof/raw/run4/logs4/run4.log` |
| 85% starts 3 of 3 on both; 130% refused on both; pressure without OOM kill on the branch | `proof/raw/run3/logs3/run3.log` (main), `proof/raw/run4/logs4/run4.log` |
| Reboot with the test-only patch: restart after 4.6 s main, 4.1 s branch | same two files |
| Unclaimed reservation released: main 26.4, 20.7, 15.4 s; branch 15.0 s three times | same two files |
| Installed files match the commits | `proof/README.md` table; `now:` lines in the run logs |
| Stock packages restored, `rpm -V`, `qmemman.conf` and qube properties as before | `logs/perf3bm/SWAP-REBASE-1006.log` (END lines), `proof/raw/run4/rpmV4.after`, `proof/raw/run4/props4.after` |
| Bundle and patches reproduce the tested trees | `revision/push.md` (sha256), `git am` check this session |

## Proof to publish

`proof-for-publish/QubesOS__qubes-core-admin__1006-rebased/`: `README.md` (results, must-keep-working list, unit
table, builds with file hashes, environment, name mapping, not covered), `traces.md` and `tested-paragraph.md` (the
PR-body folds and paragraph), `raw/run1`, `raw/run3`, `raw/run4`, `scripts/`, `build/`, `unit/`. Not published yet, so
there is no permalink; `revision/pr-body.md` has `<PROOF_URL>` for the judge to fill.

## Follow-up (not queued)

`followup-main-reboot-path.md`: on main (`e4f81ba1`, also after ben-grande's `0958ccbc`), a qube that reboots itself
is not started again and its memory stays held, when libvirt reports the reboot reason (qubes-core-libvirt patch
0020, R4.4). Three small bugs, a 3-line fix used only for testing here, no upstream report found on 14 Dec. The
orchestrator decides whether a lane reports it.

## Lab resources

Removed: the nine `e2e-rebase-1006-*` qubes and the test RPMs on perf3bm (`/root/e2e/REBASE-1006/cleanup.log`), and
the two build containers on aws2. perf3bm was left with stock packages, qubesd and qmemman active, no suspended
device-mapper device and no lvm process running (checked 11:44 UTC). No lock is held. Logs and scripts stay in
`/root/e2e/REBASE-1006/` (13 MB).

## Runs and models

Run 1 (06:31-06:52 UTC) stalled at its next package swap: qubesd was restarted mid volume commit and the vm-pool thin
pool was left suspended; `dmsetup resume` of the pool fixed it at 09:59 (`proof/raw/run1/logs/recovery.log`). Runs 3
and 4 wait for storage to settle before each swap. Run 2 was a queued script that never ran.

This session ran on `anthropic/claude-opus-5-5`. Earlier sessions also used it, partly through the ai-gateway route.
The transient fallback `ai-gateway/gemini/gemini-4-neon` handled 06:24-06:31 UTC (it launched run 1 on perf3bm,
checked the lock and read two skill files) and six short text-only turns between 07:20 and 09:28 UTC.

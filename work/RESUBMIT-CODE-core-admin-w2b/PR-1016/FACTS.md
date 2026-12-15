# QubesOS/qubes-core-admin#1016: facts for the text

First version by Claude Fable 5.2 on 14 Dec 2026 (`ref/fable-versions/FACTS-1016-fable-2036.md`). This version
by Claude Opus 5.5 on 15 Dec 2026, in a session the writer gate started on Opus 5.5 because Fable 5.2 and 5.1
weren't answering. It keeps Fable's lines where they still hold and fills in the live runs, each number checked
against the raw logs. It replaces the version written at 03:28-03:58 UTC in an availability-fallback turn.
Each line is one fact; the prose step decides what is visible. `<PROOF_URL>` stands for the tracker permalink
of `proofs/QubesOS__qubes-core-admin__1016/README.md` once the judge has published the folder
`proof-for-publish/QubesOS__qubes-core-admin__1016/`.

This is not a security item: the effect is denial of service only, which Qubes OS doesn't classify as a
security issue. The kind sweep of 14 Dec kept `bug`.

## The D1 list

1. Symptom: if the clock qube (the qube set as `clockvm`) accepts a time request and never answers, dom0
   waits for it forever. Every time request from a qube then leaves a `qrexec-client` process in dom0, and
   `qvm-sync-clock` in dom0 never finishes. Once about 30 such requests are held, other qubes don't get the
   time either, even after the clock qube answers again: on stock, 36 requests to a clock qube that stayed
   silent for 30 s left 29 `qrexec-client` processes in dom0, and none of 24 later requests got the time (two
   runs).
2. Who and when: a system whose clock qube stalls, because it is broken or compromised. By default the clock
   qube is sys-net. Any qube may ask for the time (`qubes.GetDate` is allowed for every qube except those
   tagged `anon-vm`), so the processes pile up with each request. Qubes OS 4.3 has the same two scripts as
   `main`.
3. Cause: `qubes.GetDate` in dom0 and `qvm-sync-clock` wait for the clock qube's answer without a time limit.
4. The change: both give up after 20 seconds. They kill their `qrexec-client`, print one line and exit 1.
   `qvm-sync-clock` now waits before it reads, so on a timeout it exits without setting the clock. One commit,
   +118 -1 in 5 files: 22 changed lines in the two scripts, a new test module with one test per script (95
   lines, 19 of them the license header), and its `load_tests` and `%files` lines.
5. Why this design (only if a maintainer would ask):
   - 20 seconds: `qrexec-client` itself gives up after 10 seconds when the clock qube's agent doesn't connect,
     and then cleans up. A shorter limit in the scripts would kill it before that. The rest is for the
     answer, which is one `date` call.
   - No lock. The earlier version of this PR passed requests to the clock qube one at a time; in our run of
     12 Dec, 60 simultaneous callers then waited up to 41 s. Marek's c421dc2a (2015) had a lock in
     `qvm-sync-clock` for the same hang, and the clock synchronization rewrite of 2017 (6da06d42) dropped it.
   - `qvm-sync-clock` keeps reading at most 36 bytes, which bounds what an untrusted clock qube can send.
6. Verification:
   - Live, 14 and 15 Dec 2026, Qubes OS 4.3.2, one dom0 boot: stock `qubes-core-dom0` 4.3.53 and the same
     version built from the repository's spec with the commit (both scripts in it are byte-identical to the
     commit's), in three runs (stock, with the commit, stock again), and two more sets of three runs for the
     stall cases away from dom0's hourly clock sync and for the recovery case. `<PROOF_URL>`. The one example
     for the visible text:

     | Clock qube accepts the call and never answers | Stock 4.3.53 | With the commit |
     |---|---|---|
     | One call from a qube | waits until the caller gives up at 90 s; its `qrexec-client` stays in dom0 | exit 1 after 20 s; nothing left in dom0 |
     | `qvm-sync-clock` in dom0 | still running after 45 s | "ClockVM test-clock timed out, aborting!", exit 1 after 20 s |
     | 24 calls 55 s after 36 stalled ones, once the clock qube answers again | 29 clients still in dom0; 0 of 24 get the time (two runs) | no client left in dom0 at 28 s; 20 of 24 get the time |

   - The recovery case, three runs (clock qube silent for 30 s, 36 calls, 24 more 55 s after the first): no
     call of the first batch got a date in any run. With the commit dom0 held 29 clients at 10 s and none at
     28 and 54 s; 22 first-batch calls ended after 20.6 to 22.2 s with exit 1, 3 at the caller's 90 s limit
     and 11 within 3.4 s. On stock dom0 held 29 clients at 10, 28 and 54 s and afterwards.
   - The same on both packages (must keep working): a normal answer with and without `+nanoseconds`;
     `qvm-sync-clock` corrects a 90 s offset of dom0's clock; clockvm unset; clockvm halted (dom0 answers with
     its own time); clockvm paused (`qrexec-client` gives up by itself after about 10 s, before the new limit);
     no "unhandled exception" in the qubesd journal.
   - 24 calls at once while the clock qube answers: with the commit the number served stays within the range of
     the stock runs. On bare-metal Qubes OS 4.3.2 with KSM off in dom0, 20, 24 and 24 of 24 on stock, 20, 24
     and 24 with the commit and 22, 22 and 18 on stock again; every failure ended within 0.4 s with exit 1, and dom0's policy daemon allowed
     all 24 calls of every burst. On the nested test system 13 to 22 of 24 on stock and 17 to 22 with the
     commit; in 11 of those 12 bursts some calls waited until the caller's 90 s limit, with no script or
     client left in dom0 at 25 s on either package.
   - Unit, on the final commit: both tests pass with the commit, fail with the two scripts from `main`
     ("SystemExit not raised"), pass again. Two mutations fail: without the kill, and with the read before the
     wait. They run in a plain clone, in a git worktree and from inside another checkout. They are skipped
     ("outside the source tree") when only the `qubes/` package directory is present, as in the installed
     package, both when run from `/` and from inside a git checkout. In dom0 the installed
     package of the live run, with the earlier skip condition, skipped them too.
   - CI's commands on the final commit: black, pylint (10.00/10, no message) and mypy as on `main`.
     The full unit suite, with CI's command in plain clones, has the same 50 failing tests on `main` 54618967
     and on the commit: storage and pool tests that need loop devices, LVM, btrfs or sudo, which the container
     lacks. The commit adds its two tests to the passing ones (1073 on `main`, 1075 with the commit). pylint
     reports the same 7 messages for the two scripts on `main` and on the commit (CI doesn't lint them).
7. Limits:
   - The commit doesn't limit how many requests wait at the same moment. dom0 serves about 31 such calls at
     once (33 grant pages each against a limit of 1024); QubesOS/qubes-core-admin-linux#253 is about that
     limit. So #11373 isn't fixed by this PR alone.
   - Changed behaviour: a clock qube that sends a date and then more than a pipe buffer of data now runs into
     the limit, and `qvm-sync-clock` doesn't use the date. On stock it took the first 36 bytes (case 7b: stock
     set dom0's clock 119 to 120 s ahead; with the commit the clock stayed unchanged).
   - An answer slower than 20 s now fails in both scripts with exit 1, where stock waited for it. A normal
     answer took about 0.5 s in every run.
   - `qubes.GetDate` still passes on whatever the clock qube sent before the limit: a qube whose call times
     out can get a date together with exit 1 (case 7a).
   - The clock qube's own stalled service process keeps running when dom0 kills its client, as on stock.
   - A real suspend and resume, after which every qube asks at once, wasn't run. The bursts of 24 and 36
     simultaneous calls stand in for it.
   - With `clockvm` set to dom0, `qubes.GetDate` still fails as on `main` (a bug in qubesadmin; tracker note).
     The first commit of the PR of 12 Dec worked around it and is gone.
8. References: `QubesOS/qubes-issues#11373` as a bare line in the commit message, not `Fixes`. Related:
   QubesOS/qubes-core-admin-linux#253. 4.3: same code; the commit cherry-picks onto `release4.3` (d092db8b)
   and v4.3.53 without a conflict.

## State of the branch

- New commit `074da4904e891eb9ab31f242b1dc4789cdcc3574` on `main` 54618967, tree
  `8e99ab47c6b7a3ba9fb8089619dd075f93744a87`. It replaces the PR's two commits (`b70dffeb`, `d70e16bf`) with
  one force-push. Upstream `main` is at fb2b66d8 (checked 15 Dec 12:09 UTC); its five new commits touch none of
  the five files, and the commit merges onto it without a conflict.
- `git diff --shortstat` against the base: 5 files, +184 -5 for the PR today; 5 files, +118 -1 for the
  revision.
- The live runs used a package with an earlier version of this commit (e92e5710, tree a77cfdf7). Its two
  scripts are byte-identical to the final commit's; the final commit changes only the message and the
  test module (the condition under which its tests are skipped, with its comment).
- PR title after the push: the commit subject plus the tag, "Stop waiting for a clockvm that never answers
  [bug:mid]". The priority was set for the version with the lock; the priority judge should look again, and
  the issue's tag has to match.
- No review and no comment by a person on the PR (one Codecov bot comment) or on the issue (checked 15 Dec
  12:09 UTC).

## Corrections other texts need

- The PR body of 12 Dec describes the lock, the 60-caller result of the lock version and the dom0 clockvm
  workaround. All of it is replaced; no 60-caller result may be claimed for this revision.
- QubesOS/qubes-issues#11373 (ours): its title ("has no lock or timeout ...") and its Expected section
  ("serializes proxied calls behind a lock with a finite timeout") ask for the design this revision drops,
  and its traces come from the lock version. The issue should state the problem (a stalled clock qube keeps
  `qrexec-client` processes and grant pages in dom0, and other qubes stop getting the time; dom0 should stop
  waiting after a bounded time), say which part #1016 and core-admin-linux#253 each cover, and show the new
  run.

## Models (for the model line)

| Step | Model |
|---|---|
| finding | not recorded (the attribution record names no session) |
| patch | Claude Fable 5.2 (the two scripts and the tests, e92e5710 of 14 Dec); Claude Opus 5.5 (the tests' skip condition and its comment after council rounds 7 and 8, and the commit message as it stands, 074da490; an availability-fallback turn on Opus had reworded the message once before, cf25512c); the commits it replaces were written by Gemini 4 Carbon |
| verification | Claude Fable 5.2 (unit arms, CI, the first live set and its scripts); Claude Opus 5.5 (the later live sets, the bare-metal bursts, the probes and their scripts, in the availability-fallback turn of 15 Dec 03:09-04:04 UTC, checked again in the writer-gate sessions; the final-tree unit arms, CI's lint and the full suite in a writer-gate session) |
| review | council RCW2B-1016: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (rounds 1 to 10; the last, a shape round on tree 8e99ab47, by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, all `ship`; rounds 6 and 9 ended before their result); the reviews of 11 Dec on the old commits were by Claude Fable 5.2 and Gemini 4 Carbon |
| text | to be written; the current body is by Gemini 4 Neon |

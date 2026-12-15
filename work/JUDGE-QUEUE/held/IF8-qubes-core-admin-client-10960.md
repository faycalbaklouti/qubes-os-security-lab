# IF8-qubes-core-admin-client-10960: held for spacing only (all quality gates passed, ready to post)

Item: new PR to QubesOS/qubes-core-admin-client for QubesOS/qubes-issues#10960 (audio stays broken in running qubes after `systemctl restart lightdm.service`). Judge: JQ-IF8, 2026-12-13, about 01:30 UTC. Nothing was posted or pushed.

## Decision

Not posted now, to space it out. We opened QubesOS/qubes-core-admin-client#547 and #548 at 00:35 UTC today and #546 yesterday at 16:58 UTC, and JQ-IF7 already scheduled IF7-8188 for 2026-12-14T00:40Z. None of our 9 open PRs in this repo has any maintainer activity yet (no comment, review or label from anyone else). The user's 00:25 UTC question to marmarek in the status room is still unanswered. marmarek has said that a flood of minor PRs is a denial of service on review (qubes-vmm-xen#230).

Re-queued as /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/IF8-qubes-core-admin-client-10960-spaced.json with not_before 2026-12-15T00:40:00Z, 24 h after IF7-8188's slot. It goes before the #10313 item because it hits default setups. Release it earlier only if marmarek answers on Matrix that we should continue. Keep holding if any message from an ITL account asks to stop or slow down.

## Gates

- Gate 1, pass. The issue is open and unassigned, filed by a user (jakoblell, 2026-07-07), labelled `needs diagnosis`, `C: audio`, `affects-4.3`. The only comment is a second user saying the same happens to them (BernhardOnline, linking #11069, an open lightdm-crash issue). The timeline has no PR, commit or assignment, and a PR search for 10960 across QubesOS finds nothing. IF8 is the only claimant in ISSUE-FIX-CLAIMS.txt.
- Gate 2, pass (maintainer view). I checked the root cause in the sources. `create_pidfile()` in qubes-gui-daemon's `pulse/pacat-simple-vchan.c` takes `flock(LOCK_EX|LOCK_NB)` on `/var/run/qubes/pacat.<domid>` and keeps the fd open "also as a lockfile". `cleanup_pidfile()` runs only on normal exit paths, and the file has no signal handling at all. `start_audio()` in `qvm_start_daemon.py` only tests `os.path.exists()`. Probing the lock that pacat-simple-vchan already provides is the general fix. It covers SIGTERM, SIGKILL and crashes, and it matches the daemon's own pidfile locking in `main()`. A SIGTERM handler in pacat-simple-vchan would be a second repo and would not cover SIGKILL. `cleanup_pacat_process()` now leaves a stale file's PID alone instead of signalling whatever reused it, and it no longer throws on an empty pidfile. The code change is +29/-10 lines plus two tests in the file's style.
  - Nits that don't block: the lock probe appears twice (cleanup reads the PID from the fd it probed, which is a fair reason), and the new tests use `asyncio.run()` where the file uses `new_event_loop()`. The full suite shows `asyncio.run()` doesn't disturb later tests.
  - Overlaps: `git merge-tree` finds no new conflict with any open PR except #533 (hippalectryon-0), which also appends tests numbered 090-093 at the end of the same test file. That is a trivial rebase for whichever is merged second, and the body names it. Our #544 touches the same file without conflict.
- Gate 3, pass. The live before/after ran on Qubes OS 4.3.2 (nested lab, dom0 boot_id b654d481): stock `python3-qubesadmin-4.3.36-1.fc41` against the same version rebuilt from release4.3 plus this change. The `qvm_start_daemon.py` hunk is identical on main and release4.3, so the live run exercised this code. Before, the daemon logged `AUDIO process exists. Skipping.` and the recording showed `peak=0 nonzero=0`. After, it logged `Starting AUDIO` and recorded `peak=15000 nonzero=175680`. Regression R1 found no duplicate pacat while one is alive. R3 showed that `qvm-shutdown` still stops a live pacat and removes the pidfile. I re-ran everything that doesn't need the lab on aws4 (Ubuntu 24.04.5, Python 3.12.3, boot_id f5499e3c), logs in /srv/qubes-lab/runs/completion-20261212/JQ-IF8/evidence/recheck-aws4/:
  - The published patch (proof permalink) is byte-identical to the lane's (sha256 13f52409...).
  - `git am` on main 9bd168a gives tree aab64c7f729c704176b9ea9171963208adfc51fd, author and committer faycalbaklouti noreply.
  - With main's code, test_090 and test_091 fail; with the fix the whole `qvm_start_daemon` test module passes.
  - The full suite with CI's command under xvfb-run: main 892 tests OK, with the change 894 OK (same 25 skips and 2 expected failures).
  - pylint 4.2.0 with CI's command on the whole package gives the same messages as main.
  - The code cherry-picks to release4.3; only the test hunk conflicts.
- Gate 4. I checked /tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl at 01:13:58Z and again at 01:27:22Z. It has 10 records, and none from an `:invisiblethingslab.com` sender is newer than 2026-12-13 00:25 UTC (the newest ITL message is @ben's, 2026-12-12 17:58:58Z). The waiter (`matrix_bot.py wait`) and the watch loop were running, and matrix-state.json was updated at 01:13:50Z.

## Priority: [bug:low] (lane planned [bug:mid])

It needs a lightdm restart, which is a recovery step after X or GPU trouble and not normal use. Restarting the affected qube brings audio back. Nothing is lost, and there is no security impact. Every running qube loses audio when it happens, and two users have reported it, but the trigger is rare. The issue's `P: default` comes from the bug template, not from a maintainer.

## Title and body changes

- Title: `qvm-start-daemon: check flock on pacat pidfile instead of file existence [bug:mid]` became `qvm-start-daemon: start audio when the pacat pidfile is stale [bug:low]`, so the title says what changes for the user.
- The cause paragraph now says what the sources show: pacat-simple-vchan removes the pidfile only on a normal exit. It no longer says "exits on SIGTERM". The fix paragraph names qubes-gui-daemon as the home of `pacat-simple-vchan.c`.
- The Tested paragraph is shorter and drops "KSM on at L0" and the internal `if8fix1` package tag from the visible text (both stay in the folds and the proof). It adds the independent full-suite and pylint results.
- The table gets plain row labels and separate R1 and R3 rows. Stock cells for checks that were never run say "not run".
- The after fold now ends after R1 and says in one sentence why the SIGKILL probe in the raw log doesn't count: systemd killed the restarted pacat-simple-vchan together with the transient unit. The jargon note above the trace is gone.
- In the unit fold, pylint's report tables are replaced by the rating line, and the full-suite counts are added. The body also names #533 and offers a release4.3 PR.
- Kept: the lead, the key-lines block, the before fold, the R3 fold, `Fixes QubesOS/qubes-issues#10960`, and `Written with AI assistance.` last. The verbatim traces keep the lab qube name e2e-if8-aud and the package tags so they match the linked logs.

## Ready to post

- Title: /srv/qubes-lab/runs/completion-20261212/JQ-IF8/planned/pr-10960-title.judged.txt
- Body: /srv/qubes-lab/runs/completion-20261212/JQ-IF8/planned/pr-10960-body.judged.md (20,878 bytes, 4 balanced folds, ends with `Fixes QubesOS/qubes-issues#10960` and `Written with AI assistance.`).
- Commit: IF8's unsigned commit 7e98c7c5 in /srv/qubes-lab/runs/completion-20261212/IF8/patches/fix1-10960-main.patch (also in the proof folder). Apply it with `git am` on upstream main 9bd168a with GIT_COMMITTER_NAME/EMAIL set to faycalbaklouti noreply. Check tree aab64c7f729c704176b9ea9171963208adfc51fd, then `git commit --amend --no-edit -S` with C639016166787AC6, and check the tree again. Push to faycalbaklouti/qubes-core-admin-client branch fix/qvm-start-daemon-stale-pacat-pidfile and open against main.
- Before posting, re-check: the issue is still open with no PR; upstream main hasn't moved (otherwise rebase and rerun run.sh); #533 hasn't been merged (if it has, rebase, renumber the tests and drop that sentence); no other PR of ours in this repo in the previous 24 h; the Matrix inbox.

## Backport

No release4.3 PR. The code change cherry-picks cleanly and only the test hunk needs new context, so maintainers can cherry-pick it themselves. The body offers a release4.3 PR.

## What unblocks it

Time (not_before 2026-12-15T00:40Z), or marmarek saying in the status room that we should continue.

# JQ-IF7: judge for IF7-8188-pr and IF7-9855-pr

Status: done (2026-12-13 about 00:55 UTC). Nothing was posted, pushed or mailed, so there was nothing to log with log_action.sh.

| Item | Decision | Why |
|---|---|---|
| IF7-8188-pr (qubes-core-admin-client, fixes qubes-issues#8188) | held for spacing; re-queued as items/IF7-8188-pr-spaced.json, not_before 2026-12-14T00:40Z | All quality gates passed and the judged title/body are ready (planned/). Not posted now because JQ-IF1 opened #547/#548 in the same repo at 00:35 UTC, none of our 9 open PRs there has had maintainer activity, and marmarek has not yet answered the user's 00:25 UTC question. |
| IF7-9855-pr (qubes-core-admin, fixes qubes-issues#9855) | held | The committed TC_10 test test_031 is broken (fails in setup with "snap_on_start specified on 'root' but no volume source set", before and after). Core-admin CI runs the real-ZFS suite, so the PR would be red. The design itself is sound; the unblock steps are in held/IF7-9855-pr.md. |

## Checks run
- Gate 1 for both issues via the GitHub API (state, assignees, every comment, timeline, PR search, ISSUE-FIX-CLAIMS.txt).
- Maintainer-view review against upstream main sources (zfs.py cache/locking/-p paths; qvm_pool tools and Pool.config).
- Open-PR picture: client has 9 open PRs from us (#540-#548), core-admin 19 (#999 and #1006 reviewed and answered, waiting on maintainers). git merge-tree against every open PR touching the same files (client #427/#428, core-admin #939/#957/#970): no new conflicts. Both commits cherry-pick cleanly to release4.3.
- Proof permalinks (tracker 53b2c82c and 248e3967): all files return 200 and are byte-identical to the lane's logs.
- Independent test runs on aws4: TC_01_ZFSPool_solidstate 10/10; TC_10_ZFSPool on real ZFS, CI-style (evidence/tc10-*-9855.log); client pool tests before/after, the full client suite and pylint 4.2.0 (evidence/recheck-8188.txt). Core-admin CI job 18897607741 confirms that CI runs storage_zfs.py with ZFS.
- Gate 4: matrix-inbox.jsonl checked at 2026-12-13T00:51:59Z, looking only at senders ending in :invisiblethingslab.com after 00:25Z: none (the latest ITL message is from 2026-12-12 17:58Z).

## Left in place
- aws4: zfsutils-linux 2.2.2 installed and the zfs module loaded (no pools), plus scratch dir /var/tmp/jqif7-zfs (79M
zfs-2.2.2-0ubuntu9.5; core-admin, core-qrexec and core-admin-client clones and two venvs). Kept so the 9855 rework can re-run TC_10 in seconds; remove with `rm -rf /var/tmp/jqif7-zfs && sudo apt-get remove -y zfsutils-linux`.
- aws: the merge-tree scratch clones under JQ-IF7/work were deleted. On this workstation, /tmp/opencode/JQ-IF7 was deleted after the copy. No signing clone was created.

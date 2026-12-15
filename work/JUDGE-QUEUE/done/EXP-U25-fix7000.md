# EXP-U25-fix7000: done (judge JQ-EXP-U25-ver, 2026-12-14T03:59:23Z)

Posted one review on crass's open draft: https://github.com/QubesOS/qubes-core-admin-linux/pull/246#pullrequestreview-6324499544 (event COMMENT, commit_id 821b1e4718cc, 2026-12-14 03:57 UTC). No new PR: #246 already fixes qubes-issues#7000, so the PR EXP-U25 planned would have competed with it.

- Review body: three sentences of test results, one sentence on how the tests ran, the proof link, then `Written with AI assistance.`
- One inline comment (id 4908161024) on `system-config/00-qubes-ignore-devices.rules`, RIGHT lines 21 to 29 of the PR head, with a `suggestion` block. It renders as "Suggested change". The suggestion changes exactly lines 21 (`ATTR` to `ATTRS`) and 29 (adds `ENV{DEVTYPE}=="disk"`), the same two lines as the tested diff `patches/qubes-core-admin-linux-pr246-suggestion-on-top.diff` (build 1.5.pr246e).
- qubes-issues#7000's timeline now shows the cross-reference from #246 (03:57:10 UTC), the link that was missing.
- Kind and priority: `bug:mid` (no title on a review). Nobody outside dom0 can trigger it, but on Btrfs the stale entry pointed at another qube's private volume.

## Why a review on #246, and why with the inline point
#7000 is a user report (3hhh 2021; emanruse "affects 4.3.0" 2026), open, unassigned, `needs diagnosis`, so it's the kind of work maintainers asked us to prefer. The partition point is a defect introduced by #246's own rule. That is in scope for a review (skill section 0.2; 0b.3 "offer a suggestion there instead of competing"). The user's 4 Dec words behind the "keep defects out of other PRs" rule were "to not flood unrelated issues/PR with unrelated crap" (past-user-messages-pre-1209 #282), and the same day they asked for inline code comments. #246, #805 and #7000 were unchanged since the verifier's read (head 821b1e47, no reviews, only the codecov comment). We had never posted there.

## Every sentence checked against the logs
- Fixes #7000: u25vb-vb05-pr246.txt ARM 4 RESULT, 0 of 4 stale, attach refused.
- Without it, another qube got the victim's private volume: u25vb-vb02v2.txt ARM 1 and ARM 3, 4 of 4 stale, attach rc=0, the marker read.
- #805: u25vb-vb08.txt part B, #246 passes 8 of 9 as written (test_003 fails with every build); u25vb-vb09.txt part 1, test_003 with `udevadm settle` passes for all three fixes and fails for the official package.
- Partitions: u25vb-vb05-pr246.txt D2 to D4 (with #246 the partition of an image under a qube's directory is listed, the whole device hidden); u25vb-vb10.txt (with the suggestion D4 hidden, D3 still listed, test_020 passes, nine pass with the settle change).
- The D3 reason: qubes-linux-utils `udev/udev-block-add-change` lines 145-146 read `/sys/block/${NAME}/loop/backing_file`, which doesn't exist for `loopNp1`.

## Changes against the planned text
- "on a fresh R4.3.2 install on Btrfs" became "on a fresh R4.3.2 Btrfs install in a nested VM" (evidence tier).
- Added "I ran each test alone in dom0, not under the project's test runner." (the verifier's caveat, now visible).
- Inline: "The nine tests still pass with that" became "...(test_003 with the added `udevadm settle`)", so the count isn't misread.

## Gates
1. User report, open, unassigned; the fix PR is someone else's, so we reviewed rather than competed.
2. The suggestion is the smallest change found that keeps all nine of #805's tests passing and hides partitions of qube images again; the marker-file case is stated as remaining (a qubes-linux-utils change, not built).
3. Five builds tested in the nested lab; proof permalink checked (HTTP 200, identical to the lane copy).
4. Matrix inbox checked right before posting: nothing from invisiblethingslab.com after 13 Dec 00:25 UTC.

## Bookkeeping
Appended a correction line for #7000 to ISSUE-FIX-CLAIMS.txt under its lock (the EXP-U25 line said "no fix").

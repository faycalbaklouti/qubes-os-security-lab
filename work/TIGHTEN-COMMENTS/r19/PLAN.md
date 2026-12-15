# PLAN r19: our comment 7688858107 on QubesOS/qubes-issues#8867

## Problem
Our comment of 14 Dec 05:40 UTC answers three people at once: ben-grande's request for a test, rustybird's
`tar --owner` idea and emanruse's objection to touching the files. Half of its 187 words retell
QubesOS/qubes-core-admin#1030, the answer to rustybird comes last in a 30-word sentence, and it ends with the bare
disclosure line. Nobody has replied since.

## Options
A. Change the closing line only.
B. Rewrite: the answer to ben-grande first, with the PR and the test names; then the one reason the chown can go; then
   one clause each for emanruse and rustybird. Leave out what the PR text already says (that a failed backup and the
   summary also change owners; how each test fails on the stock package).
C. B without naming the three people.

## Trade-offs
A keeps the repetition. C is shorter but loses who each answer is for, in a thread where three people raised three
different points. B keeps that at the cost of three names.

## What the maintainers would prefer, with evidence
- ben-grande: "reading descriptions feels like a burden, due to repetitiveness"
  (https://github.com/QubesOS/qubes-core-admin/pull/905).
- qubes-description-quality D5.4: an answer gives the reference first, then one sentence.
- ben-grande's question here: "Can you create a test that would fail if the file is root owned in dom0 user's home
  dir, and backup creation or restoration would fail?"; his doubt: "it might not hold true anymore".

## Choice
B.

## Claims, each with the place a reader can check it
| # | Sentence (short) | Where |
|---|---|---|
| 1 | #1030 adds the test ben-grande asked for | #1030 text: "The new integration tests `test_102_backup_dom0_root_owned_file` and `test_103_backup_dom0_immutable_file`, asked for in the issue"; diff in pr-1030.md |
| 2 | test_102: root-owned file, backup, restore; fails if the owner changes or the restored copy isn't the user's | diff: `assertEqual(os.stat(path).st_uid, 0)` and `assertEqual(os.stat(restored).st_uid, pwd.getpwnam(local_user).pw_uid)`; #1030 text: "`test_102` also fails if restore stops giving the restored files to the user" |
| 3 | test_103 does the same with an immutable file | diff: `chattr +i`, the `i` flag still set afterwards, restored copy owned by the user |
| 4 | Neither passes on qubes-core-dom0 4.3.53, both pass with the PR | #1030 table: "`test_102` / `test_103` \| fail / error \| pass" |
| 5 | the chown dates from 2012 (#492), when qvm-backup ran as the dom0 user and couldn't read root-owned files | #1030 text, second paragraph |
| 6 | qubesd runs tar as root now | #1030 text, second paragraph |
| 7 | a backup then changes nothing in the dom0 home | #1030 text: "so a backup no longer changes anything in dom0's home" |
| 8 | `tar --owner` isn't needed, restore gives the restored files to the user | #1030 text, end of the second paragraph |

Another lane is revising #1030 under the 14 Dec rules. Its recorded decision keeps the tree (same code, same two
tests); only the commit message changes. So these sentences stay true after that push.

## Model record for the last line
The patch, the tests, the test runs and the posted comment: lane REPLY-8867, Claude Opus 5.5 (293 assistant messages,
no fallback), judged by JQ-REPLY-8867 on Claude Opus 5.5. This text: Claude Fable 5.2.

## After round 1 (answers in RESPONSES-round-1.md)
The text now keeps the posted comment's own account of the two tests (no test names, no version) and its two
failure modes, because ben-grande asked for those tests. Claims 2 to 4 of the table above are replaced by: each test
"checks that the original is unchanged and the restored copy belongs to the user" (PR text, third paragraph, and the
diff); "With the chown, the root-owned test failed because the backup changed the owner, and the immutable test failed
because the backup never started. Both passed without it." (PR table: "`test_102` / `test_103` | fail / error |
pass"; the before fold of #1030). The text step of the disclosure names Claude Opus 5.5 too, since most sentences are
the posted ones.

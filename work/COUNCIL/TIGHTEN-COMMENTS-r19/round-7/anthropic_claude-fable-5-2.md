BLOCKING: none

NON-BLOCKING:
- The new sentences 3 and 4 repeat the same noun phrase (T3; also T2). The text reads "and that the restored copy belongs to the user. So it also fails if restore stops giving the restored copy to the user." The phrase "the restored copy ... to the user" appears twice in a row, and a third time at the end of paragraph 2. The facts hold on both trees: in both `pr-1030-live.diff` and `revision-1030.patch`, `test_102` asserts `st_uid == 0` on the original and `st_uid == user_info.pw_uid` on the restored copy, and FACTS records `test_102` failing (`0 != 1000`) with the restore chown disabled. | Replace the fourth sentence with "So it also fails if restore stops doing that."
- The queue condition doesn't say what happens while RESUBMIT-CODE-core-admin-w2d-1030 is still open. The phrase "If #1030 is still on tree 54a5114e" could let a judge apply the round-6 text now and then comment.md after the push. That would be two edits of one comment, the outcome option C was rejected for. | Add to the queue note: "While RESUBMIT-CODE-core-admin-w2d-1030 is open, apply neither text. Apply comment-tree-54a5114e.md only once that item is closed as held or dropped." Keep the tree key, since `--amend -S` changes the commit hash but not tree 131973b2.
- The closing line names text reviewers but not the reviewers of the code the comment describes. The Models table in `revision-1030-FACTS.md` lists code review by GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon (council rounds 1 to 4). | If the full-disclosure rule is read as covering the PR's steps, add "code review by GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon". Otherwise leave it, as in round 6.

Checked and true on both trees:
- "The second checks that its file is still immutable." Both versions of `test_103` assert `b"i"` in `lsattr`.
- "Without the chown, both tests passed. With it, ..." matches the FACTS live table for tree 131973b2. With the stock package `test_102` fails (`1000 != 0`) and `test_103` errors (`CalledProcessError`). With the change, all four tests pass.
- The closing line matches the Models table. It credits Opus for the patch, the first tests and their runs, and Fable for reworking the tests and running them. It correctly leaves out the Gemini 4 Neon work that FACTS says wasn't used.

CHOICE: Option A. Its three sentences are true of the PR today and after the force-push, so the order of the two judge steps can't make the comment false. Only the closing line depends on the push, and the queue condition handles that. It also gives ben-grande the answer to his request (issuecomment-7672282903): which test fails if restoration breaks. Option B is false until the push lands. Option C means two edits of one comment and has a judge writing text. The content checks that A leaves out weren't asked about in the thread.

VERDICT: ready after the non-blocking changes

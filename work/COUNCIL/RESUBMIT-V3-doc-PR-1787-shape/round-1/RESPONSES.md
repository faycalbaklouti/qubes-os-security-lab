# Responses to the shape round, QubesOS/qubes-doc#1787 (round 1)

Author of the answers: Claude Opus 5.5, lane RESUBMIT-V3-doc, 16 Dec 2026. The code is by Claude Fable 5.2 (lane RESUBMIT-CODE-doc); the critic, GPT 6.3 Astra, is from another family than that author and than me.

Result: clean, VERDICT ship, 0 blocking points, on tree `a21020259af9b1281331ed85d577d952d69df073` (`TREE.txt`).

`git diff --shortstat origin/main` before and after this round: `1 file changed, 2 insertions(+), 2 deletions(-)`, unchanged.

| Point (non-blocking) | Outcome |
|---|---|
| Smallest fix: the diff only replaces `*` with `+444` in both examples | Agreed; nothing to change. |
| State ownership: lines 217 and 251 own the permitted port; both needed | Agreed; matches DECISION.md's owner note. |
| Reuse: example 3 (`+445`, line 271) and the permanent binding (`+444`, line 311) already use the exact-port form | Agreed; the change follows them. |
| Removals: delete neither hunk | Agreed; nothing removed. |
| Scope: only the two grants narrow; example 1 no longer shadows `+445` | Agreed; the body says the second effect in one clause at most. |

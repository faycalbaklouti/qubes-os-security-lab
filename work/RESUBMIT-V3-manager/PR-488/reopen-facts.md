# Fact sheet: short comment on QubesOS/qubes-manager#488 asking the maintainer to reopen it

Audience: marmarta (Marta), maintainer of qubes-manager. Plain, calm, 3-4 sentences, no opener or closer, no apology spiral, no defensiveness. She must be able to read it in a few seconds.

What she said when closing the PR (2026-12-15T16:12:45Z): "I am not reading this dissertation, rewrite this in normal, readable, concise manner, I do not want to read a novel."

What we did:
- The PR description is rewritten. It was 557 visible words (65,176 characters with folds); it is now about 200 visible words in the main text, with testing in one collapsed section. (The new description will already be on the PR when she reads this comment.)
- A cleaner version of the code is ready: two commits, the fix first and then the tests in their own commit, and one precautionary hunk removed (escaping the "Failed to fetch template list" box, which isn't needed because that box starts with a constant line). The diff is on the proof page: PROOF_URL
- We did not push that version to the PR branch, because GitHub doesn't allow reopening a closed PR after its branch has been force-pushed. If she reopens the PR, we push it.

The ask: would she reopen #488? Her decision either way is fine.

Leave out: the security details (they are in the description), model names, testing narration, any thanks or apology formula, any "let me know". Do not write a "Written with AI assistance" line; it is added afterwards.

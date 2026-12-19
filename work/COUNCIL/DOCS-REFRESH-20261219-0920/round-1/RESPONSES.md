# DOCS-REFRESH-20261219-0920, round 1: answers

Critic: GPT 6.3 Astra (cut and reader). Result: clean, 0 open reader points. `git diff --shortstat` before this round's changes: 2 files changed, 8 insertions(+), 6 deletions(-); after: the same (one README sentence changed in place).

The reader was shown the cut text (`reader-1/rendered-docs.patch` equals `cut-docs.patch`), not docs.patch. In docs.patch the intro paragraph of UPSTREAM-STATUS.md and its two table rows appear as removed and added only because each is one long line: the paragraph changes only "02:52 UTC" to "02:52 and 09:13 UTC", and the rows only their counts (14 to 15, 53 to 52).

## Cuts

1. "Its author, valpackett, answered that the patch" -> "Patch author valpackett replied that it": **adapted**. Taken: "that it", so the sentence doesn't repeat "patch". Kept: "Its author, valpackett, answered". "Its author" links the sentence to "a patch" in the sentence before (D0 W7, T3); the README introduces people by apposition or a relative clause ("palainp, who maintains the Mirage firewall"), never by a false title like "Patch author valpackett"; and "answered" is the verb of the state on the upstream-status page ("A maintainer answered").
2. "and that it will be dropped from the branch." -> "and that they'll drop it from the branch.": **accepted**. It names the agent, as valpackett wrote it ("I'll make sure to drop it from the branch") (D0 S3).
3. Intro sentence of UPSTREAM-STATUS.md -> "the audit's confirmed security findings still unfixed upstream ... with each project's response": **rejected**. Existing text outside this update; nothing in it is out of date. The cut puts two possessives into one sentence (D0 W12), and the reader asked to keep the original wording (reader answer 5).
4. "the mail of this audit and the code of the projects" -> "the audit's mail and the projects' code": **rejected**. Existing text outside this update; two possessives in one phrase (D0 W12).
5. "The fixed findings follow at the end." -> "Fixed findings come last.": **rejected**. Existing text outside this update, and correct as it is.
6. Definition of "Maintainer reaction, no fix" -> "A maintainer declined, asked for something else first, or acknowledged a private report. No fix is in progress.": **rejected**. Existing text outside this update. The cut drops the criterion "A maintainer answered", which is the criterion this update uses to move #11422 (valpackett answered, and no fix is in progress); with only the three examples left, the definition would no longer state what the 15 findings have in common.
7. Definition of "No reaction yet" -> "Reported, but no maintainer has replied. Labels and other triage don't count.": **rejected**. Existing text outside this update; "don't count" drops what labels don't count as, and "answered" matches the other definitions.
8. "valpackett, who wrote that code, answered on 19 December:" -> "Patch author valpackett replied on 19 December:": **rejected**. "who wrote that code" picks up "this code" of the sentence before it; the list's other rows name people plainly ("DemiMarie commented", "ben-grande answered our comment"), never by a false title; "answered" is the state's verb. Fact behind "who wrote that code": commit `625da9654a88` on the QubesOS/linux-next `qubes-dev` branch, which the issue names as the cause, has author Val Packett, GitHub login valpackett (GitHub API, NOTES.md).

## Reader

1 to 3: match the intent of the update (valpackett's answer, the move to "Maintainer reaction, no fix", the counts and the new GitHub check time).

4. "The reason for rewriting the surrounding introductory text and category definitions is not stated": that rewrite came from cuts 3 to 7 in the text the reader was shown. docs.patch doesn't rewrite them, and those cuts are rejected above.

5. Checked. valpackett's reply: issue #11422, comment of 19 December 03:44:16 UTC (GITHUB-SNAPSHOT of 09:13:33 UTC). The patch is still on the branch: `qubes-dev` head `3d13cb0c61f3` of 14 December contains `625da9654a88` (GitHub compare API, status ahead, behind_by 0). The README's `[i11422]` reference resolves: it is defined near the end of README.md, render `--check` reports no broken link, and the rendered entry shows the link. The original intro wording is kept.

6. The quoted sentences are existing text that holds the page's scope, its check times and the definition of a state that its counts use. A status refresh doesn't cut them; kept.

7. A tracker page has no Testing and verification section; n/a.

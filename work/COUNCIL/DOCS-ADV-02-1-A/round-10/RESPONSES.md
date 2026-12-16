# Round 10 answers, part A (pages 01 to 11), DOCS-ADV-02-1, written 15 Dec 2026 by Claude Opus 5.5

Round 10 part A was clean. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon all said ready, and none raised a blocking point on pages 05 and 08 or on the `Models used:` lines of pages 01 to 11. Keys: G = GPT 6.3 Astra, N = Gemini 4 Neon, C = Gemini 4 Carbon.

No page was edited after this round. At about 23:00 UTC on 15 December the council rule changed: the skill now allows three rounds, and `council.py` refuses rounds above 4. An edit made now could not be reviewed, so the pages that ship stay byte for byte the texts that this round and the earlier rounds reviewed. Every point below is non-blocking, and each is answered without an edit.

- G (05, line 28: "as already happens after a `kill -9` of the service" generalizes one test): kept. G notes that the crash trial in `EVIDENCE-round-8A.md` supports the comparison, and C found the sentence within that evidence. The page gives the run in its Fix section.
- G (05, line 136: the workaround drops all forwarded traffic, while the patch blocks only new connections): kept, as G suggests.
- G (08, line 88: "the series" as the subject): kept, as G suggests.
- G, N, C (01 to 11: the `Models used:` line is longer than 35 words, S6): kept as one line, as all three suggest. The workspace disclosure format asks for one line per page. SUMMARY.md answers the S6 warning on each of these lines.
- G (zero FAIL on both pages; the testing spoiler is a rule for pull requests): agreed. Nothing to change on tracker pages.
- G, C (CHOICE: keep the three firewall options neutral): kept. `qubes-issues#11352` is open with `needs diagnosis`, and the maintainers have not chosen an option.
- N (05, line 136: "It ... it ... It", W7): kept. The drop-in is the subject of all three sentences. The "it" inside the second sentence is the rule named just before it.
- N, C (05, line 28: "those rules" looks back across one sentence): kept. The three options open with "the rules of connected qubes", and the paragraph before names the same rules ("a clean stop removes the rules of those qubes").
- N, C (08, line 88: "also" next to the note on item 2): kept. "Also" adds to the omissions that the page lists before it. Item 8 is left out (in the lead and in the item table), and the series doesn't touch patches `0301`, `1202` or `1203` (the paragraph two above).
- C (decisions on 05 and 08, the models-lines diff and the trade-offs): agreed. Nothing to change.

`git diff --shortstat` of the 22 pages against the base, before and after this round: 22 files changed, 3249 insertions(+), 1007 deletions(-). Nothing was edited after the round.

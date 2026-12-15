# Answers to council round 11 (FINDINGS-EXP-U54, prose)

Round 11 was clean: three valid critiques and no blocking point. GPT 6.3 Astra said "ready after the non-blocking changes" with 2 non-blocking points. Gemini 4 Neon said "ready" with 5. Gemini 4 Carbon returned its first valid critique of this item and said "ready", with 8 non-blocking notes that ask for no change except one about the model lines. The author of these answers and of the revision is Claude Opus 5.5, through the writer gate.

The pages changed after this clean round, for one reason. Gemini 4 Carbon has now reviewed the text, so the `Models used:` line of every page must name it. The user's rule asks for full disclosure of the models behind every step. Carbon's own note was to add its name "only if another edit already reopens the pages". Since the disclosure has to be complete, this lane reopens the pages for that line and runs round 12 on the change. Four small non-blocking points of Neon are applied in the same revision. Astra's two points are not applied, for the reason given below.

`git diff --shortstat` before: 70 files changed, 9313 insertions. After: 70 files changed, 9313 insertions.

## Non-blocking points

| # | Point | Outcome |
|---|---|---|
| Astra N1 | Rephrase "By the source, an app qube that gets no IPv6 address from dom0 would now drop inbound IPv6 on its uplink" in the audit notes row 3 and the drop 2 row 3. | Not applied. "By the source" marks the evidence tier of the only drop 2 claim in those rows that rests on the source and not on the image, as `CONTEXT-FOR-REVIEW.md` asks. The sentence is accurate, and Astra's own note keeps the qualification. |
| Astra N2 | Delete "as the list of source changes below says" in drop 2 row 3. | Not applied. The table's default evidence is `drop2-02-image-check.log`, and this IPv6 claim isn't in that log. The clause is the only pointer from the row to the list item that links the source lines (`qubes-setup-network` lines 53 to 71 and 145 to 154 at `7824c4da`). |
| Neon N1 | The advisory's fix list says "as a Linux qube does", which leaves out that a Linux disposable keeps the check off. | Fixed: "Start the update check when dom0 sets no service key, as Linux qubes other than disposables do." This matches round 10's change to the update check page and the audit notes, and `qubes-sysinit.sh` lines 9 to 13 and 32 to 37 at `4f3a093e`. |
| Neon N2 | "refused all three bad names" compresses the third case, which sends a link and then writes through it. | Fixed on the audit notes and the checks page (lead and Files row): "bad paths" and "refused paths". `first-run-filecopy-sender.py` lines 30 to 35 send `../t-escape`, `/tmp/t-absolute`, and the link `t-link` followed by the file `t-link/t-through`. |
| Neon N3 | The advisory says in present tense that dom0 "shows no pending update", while the sentence before it is about drop 1 and drop 2 was not booted. | Fixed: "That is a separate bug, and it is why dom0 showed no pending update for the template in drop 1." |
| Neon N4 | "Repeat it until it shows" points back across a code block. | Fixed: "Repeat the check until it shows a proxy address". |
| Neon N5 | W11 on drop 2 line 27. | Kept, as in earlier rounds. Neon accepts it. |
| Carbon N1 to N7 | Keep the placement, the classification, the layout, the reproduction steps, the round 10 fixes, the D0 checks and the trade-offs. | No change. |
| Carbon N8 | The `Models used:` lines leave out Gemini 4 Carbon. | Fixed on all 12 pages: "review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5". On the drop 2 page the line now gets the same S6 warning from `style-check` as the other pages' disclosure lines. |

## Checks after the revision

- `style-check --kind issue` on all 12 pages: exit 0, no FAIL. Each page has the S6 warning on its `Models used:` line, and the drop 2 page also keeps its two W11 warnings.
- `render_md.py --check`: no error on any page.
- Scrub scan of all 70 files: no match.

## Round 12

Round 12 judges only the changes since the clean round 11. The artifact is the word diff of the 12 pages between round 11 and the text as it will be published.

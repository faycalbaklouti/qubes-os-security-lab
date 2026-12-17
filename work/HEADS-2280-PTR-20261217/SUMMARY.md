# HEADS-2280-PTR-20261217: pointer to linuxboot/heads#2295 in our issue linuxboot/heads#2280

Queued `JUDGE-QUEUE/items/HEADS-2280-PTR-20261217.json` (`issue-edit`, target `linuxboot/heads#2280`, no title change). The edit adds one paragraph to our own open issue and leaves every other byte of the live body as it is. Nothing was posted or patched on GitHub.

## The applier will hold this item unless the orchestrator decides

The current `post_apply.py` (tracker `ops/tools`, synced 17 Dec 03:32Z) holds any body whose style-check prints a FAIL (`resubmit_apply.style_check`). This body carries the live body's two FAILs unchanged, and my line adds none:

- `FAIL disclosure`: the last line is the pre-15-Dec `Written with AI assistance.`. The rules still accept that form on items written before 15 Dec, but the checker doesn't, and `disclosure_problems()` also reports "no disclosure" for it.
- `FAIL security-grounds`: the checker reads only the first paragraph. That paragraph names the crafted USB stick or ISO and root in the initrd before the chip lock and TPM finalize, but not in the words the checker looks for, and the QEMU confirmation is in the second paragraph.

The brief kept both lines byte-identical on purpose: no rewrite of the lead or of exploit prose, because full rewrites of this body hit provider refusals before. So posting needs one of two decisions:

1. Apply it with these pre-existing findings. They are identical before and after the edit (`style-check-old-default.txt` and `style-check-final-default.txt`).
2. First queue a writer lane that brings the trailer and the first paragraph to the current standard, then fold this line into that rework.

I did neither, because both go beyond the brief.

## The change

```diff
 ### Patches (anonymous RFC)
+
+Draft PR #2295 is the Heads maintainer's fix.
 
 Heads requires a real-name `Signed-off-by:` and this account contributes anonymously, ...
```

| | sha256 | size |
|---|---|---|
| live body (`body-old.md`, = `JQ14-B2D/posted-2280.md`) | `5465d2c6b5100e5fe36f66eaca253c0fd5fc5e8951eb68fcde9fc02b7e429c88` | 12,890 bytes |
| final body (`body.md`, = council `round-1/cut-body.md`) | `278883127a98821c9dd4e2f6d2c7240188988c560a37f8f57f40e400b81451a0` | 12,937 bytes |
| live title (`title.txt`) | `c5c0f01b502b65901cd3987c0603b43978cd99dc8b0e6d31837c42826bd7209f` | |

A line diff of live against final has exactly one non-equal opcode: an insert of two lines (a blank line and the sentence) after line 43. Removing that insertion gives back the live body byte for byte; the script asserts this.

## Facts checked (anonymous REST API, 17 Dec 03:32Z, re-read 03:48Z; raw responses in `live/`)

- #2280: open, opened by us, 0 comments, not locked. The live body equals the text JQ14-B2D posted on 12 Dec, so nobody else has edited it. Since then the only activity by others is #2295's cross-reference (15 Dec 14:55:55Z) and nine commit references by tlaurion (14:59:46Z), which I used as `last_other_activity_seen`. `post_apply.py` counts only comments and reviews as other activity, and there are none.
- #2295: "initrd: harden untrusted boot media parsing and extraction (#2280)" by tlaurion (`COLLABORATOR`), created 15 Dec 14:55:54Z. It is open, a draft and not merged, with 9 commits and 15 files. Its body ends with "Fixes #2280" and says "Draft until full QEMU ROM boot validation and the disclosure walkthrough on #2280." Its two comments are coderabbitai[bot] notices, so nothing there is addressed to us and no reply is owed.
- "The Heads maintainer": tlaurion authored both merge commits among the last 40 on master (#2277 on 15 Dec, #2262 on 11 Dec) and commits directly to master. The README names no maintainer list, and there is no MAINTAINERS or CODEOWNERS file.
- I didn't build or test #2295, and the line doesn't claim that I did.

## Duplicate check

`docs/submissions.md` lists #2280 only. The judge queue has one earlier item for it, `B2D-heads-2280-update`, done on 12 Dec: that edit produced the body now live. No item in items, claimed, held or done mentions #2295. No existing item covers this edit.

## style-check (`--kind issue --repo linuxboot/heads --title "<live title>"`)

The final body and the live body give the same findings (2 FAIL, 11 WARN; 17 WARN with `--all-linguistics`). Only the line numbers after the insert and the visible word count (608 to 616) differ, and the new line has no finding. Each finding is on an untouched line that the brief keeps byte-identical:

| finding | line in final body | answer |
|---|---|---|
| FAIL disclosure | 176 (last line) | Pre-15-Dec trailer kept as posted; see the hold section. |
| FAIL security-grounds | 1 (first paragraph) | Lead kept as posted; see the hold section. |
| WARN lead (the first sentence names `root`) | 1 | Lead kept as posted. |
| WARN S11 parenthetical | 3 | QEMU sentence kept as posted. |
| WARN W11 identifier density | 3 | Same sentence, kept as posted. |
| WARN W11 identifier density | 5 | List item 1 (file and line references), kept as posted. |
| WARN W11 identifier density (two) | 6 | List item 2 (the cpio cause), kept as posted. |
| WARN W11 identifier density | 7 | List item 3 (the Restricted Boot check), kept as posted. |
| WARN W11 identifier density | 49 | Patch 01 bullet, kept as posted. |
| WARN W11 identifier density | 50 | Patch 02 bullet, kept as posted. |
| WARN W11 identifier density | 52 | Regression sentence, kept as posted. |
| WARN S11 parenthetical | 54 | "Not tested" sentence, kept as posted. |

## Council

`COUNCIL/HEADS-2280-PTR-20261217/round-1` (`--kind issue`, author `anthropic/claude-opus-5-5`) ran with body.md as the artifact and FACTS.md and the diff as context, and returned `RESULT: clean`. The cut critic, GPT 6.3 Astra, proposed one cut, " for this issue" in the new line. I accepted it, so the final body is the round's `cut-body.md` byte for byte. The reader, also GPT 6.3 Astra, restated the lead and the pointer. Every point is answered in `round-1/RESPONSES.md`. `PLAN.md` gives the options, the trade-offs and the choice: first paragraph of the Patches section, no @mention, keep "Draft".

## Models used, by step (from this lane's transcript: every assistant message in `out.jsonl` is `anthropic/claude-opus-5-5`, with no refusal fallback)

| step | model |
|---|---|
| live reads, fact check, FACTS.md, PLAN.md | Claude Opus 5.5 (this lane) |
| the added sentence | Claude Opus 5.5 (this lane) |
| council round 1 cut pass and reader test | GPT 6.3 Astra (`openai/gpt-6.3-astra`, as council.py recorded it) |
| RESPONSES.md, queue item, SUMMARY.md | Claude Opus 5.5 (this lane) |
| style-check | mechanical (`qubes-description-quality/tools/style-check`) |
| the rest of the body (unchanged) | the 12 Dec text, drafted in B2D-pub and posted by judge lane JQ14-B2D (models in their records) |

## Follow-ups for the orchestrator (not done here: they change lines the brief keeps)

- The apply decision on the two pre-existing FAILs above.
- Hold the item if #2295 is no longer an open draft at posting time: "Draft" would then be wrong, and the line needs a one-word change and a council round.
- "A maintainer is welcome to take them over under their own name." now reads a little stale next to #2295. The council reader also skimmed it.
- The reader asked two questions about untouched text. One is why both the BusyBox patch and the separate archive header check are needed. The other is how the byte-identical `kexec` arguments in the regression sentence fit with the quote fix in the table's last row. A later rework of the body could answer both in a clause each.

## Files (lane dir on aws)

`body.md` (final, the item's body_file), `body-old.md`, `body-draft-round1.md`, `title.txt`, `edit.diff` (final), `edit-round1.diff`, `FACTS.md`, `PLAN.md`, `NOTES.md`, `style-check-{old,new,final}-{default,all}.txt`, `council-round-1.log`, `live/` (raw API responses with headers). No proof-for-publish folder: the edit adds no new evidence, and the item's proof is the issue's existing proof page.

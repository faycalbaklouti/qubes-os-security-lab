# Round 3 responses (author: Claude Opus 5.5)

Round 3 judged the four final texts after the round-2 changes (kind prose, cut-only and reader test). GPT 6.3 Astra made the cuts and read the cut texts: 19, 19, 5 and 2 cuts applied, and all four readers restated what the text is about. RESULT: clean. This was the last allowed round. As the tool says, I took each cut text as my text, restored only the required facts that the cuts removed, kept the disclosure lines, and checked the readers' skim lists.

## Restored after the cuts

Audit page:
1. "A script test ran the persistent-side scripts ... and the second run repeated it" replaces "Both runs tested the persistent-side scripts" again. The script test ran in a checkout, not in either live run, and the evidence tiers must stay distinct.
2. "The persistent qube saved the bookmarks, but" is back in finding 1: it states what crossed the boundary.
3. "Only entries saved in UTF-8 mode can look like this" is back: it is the precondition of finding 2.
4. The intro of "What the independent check changed" is back ("Where the independent check corrected the first run, these pages give its result"), because the brief asks the page to say that the verifier's result wins.
5. A double space and a trailing space left by cuts were removed.

README:
1. "The persistent qube saved the planted bookmarks, but" and "The user has to pick it before anything opens" are back (boundary and precondition).
2. ", and no fix for them was written or tested" is back for wide characters (untested scope).
3. "on `3bf9c08` give tree `18b47a002b2a`" is back, because the later sentence "give the same tree" needs it.
4. The "Not tested" bullet "A login after picking a misleading entry" is back.

Snippets page: "verbatim" became "unchanged" (a word the description skill lists to avoid), and `mn.py` moved to the second sentence, so the lead names no code (style-check `lead`).

The screenshot section was taken as cut.

## Sentences the readers quoted in answer 6

None deleted. Each quoted sentence holds a required fact:
- Methods the brief asks the notes page to list: built as shipped, the script test, Firefox code read, nothing fuzzed.
- Preconditions and limits of the verdicts: an optional contrib package, the user can close the prompt, the address is bookmarkable by design.
- Items of the clean list, which the brief asks for.
- The KSM statement, which the workspace rules require and without which the style check fails.
- The hashes intro, which says both runs tested the same files.
- What was left out of or changed in the raw logs and images: the static-check sections and the naming sentences.
- The disclosures.

The caption "The foreground chooser is filtered for the override entry" stays, because without it the screenshot reads as if the open chooser showed the picked entry.

## Reader questions (answer 5) not turned into new text

The audit reader asked what the prototype's second commit does; the proof README lists all three commits, and the audit page links it. The README reader's points are limits that the page states already: https page loads untested, the wide-space case open, the ASCII login run without a result. They are also why the prototype is described as not a finished fix.

## Final checks

- Style check: 0 failures on all three pages. The audit page and README each have one warning, S6 on the fixed-form "Models used:" line, and the snippets page has none.
- `render_md.py --check`: 0 errors and 0 warnings on all three pages.
- All ten code blocks of the README are byte-identical to the checked excerpts.

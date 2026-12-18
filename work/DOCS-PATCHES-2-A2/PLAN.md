# DOCS-PATCHES-2-A2 plan

## Problem

The 23 README files next to the patch folders under `patches/verified/` are hard to read on GitHub. Most open with one sentence of 150 to 400 words packed with code spans, carry internal lane names in their titles ("Lane E1", "Lane V3"), use 4- or 5-column tables that scroll on a phone, and say almost nothing about where each patch was sent. Several states are out of date: bundled issues that were closed or narrowed, pull requests merged or closed, a claim corrected after a live test.

The pages are patch notes. A reader needs, per patch: what it fixes in plain words, whether and where it went upstream and its state now, and how to apply and check it.

## Options

1. Full rewrite of every page from scratch. Best prose, but retyping about 245 KB of dense technical text risks changing facts, and a council round per page would not finish.
2. New lead, structure and upstream section on every page, keeping the technical text. A plain title and lead, a narrow table of what each patch fixes, a "Where it was sent" section sourced from the advisories' upstream sections and `docs/submissions.md`, then the apply and test details, with long technical descriptions and review records in folds. Stale states are corrected with a source.
3. Only fix the check errors (wide tables) and add an upstream line. Fast, but leaves the walls of text.

## Choice

Option 2. It is what the earlier docs lanes on this tracker did (DOCS-PAGES-A2, DOCS-PROOFS-xx-A2, merged on main), and it matches the tracker rule that pages lead with the plain point and the Qubes maintainers' wish for low-noise text. The upstream state comes from one place: the advisory pages' upstream sections (status 17 and 18 December 2026) and `docs/submissions.md` (18 December 06:02 UTC), with `docs/not-sent-accounting-2026-12-12.md` for reasons. Patch pages link to those instead of copying their tables.

Per page:

- Title: what the folder holds, no lane names.
- Lead: what breaks and for whom in one or two sentences, then the security placement and the upstream state in one or two more.
- A two-column table of patches (file, what it fixes). Long file names stay as link targets.
- "Where it was sent": one line per patch that went upstream, with its state and date; one sentence for the rest.
- Apply order, bases and tests in short sections; review records and long per-patch technical notes in `<details>` with a summary that says what is inside.
- The same footer as the other rewritten pages (model line and `Written with AI assistance.`).

Facts stay exact: numbers, versions, hashes, dates, verdicts and link targets. There are no fenced or folded verbatim blocks on these pages. Files are not renamed.

## Checks

`preserve.py` (links, code spans, numbers against the base), `render_md.py --check`, `measure.py` at 390 and 1280 px, screenshots at desktop and phone width in light and dark, style-check `--kind issue` on every page.

## Council

The prose council handles one page per critic call with a 900 s limit, so the 23 pages go into six items of similar size (`DOCS-PATCHES-2-A2-1` to `-6`), run in parallel, each with a fact sheet and before and after screenshots as context. At most three rounds per item.

## Result (18 December 2026)

Option 2, as planned, with two changes. The footer became one disclosure sentence that names the writer and the reviewer ("Written with AI assistance: Claude Opus 5.5 rewrote this page ..., GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand."), the form the newest tracker pages use and the one the council skill asks for. And a second council round ran after the round-1 responses, so the facts put back after round 1 were reviewed too. Both rounds were clean on all six items.

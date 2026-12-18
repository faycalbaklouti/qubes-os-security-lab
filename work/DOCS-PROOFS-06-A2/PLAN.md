# DOCS-PROOFS-06-A2 plan

Problem: 26 proof READMEs of the tracker are hard to check quickly. Several describe earlier heads of PRs that changed since (one was merged), carry lab qube names and internal phrasing, lack the disclosure trailer, and have tables that scroll sideways on a phone.

Options:
1. Light edit: fix the trailer, names and phrasing only. Cheap, but the pages still don't say what they cover now, and tables still scroll.
2. Full rewrite in the shape the sibling lanes (DOCS-PROOFS-01-A2, DOCS-PROOFS-07) already published: title that states the result, lead (what was shown, where, raw logs), state paragraph (issue or PR state on 18 Dec 2026, tested head, later record), Result with narrow tables and decisive verbatim excerpts, then setup, environment, not covered, files, trailer.
3. Rewrite plus new evidence (new runs). Out of scope: no new tests were asked for.

Chosen: option 2. It matches the two lanes the publisher already accepted, so the tracker reads the same everywhere; it keeps every fact and trace (guard script); it fits 390 px (measured).

Constraints: verbatim blocks byte for byte, models sections byte for byte, no file renames, no anchors that other pages use (none found except internal council notes, whose headings were kept: #result on vchan 49, #rerun-on-14-dec-2026 and #how-it-was-tested on 10754).

Council: prose rounds on docs.patch with council.py (cut pass and reader test), at most three rounds, one outside-family critic per round.

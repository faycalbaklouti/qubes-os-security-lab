# Round 3 (prose, cut-only) responses, author Claude Opus 5.5

RESULT: clean, 0 open reader points. body.md is cut-body-r1.md; title.txt is cut-title.txt (0 cuts).

## Cuts (body-r1.md), all taken
1. "While either pillar is enabled ... including ones unrelated to sys-gui." -> "With either pillar enabled, even
   unrelated Salt states in dom0 fail to apply." TAKEN (same fact, shown by `qvm.default-guivm` exit 1).
2. "This change single-quotes the value in both files." -> "Single-quote the value in both files." TAKEN (T6).
3. DELETE "Ordinary hashes and empty fields still render to the same string." TAKEN: the testing fold keeps
   the fact ("a normal hash and an empty field rendered the same as on stock"). Not restored.
4. Crypt-hash sentence shortened. TAKEN.
5. "I compared three packages: ..." shortened. TAKEN (all three arms still named).
6. "On stock and on the base build" -> "On stock and the base build". TAKEN.

## Changes after the cut
- One whitespace fix: a double space after "Single-quote the value in both files." became one space. No
  word changed, nothing restored.

## Reader
- Body: 0 open points. Point 7 asked which other values were tested; the testing fold lists all five, and
  the proof page has every case. No change.
- Title: points 2 and 4 ("not stated": who is affected, why) are what a title leaves out (D3.3: a PR title
  is the commit subject). No change.

## style-check (final body)
- WARN S6 on the disclosure sentence: it must be exactly one sentence (`Written with AI assistance: ...`),
  so it stays as is.

# Body round 1 (prose, cut-only) responses, author Claude Opus 5.5

Critic: openai/gpt-6.3-astra (cut: 14 cuts applied; reader: 0 open points, RESULT clean).
Final body: the round's cut-body.md with the changes listed here, nothing else.

## Cuts
All 14 cuts taken as written.

## Changes after the cut
- Removed a stray leading space at the start of paragraph 2 (left by the cut that deleted "There are two causes.").
- Deleted the three sentences the reader quoted in answer 6 ("The `where /r C:\` / `which` fallback is gone.",
  "It never found anything because it read the initial "Execute: ..." line from `Execute()`.", "On Windows it still
  scanned the whole drive."). They hold no required fact: the removal and its reason are in commit 1's message.
- Added the last line, `Written with AI assistance: AI agents found the bug, wrote both commits and this text, and ran the
  Windows 11 tests above, which no person repeated.` (lane records: finding Gemini 4 Carbon, code and tests Claude Opus 5.5,
  text Claude Opus 5.5 via prose_writer.py and this lane; the model table goes on the proof page).
- No fact restored: the cuts removed none of the required facts (behaviour change and limit stay visible, the untested
  cases stay in the Testing spoiler).

## Reader points
- 5, existing installs outside the default folder: stated as the visible limit; not tested (no maintainer asked).
- 5, current directory vs the installer's own directory: both mechanisms are named in paragraph 2; the test put the
  stand-ins in Downloads and started the installer from there, which covers both (the proof page says so).
- 7: the Testing spoiler and folds show the stand-ins ignored and a normal install and Gateway start.

Style check on the final body: `--kind pr-body --repo Whonix/Whonix-Installer`: 0 failures, 0 warnings.

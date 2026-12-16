# RESPONSES, prose round 1, RESUBMIT-V3-gui-agent-windows-PR-15-prose

Writer: Claude Fable 5.1 (prose_writer). Author of these responses: Claude Opus 5.5 (lane). Cut critic and reader: GPT 6.3 Astra. All cut texts taken as the text.

## body.md (11 cuts taken)
- Restored after the cut: nothing.
- Changed after the cut: the disclosure sentence. The round saw "...Qubes OS 4.3.2; the proof page lists the model for each step, and nothing was checked by hand." It is now "...Qubes OS 4.3.2, with no step checked by hand." That makes it one sentence with no semicolon (style-check S6). The proof page gets its model table from the pipeline, as the brief says. Also removed one trailing space after "requests the host size again.".
- Reader answer 6, sentences kept:
  - The daemon log sentence: it is the symptom a user can check in their own log, and the testing fold refers to "the two errors above".
  - "The mode switch still saves the selected mode to the registry.": a required behaviour fact (the registry write stays in the mode switch, as the maintainer asked).
  - "...must describe the same framebuffer.": the one sentence of why the design is what it is.
  - The disclosure always stays.
- Reader answer 5, checks: a grow, fullscreen mode and the saved size after a restart are listed as not run in the testing fold. The extra live run is recorded as a tracker follow-up (earlier rework TRACKER-NOTES.md item 1), and this revision doesn't change the tree. On rounding: `NUM_PAGES(x)` is `((x)+4095)>>12` (qubes-gui-protocol.h:130). That is the same round-up as the removed `ALIGN(x, PAGE_SIZE) / PAGE_SIZE` with the 4 KiB `PAGE_SIZE` of x64 Windows.
- Reader answer 7 (whether windows stay usable after the host size is restored): the proof page has screen-3-1024x768.png for both runs, and the testing fold says the window keeps rendering. No change.

## title.txt (0 cuts)
- Kept. Reader answer 5 asks what goes wrong; the body's first sentence answers that, and the title stays the commit subject plus the tag (D2.1).

## commit-msg.txt (5 cuts taken)
- Changed after the cut: re-wrapped the two body paragraphs at 72 columns, since the cuts left short lines. Whitespace only, no words changed.
- Reader answer 6 (the NUM_PAGES sentence): kept. It names a change the commit makes (the removed macros), and a reader of the commit needs it.
- Reader answer 7 (no testing section): commit messages in this repository carry no testing section. Testing goes in the PR body's fold.

Because the disclosure changed after the cut, round 2 runs on the exact final files.

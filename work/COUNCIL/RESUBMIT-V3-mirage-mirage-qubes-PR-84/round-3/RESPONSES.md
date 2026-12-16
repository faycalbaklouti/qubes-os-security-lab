# Round 3 (shape, tree db789b82ed629f4273de3b150ffa4b114cb708ff, head 60a50fece3b333ba7bdae9d23c08b71e2522874d) responses, author Claude Opus 5.5

RESULT: clean, verdict ship. No code change after this round; the queued bundle carries exactly this tree.

## NON-BLOCKING

1. Keep the logging change. Kept.
2. Ownership, no duplicate computation. Agreed; no change.
3. Existing helpers (`split`, `read_exactly`, `get_msg_header_path`) kept; no fixtures. Agreed; no change.
4. Keep the `Msg_chan` claim limited to the exception change. Done in FACTS.md and the body: it only changes the error, and a bad QubesDB length still stops the unikernel.
5. `debug_window` is not opt-in: `GUI.connect` starts it for window 0 (lib/gUI.ml:160-163), and `pp_event` prints clipboard data at info level. Accepted, and my round-2 answer was wrong on that. The text claims only that the decoder no longer logs a hexdump at warning level. It doesn't say clipboard contents stay out of the logs. FACTS.md records that `debug_window` still prints decoded events, clipboard data included, at info level, unchanged by this PR.

## style-check --kind shape
`WARN size: 33 changed non-test code lines (above 30 needs a written reason, C3.1)`. Reason: 22 of the 33 are deletions. The clipboard decoder drops an 11-line check for a struct gui-daemon never sends, and `read_line` drops its own index/sub code for the existing `split` helper. Insertions are 11 lines across four separate fixes, and the diff shrinks the code by 11 lines net.

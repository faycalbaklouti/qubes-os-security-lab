# Council RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 29 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388/round-3/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Build `qubes-compositor` from `for-review` (f1d8c106)." WITH "Build `qubes-compositor` at the revision above."
- REPLACE "In dom0, focus the window of the app and press Ctrl+Shift+C. Compare `/var/run/qubes/qubes-clipboard.bin` with the text of the app using `cmp`." WITH "In dom0, focus the app's window and press Ctrl+Shift+C. Use `cmp` to compare `/var/run/qubes/qubes-clipboard.bin` with the app's text."
- REPLACE "The dom0 clipboard holds exactly the text of the app, and its window stays open." WITH "The dom0 clipboard matches the app's text exactly, and the app's window stays open."
- REPLACE "With 40,000 bytes, the compositor aborts on an assertion, all windows of the qube close and the dom0 clipboard isn't updated." WITH "With 40,000 bytes, the compositor aborts on an assertion, all the qube's windows close and the dom0 clipboard isn't updated."
- REPLACE "That count stays if the read returns `EAGAIN`" WITH "The count stays on `EAGAIN`"
- REPLACE "Fix: QubesOS/qubes-gui-agent-wayland#1 counts only the bytes actually read." WITH "QubesOS/qubes-gui-agent-wayland#1 counts only the bytes read."

### Reader

1. Copying text from a Wayland qube to dom0 can insert bytes from the compositor's memory into the clipboard or crash the compositor. The problem occurs when the clipboard source pauses just as the compositor expands its buffer.

2. Users running the Wayland GUI agent can get corrupted clipboard contents or lose all open windows in that qube. A slow or busy application can trigger either outcome.

3. The linked fix counts only bytes actually read from the clipboard pipe.

4. Growing the buffer increases its recorded length before the read succeeds. If the read returns `EAGAIN`, the compositor mistakenly treats unused space as clipboard data. Counting only bytes read prevents that.

5. I'd check that the fix handles repeated `EAGAIN` returns and partial reads correctly. I'd also ask whether the same code handles clipboard transfers from XWayland applications.

6. I would have skimmed these sentences:
   - “Normal copies of 30,000 and 60,000 bytes arrived intact.”
   - “The buffer fills at 500 and 32,756 bytes: 512 and 32,768 minus the 12-byte message header.”
   - “Written with AI assistance: an AI agent ran the test on a Qubes OS 4.3.2 system and wrote this text, and no person checked the results by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines from the run” to check the evidence that the extra bytes came from compositor memory and that both transfers succeeded after the fix.

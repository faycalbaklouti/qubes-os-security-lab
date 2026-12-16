# Council RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 39 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 18 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 22 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In a qube that runs the Wayland GUI agent, copying to dom0 with Ctrl+Shift+C can corrupt the copied text or close all of the qube's windows." WITH "In a qube running the Wayland GUI agent, copying to dom0 with Ctrl+Shift+C can corrupt the text or close all the qube's windows."
- REPLACE "This happens when the app's clipboard pipe runs empty just after the compositor has grown its buffer, so a slow or busy app is enough to trigger it." WITH "A slow or busy app can trigger this if its clipboard pipe runs empty just after the compositor grows its buffer."
- REPLACE "Then use `cmp` to compare `/var/run/qubes/qubes-clipboard.bin` with the app's text." WITH "Compare `/var/run/qubes/qubes-clipboard.bin` with the app's text using `cmp`."
- REPLACE "`l2e_clip.py`, the shim source `l2e_wshim.c` and the script that does the comparison are on the proof page." WITH "The proof page has `l2e_clip.py`, the shim source `l2e_wshim.c` and the comparison script."
- REPLACE "With 20,000 bytes, dom0's clipboard gets 20,767 bytes, with 767 bytes of compositor memory inserted after byte 500." WITH "A 20,000-byte copy reaches dom0 as 20,767 bytes: 767 bytes of compositor memory appear after byte 500."
- REPLACE "The compositor grows the buffer with `wl_array_add()` before the non-blocking `read()`, and `wl_array_add()` already counts the new space as data. When the read returns `EAGAIN`, that count stays:" WITH "Before the non-blocking `read()`, `wl_array_add()` grows the buffer and counts the new space as data. That count stays if the read returns `EAGAIN`:"
- REPLACE "The pause points 500 and 32,756 are where the buffer is full: 512 and 32,768 bytes, minus the 12-byte message header." WITH "The buffer fills at 500 and 32,756 bytes: 512 and 32,768 minus the 12-byte message header."
- REPLACE "With it, both copies come through identical and the window stays open." WITH "Both copies arrive intact and the window stays open with the fix."

### Reader

1. **What is this about?** The Wayland GUI agent can corrupt clipboard contents or crash when an application pauses while supplying clipboard data. The compositor mistakes newly allocated buffer space for data it has already read.

2. **What goes wrong today, and for whom?** Users copying text from a Wayland qube to dom0 with Ctrl+Shift+C can get extra bytes from compositor memory in their clipboard or lose all the qube's windows. The latter leaves dom0's clipboard unchanged.

3. **What does the change do?** The linked fix counts only the bytes actually read. Both previously failing copies arrive intact, and the window stays open.

4. **Why this approach?** `wl_array_add()` increases the recorded data length before the read succeeds. Counting only bytes actually read keeps that length correct when `read()` returns `EAGAIN`.

5. **What would you check or ask before merging?** I'd check that repeated `EAGAIN` returns and short reads preserve the correct buffer length, and that ordinary copies still work. I'd also ask whether XWayland clipboard transfers use the same code path.

6. **Which sentences would you skim or skip?**
   - “The proof page has `l2e_clip.py`, the shim source `l2e_wshim.c` and the comparison script.”
   - “Written with AI assistance: an AI agent ran the test on a Qubes OS 4.3.2 system and wrote this text, and no person checked the results by hand.”

7. **Would you open “Testing and verification”?** There is no section with that title. I'd open “Decisive lines from the run” to check the evidence for the extra 767 bytes and the assertion failure, then compare the results after the fix.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11388/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Copying text from a Wayland qube can corrupt the text. It can also cause the source qube’s windows to close.

2. Users copying text from a Wayland qube may get corrupted text or lose their open windows.

3. Not stated.

4. Not stated.

5. What triggers each symptom? Does closing the windows also terminate the applications? Does the fix preserve normal clipboard transfers?

6. None.

7. Yes. I’d want to see both symptoms reproduced and the same copy operations succeed after the fix. No testing section is visible in the supplied text.

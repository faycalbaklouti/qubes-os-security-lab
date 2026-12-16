# Council RESUBMIT-V3-gui-agent-windows-2-PR-16-body, round 3 (prose, QubesOS/qubes-gui-agent-windows), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 25 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 19 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 23 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-agent-windows-2-PR-16-body/round-3/cut-body.md` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "when a keypress message from the GUI daemon has a keycode of 256 or more" WITH "when the GUI daemon sends a keypress with a keycode above 255"
- REPLACE "The stock GUI daemon never sends such keycodes because X11 keycodes stop at 255. So this is defense in depth, not a security fix." WITH "The stock GUI daemon never sends these because X11 keycodes stop at 255. This is defense in depth, not a security fix."
- REPLACE "The agent now warns and ignores keycodes of 256 or more as soon as it reads the message. It does this before syncing CapsLock, synthesizing the key or checking Ctrl+Shift+Del, so an invalid message has no other effect in the qube." WITH "On reading the message, the agent now warns and ignores keycodes above 255 before syncing CapsLock, synthesizing the key or checking Ctrl+Shift+Del. An invalid message has no other effect in the qube."

### Reader

1. The Windows GUI agent can crash if it receives a keycode outside its keymap tables. The stock GUI daemon never sends such a keycode, so this is defense in depth.

2. A Windows qube receiving a sufficiently large keycode from its GUI daemon loses its GUI agent until the watchdog restarts it about a second later. Users running the stock daemon shouldn't encounter this.

3. The agent logs a warning and discards keycodes above 255 before processing the key event or changing keyboard state.

4. The message carries a 32-bit keycode, but both lookup tables have only 256 entries. Checking the keycode when the message arrives protects both lookups and prevents invalid events from affecting keyboard state.

5. I'd check that the guard covers both presses and releases, that 255 is still accepted and 256 rejected, and that normal typing, CapsLock synchronization and Ctrl+Shift+Del still work.

6. “An invalid message has no other effect in the qube.”

7. Yes. I'd want to see how the test supplied an invalid keycode given that the stock daemon never sends one, and whether normal keyboard input was tested afterward.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-agent-windows-2-PR-16-body/round-3/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The Windows GUI agent needs to handle keycodes that fall outside its keymap. The PR proposes ignoring them.

2. Not stated. The title doesn't say what happens when the agent receives such a keycode or who is affected.

3. It ignores keycodes outside the keymap.

4. Not stated.

5. What happens today with an out-of-range keycode? Does the check cover every keymap access, and do valid keys at both ends of the map still work?

6. None. I read the whole title.

7. Yes. I'd want to see the original failure and confirm that normal keyboard input still works. No testing section is visible in the supplied text.

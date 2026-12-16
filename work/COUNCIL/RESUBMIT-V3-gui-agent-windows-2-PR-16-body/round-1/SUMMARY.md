# Council RESUBMIT-V3-gui-agent-windows-2-PR-16-body, round 1 (prose, QubesOS/qubes-gui-agent-windows), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 22 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |
| cut commit-msg.txt: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 33 s |
| reader commit-msg.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-agent-windows-2-PR-16-body/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Only a GUI daemon that sends such a keycode can cause this. The stock daemon doesn't, because X11 keycodes stop at 255, so this is defense in depth." WITH "This requires a GUI daemon that sends such a keycode. The stock daemon doesn't: X11 keycodes stop at 255. This is defense in depth."
- REPLACE "The keypress handler passes the 32-bit keycode from the message to the key synthesis, and the key synthesis indexes the scancode and name tables without a check." WITH "The keypress handler passes the message's 32-bit keycode to key synthesis, which indexes the scancode and name tables without checking it."
- REPLACE "With this change, `HandleKeypress()` ignores a keycode of 256 or more with a warning, right after it reads the message." WITH "Immediately after reading the message, `HandleKeypress()` warns and ignores keycodes of 256 or more."
- DELETE "Every keycode below 256 is handled as before."
- REPLACE "I built it with the EWDK through qubes-builderv2's local Windows build script (Release, `/W4 /WX`), and it built with no warnings." WITH "The EWDK build with qubes-builderv2's local Windows build script (Release, `/W4 /WX`) produced no warnings."
- REPLACE "For the test I used a build of qubes-guid 4.3.20 that sends F12 as keycode 0x41414141." WITH "A test build of qubes-guid 4.3.20 sent F12 as keycode 0x41414141."
- REPLACE "With the stock agent, and with master built the same way, the agent crashed on F12 and was restarted about a second later." WITH "Both the stock agent and master built the same way crashed on F12 and restarted about a second later."
- REPLACE "In all three cases, the text I typed into Notepad before and after F12 arrived, and so did a word typed with CapsLock on." WITH "In all three runs, Notepad received the text typed before and after F12 and a word typed with CapsLock on."
- REPLACE "This branch (once for the press and once for the release, and no new agent log):" WITH "This branch (one warning each for press and release, no new agent log):"

### Reader

1. The Windows GUI agent can crash if the GUI daemon sends a keycode outside the keymap’s bounds. The patch rejects those messages before processing them. The stock daemon never sends such keycodes, so this is a defensive fix.

2. Users of Windows qubes with a GUI daemon that sends invalid keycodes can experience an agent crash. The watchdog restarts the agent about a second later. Users of the stock daemon are unaffected.

3. `HandleKeypress()` logs a warning and ignores keycodes of 256 or more before synchronizing CapsLock, synthesizing input or checking for Ctrl+Shift+Del.

4. Both keymap tables have 256 entries. Checking the keycode once at the start of the handler protects both lookups and prevents an invalid message from changing keyboard state.

5. I’d check that 255 still works, that 256 and larger values are rejected, and that normal typing, CapsLock synchronization and Ctrl+Shift+Del still work.

6. “The keypress handler passes the message's 32-bit keycode to key synthesis, which indexes the scancode and name tables without checking it.”

   “Written with AI assistance: AI models found the bug, wrote the patch, the commit message and this text, and ran the builds and the live test on bare-metal Qubes OS 4.3.2, with no step checked by hand.”

7. Yes. Since the stock daemon can’t trigger the crash, I’d want to see how the test supplied an invalid keycode and whether it exercised the actual Windows agent before and after the fix.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-agent-windows-2-PR-16-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a low-priority bug fix in keyboard input handling. The agent should ignore keycodes that fall outside its keymap.

2. Not stated.

3. It ignores keycodes outside the keymap.

4. Not stated.

5. What happens when the agent receives an out-of-range keycode today? Can normal keyboard input trigger it? I'd check that the bounds check covers both key presses and releases and that the highest valid keycode still works.

6. None. Only the title was visible.

7. Yes. I'd want to see the failure before the fix and confirm that valid keyboard input still works. The supplied text doesn't show a testing section.

## commit-msg.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-agent-windows-2-PR-16-body/round-1/cut-commit-msg.txt` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A keypress message with a keycode of 256 or more" WITH "A keycode of 256 or more"
- REPLACE "keycode from the message to the key synthesis" WITH "keycode to key synthesis"
- REPLACE "The stock GUI daemon doesn't send such keycodes, because" WITH "The stock GUI daemon doesn't send them because"
- REPLACE "Ignore such a keycode with a warning right after the message is read." WITH "Warn and ignore invalid keycodes immediately after reading the message."
- REPLACE "The check comes before the CapsLock sync, the key synthesis and the" WITH "Do this before CapsLock sync, key synthesis and the"
- DELETE "Keycodes below 256 are handled as before."

### Reader

1. The Windows GUI agent can crash when it receives a keycode outside its keymap. This is a defensive fix for malformed messages, since the stock GUI daemon only sends valid keycodes.

2. A keycode of 256 or higher makes the Windows GUI agent read past its lookup tables. A sufficiently large value crashes the agent in the Windows qube. Users running the stock GUI daemon won't encounter this through normal keyboard input.

3. The agent logs a warning and ignores invalid keycodes before processing the key event.

4. Checking immediately after reading the message prevents even partial effects, such as changing CapsLock state, before rejecting the event.

5. I'd check that the bound matches both tables, that keycode 255 still works, and that 256 and larger values leave keyboard state unchanged. I'd also want to see a valid keypress handled successfully after a rejected message.

6. “The keypress handler passes the keycode to key synthesis, which indexes the scancode and name tables without a check.”

7. Yes. I'd want to see how the malformed message was supplied, since the stock daemon can't generate it, and whether normal keyboard input was tested afterward. There's no “Testing and verification” section in the supplied text.

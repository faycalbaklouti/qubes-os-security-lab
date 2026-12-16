# Council RESUBMIT-V3-gui-agent-windows-2-PR-16-body, round 2 (prose, QubesOS/qubes-gui-agent-windows), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-agent-windows-2-PR-16-body/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This only happens with a GUI daemon that sends such a keycode, and the stock one doesn't, because X11 keycodes stop at 255." WITH "The stock GUI daemon never sends such keycodes because X11 keycodes stop at 255."
- REPLACE "The keypress handler passes the 32-bit keycode from the message to the key synthesis. The key synthesis then indexes the scancode and name tables without checking it." WITH "The keypress handler passes the message's 32-bit keycode to key synthesis, which indexes the scancode and name tables without checking it."
- REPLACE "With this change, the agent ignores a keycode of 256 or more with a warning as soon as it reads the message." WITH "The agent now warns and ignores keycodes of 256 or more as soon as it reads the message."
- REPLACE "That happens before the CapsLock sync, the key synthesis and the Ctrl+Shift+Del check, so an invalid message changes nothing in the qube." WITH "This happens before CapsLock sync, key synthesis and the Ctrl+Shift+Del check, so invalid messages change nothing in the qube."
- DELETE "Every keycode below 256 is handled as before."
- REPLACE "an EWDK Release build that had no warnings." WITH "an EWDK Release build with no warnings."
- REPLACE "Stock, at the F12 time, followed by a new agent log about a second later:" WITH "Stock crashed on F12 and restarted about a second later:"
- REPLACE "This branch logged this line for both the press and the release, and no new agent log started:" WITH "This branch warned on both press and release. No new agent log started:"

### Reader

1. This fixes an out-of-bounds read in the Windows GUI agent when it receives a keycode above 255. It's a defensive check because the stock GUI daemon can't send such a keycode.

2. A Windows qube receiving a malformed keypress message can lose its GUI agent until the watchdog restarts it about a second later. Users running the stock GUI daemon don't encounter this through normal keyboard input.

3. The keypress handler logs a warning and discards keycodes of 256 or higher before processing any keyboard state or synthesizing input.

4. Checking at the start of the handler protects both lookup tables and prevents malformed messages from affecting CapsLock or triggering the Ctrl+Shift+Del handling. The cutoff matches the table sizes and the X11 keycode limit.

5. I'd check that 255 still passes, 256 and larger values are rejected, and ordinary typing, CapsLock synchronization and Ctrl+Shift+Del still work. I'd also want to know how the malformed messages were delivered during testing, since the stock daemon can't generate them.

6. I would have skimmed these two sentences:

   > The keypress handler passes the message's 32-bit keycode to key synthesis, which indexes the scancode and name tables without checking it.

   > Written with AI assistance: AI models found the bug, wrote the patch, the commit message and this text, and ran the builds and the live test on bare-metal Qubes OS 4.3.2, with no step checked by hand.

7. Yes. I'd want to see how the test reproduced the crash, whether it exercised the actual Windows agent, and what normal keyboard behavior was checked afterward.

# Council RESUBMIT-V3-gui-agent-windows-PR-15-body, round 1 (prose, QubesOS/qubes-gui-agent-windows), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 33 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-agent-windows-PR-15-body/round-1/cut-body-r1.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In a Windows qube in seamless mode, the qube's windows go blank in dom0 after the resolution is changed inside Windows, for example in display settings." WITH "In seamless mode, changing the resolution inside Windows makes the qube's windows go blank in dom0."
- REPLACE "At that moment the GUI daemon logs `xcb_shm_attach_fd failed` and `BadAccess`." WITH "The GUI daemon logs `xcb_shm_attach_fd failed` and `BadAccess`."
- REPLACE "A resize that starts in dom0 is not affected." WITH "Resizes from dom0 are unaffected."
- REPLACE "A mode change makes the agent restart its screen capture. The new capture shares a framebuffer and a grant list sized for the new desktop." WITH "A mode change restarts screen capture with a framebuffer and grant list sized for the new desktop."
- REPLACE "The agent computes the size it announces, and the grant count, from `g_ScreenWidth` and `g_ScreenHeight`, and only `SetVideoMode()` updates those. After an in-guest change they still hold the old size." WITH "Only `SetVideoMode()` updates the dimensions used for the announced size and grant count, so both remain stale after an in-guest change."
- REPLACE "On a shrink the agent reads past the end of the new grant list, and on a grow it sends too few grants." WITH "Shrinking the desktop makes the agent read past the new grant list; enlarging it makes the agent send too few grants."
- REPLACE "With this change, the capture start is the only place that sets the active screen size. Each time capture starts, the agent takes the size from the new capture and announces it with that capture's grants." WITH "The agent now sets the active screen size only when capture starts, taking the size and grants it announces from that capture."
- REPLACE "The full-screen window uses the same size instead of asking Windows again. This keeps the screen window, the grant list and the announced size describing the same framebuffer." WITH "The full-screen window uses that size instead of querying Windows again, so the window, announced size and grants describe the same framebuffer."
- DELETE "`SetVideoMode()` still saves the mode it set to the registry, with the same values as before."
- DELETE "The local page-count macros are replaced by `NUM_PAGES` from qubes-gui-protocol.h."
- REPLACE "In seamless mode the agent now sees the in-guest change and asks for the host size again. That is seamless mode's existing rule, which used to miss in-guest changes." WITH "In seamless mode the agent now detects in-guest changes and reapplies the existing rule to request the host size."
- DELETE "I only ran a shrink, not a grow."

### Reader

1. Changing the display resolution inside a Windows qube can leave its windows blank in seamless mode. The agent now gets the screen dimensions and framebuffer grants from the same capture and requests the host resolution again.

2. Users who change the resolution inside Windows lose the contents of their seamless windows in dom0. Shrinking the desktop also makes the agent read past the new grant list. Resizing from dom0 is unaffected.

3. The agent updates the active screen size when capture starts, uses that size for the full-screen window and grant announcement, and reapplies the host resolution in seamless mode after an in-guest change.

4. The capture already supplies the dimensions and grants for the new framebuffer. Taking both from that capture avoids stale dimensions and a separate Windows query that could return a different size.

5. I’d check both shrinking and enlarging the desktop, whether requesting the host resolution can trigger a resize loop, and whether ordinary dom0 resizes and full-screen mode still work. Does the fix also work if Windows refuses the requested host resolution?

6. “The GUI daemon logs `xcb_shm_attach_fd failed` and `BadAccess`.”

   “Written with AI assistance: AI models found the bug, wrote the patch and this text, and built and ran the live test on bare-metal Qubes OS 4.3.2; no step was checked by hand.”

7. Yes. I’d want to see that the windows actually display and update correctly after both kinds of resolution change. The absence of new GUI daemon errors alone wouldn’t establish that.

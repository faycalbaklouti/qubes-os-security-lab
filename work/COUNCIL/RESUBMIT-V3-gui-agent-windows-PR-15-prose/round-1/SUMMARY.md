# Council RESUBMIT-V3-gui-agent-windows-PR-15-prose, round 1 (prose, QubesOS/qubes-gui-agent-windows), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 40 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 28 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |
| cut commit-msg.txt: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 33 s |
| reader commit-msg.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-agent-windows-PR-15-prose/round-1/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In a Windows qube in seamless mode, the qube's windows go blank in dom0 after the resolution is changed inside Windows, for example in Windows display settings." WITH "In seamless mode, changing the resolution inside Windows makes the qube's windows go blank in dom0."
- REPLACE "A mode change makes the agent restart its screen capture, and the new capture shares a framebuffer sized for the new desktop." WITH "A mode change restarts capture with a framebuffer sized for the new desktop."
- REPLACE "The size the agent then announces to the GUI daemon comes from two globals that only the agent's own mode switch updates, so after an in-guest change it announces the old size with a grant count for it." WITH "Only the agent's own mode switch updates the two globals used to announce the size and grant count to the GUI daemon. After an in-guest change, both still describe the old desktop."
- REPLACE "On a shrink it reads past the end of the new grant list, on a grow it sends too few grants." WITH "When the desktop shrinks, the agent reads past the new grant list. When it grows, the agent sends too few grants."
- REPLACE "With this change the capture start is the one place that sets the active screen size: each time capture starts, the agent takes the size from the new capture and announces it with that capture's grants." WITH "Only capture startup now sets the active screen size. The agent announces the capture's size with its grants."
- REPLACE "The mode switch no longer sets the active size; it still saves the mode it set to the registry, with the same values as before." WITH "The mode switch still saves the selected mode to the registry."
- REPLACE "The screen window, the grant list and the announced size have to describe the same framebuffer, so they all take the size of the capture that made it." WITH "The screen window, grant list and announced size must describe the same framebuffer."
- REPLACE "The local page-count macros are replaced by `NUM_PAGES` from qubes-gui-protocol.h." WITH "`NUM_PAGES` from qubes-gui-protocol.h replaces the local page-count macros."
- REPLACE "One effect beyond the bug: in seamless mode, after a resolution change inside Windows, the agent now sees the new size and asks for the host size again. That is seamless mode's existing rule, which missed in-guest changes before." WITH "Seamless mode's existing rule to match the host size now also applies after an in-guest resolution change: the agent sees the new size and requests the host size again."
- DELETE "I only ran a shrink live."
- REPLACE "I ran this on bare-metal Qubes OS 4.3.2 with a Windows 11 qube in seamless mode, on stock Qubes Windows Tools 4.3.0-1 with only `gui-agent.exe` replaced by a build from this branch." WITH "I tested a Windows 11 qube in seamless mode on bare-metal Qubes OS 4.3.2, replacing only `gui-agent.exe` in stock Qubes Windows Tools 4.3.0-1 with this branch's build."

### Reader

1. In seamless mode, changing the resolution inside Windows leaves the GUI agent reporting the old desktop size for a new framebuffer. The fix takes the dimensions and grant count from the same capture so dom0 can display the qube's windows again.

2. Windows qube users who change resolution inside Windows see their seamless windows go blank in dom0. Shrinking the desktop makes the agent read past the grant list; enlarging it makes the agent send too few grants. Resizing from dom0 is unaffected.

3. Capture startup becomes the only place that sets the active screen size. The agent uses that size for both the grants and the full-screen window announcement, uses the protocol's `NUM_PAGES` macro, and requests the host resolution again in seamless mode.

4. Capture startup runs regardless of who initiated the resolution change. Taking the dimensions from the capture keeps the window announcement and grant count consistent with the framebuffer they describe.

5. I'd check both shrinking and enlarging the desktop, confirm that restoring the host resolution doesn't cause repeated mode switches, and verify that resizing from dom0 and changing resolution outside seamless mode still work. I'd also check that the replacement page-count macro gives the right count for framebuffers that don't end on a page boundary.

6. I would have skimmed or skipped these sentences:

   > The dom0 GUI daemon logs `xcb_shm_attach_fd failed for window ...` and `ErrorHandler: BadAccess (attempt to access private resource denied)`.

   > The mode switch still saves the selected mode to the registry.

   > The screen window, grant list and announced size must describe the same framebuffer.

   > Written with AI assistance: AI models found the bug, wrote the patch, the commit message and this text, and ran the build and the live test on bare-metal Qubes OS 4.3.2; the proof page lists the model for each step, and nothing was checked by hand.

7. Yes. The visible trace summaries mention only the change to 800x600. I'd want to see whether the test covered enlargement too, and whether the windows actually remained visible and usable after the agent restored the host resolution.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-agent-windows-PR-15-prose/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The Windows GUI agent is changing how it sizes screen grants. It will use the size of the captured screen.

2. Not stated.

3. It uses the capture size to determine the size of screen grants.

4. Not stated.

5. What size does the agent use today, and when does it differ from the capture size? What happens to the displayed image when they differ? Does the fix also work after a resolution change?

6. None.

7. Yes. I’d want to see a case where the two sizes differ and what changes for the user before and after the fix.

## commit-msg.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-agent-windows-PR-15-prose/round-1/cut-commit-msg.txt` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "old size. So the agent announces the old size with a grant count" WITH "old size, so the agent announces it with a grant count"
- REPLACE "on a shrink it reads past the end of the new grant" WITH "on a shrink it reads past the new grant"
- REPLACE "Set the active size where the capture starts, and send it with that" WITH "Set the active size at capture start and send it with that"
- REPLACE "since all three have to" WITH "since all three must"
- REPLACE "as it already did for its own changes" WITH "as it did for its own changes"

### Reader

1. The Windows GUI agent can send screen grants for the wrong resolution after a user changes the resolution inside Windows. The fix takes the active dimensions from the screen capture so the framebuffer, grants and full-screen window agree.

2. Users running Windows qubes in seamless mode see blank windows in dom0 after changing the guest resolution. The agent reads past the grant list when the resolution shrinks and sends too few grants when it grows.

3. The agent sets the active dimensions when capture starts. `SetVideoMode` still saves the requested mode for the next start. Seamless mode requests the host resolution again after an in-guest change, and the agent uses the protocol’s `NUM_PAGES` macro.

4. Every resolution change restarts capture, but only changes initiated by the agent update the old globals. Capture start is the common point where the actual framebuffer dimensions are known.

5. I’d check both shrinking and growing the desktop, including whether seamless mode returns to the host resolution without repeatedly restarting capture. I’d also check that full-screen mode and saved resolution settings still work after a restart.

6. “The local page-count macros are replaced by NUM_PAGES from qubes-gui-protocol.h.”

7. Yes. I’d want to see both directions tested on a Windows qube and confirm that the windows remain usable after the resolution changes. There’s no “Testing and verification” section in the rendered commit message.

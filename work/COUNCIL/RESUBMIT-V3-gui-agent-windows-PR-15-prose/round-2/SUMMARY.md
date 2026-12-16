# Council RESUBMIT-V3-gui-agent-windows-PR-15-prose, round 2 (prose, QubesOS/qubes-gui-agent-windows), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 34 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 49 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 22 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |
| cut commit-msg.txt: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 33 s |
| reader commit-msg.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-agent-windows-PR-15-prose/round-2/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A resize started from dom0 is not affected." WITH "Resizes from dom0 are unaffected."
- REPLACE "Only the agent's own mode switch updates the two globals used to announce the size and grant count to the GUI daemon. After an in-guest change, both still describe the old desktop." WITH "Only the agent's own mode switch updates the two globals that determine the announced size and grant count. An in-guest change leaves both stale."
- REPLACE "When the desktop shrinks, the agent reads past the new grant list. When it grows, the agent sends too few grants." WITH "On shrink, the agent reads past the new grant list. On growth, it sends too few grants."
- REPLACE "Only capture startup now sets the active screen size. The agent announces the capture's size with its grants." WITH "Only capture startup now sets the active screen size, which the agent announces with the capture's grants."
- REPLACE "The full-screen window announcement uses the same size instead of asking Windows again." WITH "The full-screen window announcement reuses that size without querying Windows again."
- REPLACE "The mode switch still saves the selected mode to the registry." WITH "The mode switch still saves the mode to the registry."
- REPLACE "Seamless mode's existing rule to match the host size now also applies after an in-guest resolution change: the agent sees the new size and requests the host size again." WITH "In seamless mode, the agent now detects in-guest resolution changes and requests the host size again."
- REPLACE "With Notepad open, I lowered the resolution to 800x600 inside Windows with `ChangeDisplaySettings()` and set it back to 1024x768 20 s later." WITH "With Notepad open, I used `ChangeDisplaySettings()` inside Windows to lower the resolution to 800x600 and restore 1024x768 20 s later."
- REPLACE "After: gui-agent log after the same change (this branch; dom0 GUI daemon log has no new lines)" WITH "After: gui-agent log (this branch, 800x600; no new dom0 GUI daemon entries)"

### Reader

1. Changing the resolution inside a Windows qube in seamless mode leaves the GUI agent announcing dimensions that no longer match its framebuffer. The fix makes capture startup responsible for the active dimensions and asks Windows to return to the host resolution.

2. Users who change the resolution inside Windows see their seamless windows go blank in dom0. Shrinking the desktop makes the agent read past the grant list; enlarging it makes the agent send too few grants. Resizing from dom0 works.

3. Capture startup sets the active dimensions, and the screen window announcement and grant count use those dimensions. The agent also detects resolution changes inside Windows, requests the host size again in seamless mode and uses the protocol's `NUM_PAGES` macro.

4. Capture startup knows the actual framebuffer dimensions regardless of who initiated the mode change. Using that single source keeps the announced dimensions and grant list consistent.

5. I'd check both shrinking and enlarging the desktop, whether restoring the host resolution can trigger repeated mode changes, and whether resizing from dom0 and full-screen mode still work. I'd also check what happens if Windows rejects the requested host resolution.

6. I skimmed these sentences:
   - “The dom0 GUI daemon logs `xcb_shm_attach_fd failed for window ...` and `ErrorHandler: BadAccess (attempt to access private resource denied)`.”
   - “The mode switch still saves the mode to the registry.”
   - “`NUM_PAGES` from qubes-gui-protocol.h replaces the local page-count macros.”
   - “Written with AI assistance: AI models found the bug, wrote the patch, the commit message and this text, and ran the build and the live test on bare-metal Qubes OS 4.3.2, with no step checked by hand.”

7. Yes. The visible trace summaries mention only 800x600. I'd want to see whether both directions were tested, whether the windows actually displayed correctly afterward, and whether normal resizing still worked.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-agent-windows-PR-15-prose/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This changes how the Windows GUI agent sizes screen grants. It uses the size of the captured screen.

2. Not stated.

3. It uses the capture size to determine the size of screen grants.

4. Not stated.

5. When does the capture size differ from the size currently used? What happens to the display in that case? Does the fix handle resolution changes while the agent is running?

6. None.

7. Yes. I'd want to see the failure before the fix and the resulting display afterward. The title alone doesn't tell me what users experience.

## commit-msg.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-agent-windows-PR-15-prose/round-2/cut-commit-msg.txt` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A mode change restarts the screen capture" WITH "A mode change restarts capture"
- REPLACE "After an in-guest change they still hold the" WITH "After an in-guest change they retain the"
- REPLACE "old size, so the agent announces it with a grant count computed for it:" WITH "old size, so the agent announces that size and its grant count:"
- REPLACE "The local page-count macros are replaced by" WITH "Replace the local page-count macros with"

### Reader

1. The Windows GUI agent can send dom0 screen dimensions and a grant count that no longer match the captured framebuffer. The fix takes the dimensions from the capture itself, regardless of what triggered the resolution change.

2. Users who change the resolution inside Windows while running in seamless mode see their qube’s windows go blank in dom0. Shrinking the desktop makes the agent read past the grant list; enlarging it makes the agent send too few grants.

3. The agent sets the active dimensions when capture starts and uses them for both the screen grants and the full-screen window. `SetVideoMode` still saves the requested mode for the next start. Seamless mode now requests the host resolution again after an in-guest change. The agent also uses the protocol’s `NUM_PAGES` macro.

4. Capture restarts for either kind of resolution change, whereas `SetVideoMode` only knows about changes the agent initiates. Capture therefore has the dimensions that match the actual framebuffer and grant list.

5. I’d check both shrinking and enlarging the desktop from inside Windows, whether seamless mode returns to the host resolution without repeatedly switching modes, and whether agent-initiated changes and saved settings still work after a restart.

6. “Replace the local page-count macros with NUM_PAGES from qubes-gui-protocol.h.”

7. Yes, if available in the PR. I’d want to see both directions of resolution change tested on a Windows qube and confirm that the windows remain visible when the agent restores the host resolution. No testing section appears in this commit message.

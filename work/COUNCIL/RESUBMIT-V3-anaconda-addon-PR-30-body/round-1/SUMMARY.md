# Council RESUBMIT-V3-anaconda-addon-PR-30-body, round 1 (prose, QubesOS/qubes-anaconda-addon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round1.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 44 s |
| reader body-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-anaconda-addon-PR-30-body/round-1/cut-body-round1.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised sys-usb, for example one taken over through a malicious USB device, could type commands into dom0 through its USB keyboard." WITH "A sys-usb compromised by a malicious USB device, for example, could type commands into dom0 through its USB keyboard."
- REPLACE "When sys-usb's keyboard connected, dom0's qrexec log showed it allowed to dom0." WITH "When sys-usb's keyboard connected, dom0's qrexec log recorded `allowed to dom0`."
- REPLACE "That box is ticked by default unless the system booted from a USB disk." WITH "That's the default unless the system booted from a USB disk."
- REPLACE "The keyboard box then starts ticked, and unticking it is the only way this screen offers to turn the path off." WITH "The keyboard box starts ticked. Unticking it is the screen's only way to block this path."
- REPLACE "The same option also picks dom0's boot option. So the system still boots with" WITH "The same setting controls how dom0 boots. It still uses"
- REPLACE "`apply()` saved every box on the Qubes OS screen except this one. So the Initial Setup service kept the box's start value, which is on when a USB keyboard is detected." WITH "`apply()` skipped the keyboard box, so the Initial Setup service kept its default: on when a USB keyboard is detected."
- REPLACE "This commit saves the box the same way as the mouse box above it." WITH "It now saves the keyboard choice like the mouse choice."
- REPLACE "The reverse case was ignored for the same reason: ticking the box when no USB keyboard was detected had no effect. It should work now too, but I only checked that case in the code and did not run it." WITH "The same omission made ticking the box ineffective when no USB keyboard was detected. The fix should cover that case too."
- REPLACE "Saving the box as shown has one side effect: a greyed-out keyboard box now saves as off, as the mouse box already does." WITH "A greyed-out keyboard box now saves as off, like the mouse box."
- REPLACE "Say the user unticks sys-usb, leaves the screen, comes back and ticks sys-usb again. The keyboard box is then unticked and has to be ticked again." WITH "If the user unticks sys-usb, leaves the screen and returns to tick sys-usb again, they must also retick the keyboard box."
- REPLACE "#27 reworks greyed-out boxes, and it merges cleanly with this branch." WITH "#27 reworks greyed-out boxes and merges cleanly with this branch."
- REPLACE "No keystrokes were typed into a dom0 window, and I did not test real hardware, UEFI, or a dom0 updated past the ISO's packages." WITH "No keystrokes entered a dom0 window. I checked the reverse case only in code. Hardware, UEFI and newer dom0 packages were untested."

### Reader

1. Initial Setup ignores the user's choice about whether to trust a USB keyboard connected to sys-usb. The fix makes the saved keyboard policy reflect the checkbox, including when the user turns automatic acceptance off.

2. On a fresh graphical installation with a USB keyboard detected and sys-usb enabled, unchecking automatic acceptance still leaves sys-usb allowed to send keyboard input to dom0. A compromised sys-usb could use that permission to type commands into dom0. Existing installations retain the permissive policy.

3. `apply()` now saves the keyboard choice the same way it saves the mouse choice. A disabled checkbox saves as off. The change should also honor an explicit opt-in when no USB keyboard was detected.

4. The service already handles the setting, but it falls back to the detected hardware when the GUI doesn't save a choice. Following the mouse implementation fixes the omission where it occurs.

5. I'd check what policy replaces `allow` when the box is unticked, whether a user with only a USB keyboard can still log in after unlocking the disk, and whether the explicit opt-in works without a keyboard present during setup. I'd also check that the behavior after disabling and re-enabling sys-usb agrees with #27.

6. I would have skimmed these sentences:

   > That's the default unless the system booted from a USB disk.

   > The keyboard box starts ticked.

   > Unticking it is the screen's only way to block this path.

   > #27 reworks greyed-out boxes and merges cleanly with this branch.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a nested VM, with nothing checked by hand.

7. Yes. The visible text establishes that dom0 allowed the connection before the fix. I'd open the testing section to see what happened to the same connection afterward and whether the keyboard still worked at the disk passphrase and login prompts.

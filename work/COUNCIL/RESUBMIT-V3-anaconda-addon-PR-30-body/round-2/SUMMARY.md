# Council RESUBMIT-V3-anaconda-addon-PR-30-body, round 2 (prose, QubesOS/qubes-anaconda-addon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round2.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 35 s |
| reader body-round2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-anaconda-addon-PR-30-body/round-2/cut-body-round2.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "That stays possible even after the user unticks" WITH "This works even after the user unticks"
- REPLACE "On a fresh Qubes OS 4.3.2 install with the box unticked, initial setup still wrote" WITH "With the box unticked, Qubes OS 4.3.2 still wrote"
- REPLACE "The same setting controls how dom0 boots. It still uses" WITH "Ignoring the choice also leaves dom0 booting with"
- REPLACE "It now saves the keyboard choice like the mouse choice." WITH "It now saves the keyboard choice."
- REPLACE "The same omission made ticking the box ineffective when no USB keyboard was detected. The fix should cover that case too." WITH "When no USB keyboard was detected, ticking the box also had no effect. The fix should cover both cases."
- REPLACE "If the user unticks sys-usb, leaves the screen and returns to tick sys-usb again, they must also retick the keyboard box." WITH "Users who untick sys-usb, leave the screen and return to retick sys-usb must also retick the keyboard box."
- REPLACE "Systems already installed with the box unticked keep `allow` until someone changes the policy line by hand." WITH "Existing installs with the box unticked keep `allow` until the policy line is changed by hand."

### Reader

1. Initial Setup ignores the user's choice about whether to trust a USB keyboard connected through sys-usb. The change makes the keyboard checkbox control that decision and treats a disabled checkbox as off.

2. On Qubes OS 4.3.2, users who enable sys-usb during graphical first boot and untick automatic keyboard acceptance can still end up allowing keyboard input into dom0. A compromised sys-usb could then type commands into dom0. Conversely, users without a detected USB keyboard can't enable automatic acceptance by ticking the box.

3. `apply()` now saves the keyboard checkbox state. A greyed-out checkbox saves as off, so users who disable sys-usb and later re-enable it must explicitly re-enable keyboard acceptance. Existing installations retain their policy.

4. The Initial Setup service already has a default based on keyboard detection. Saving the user's choice overrides that default, and treating a disabled checkbox as off matches the mouse checkbox.

5. I'd check both directions of the override, the resulting qrexec policy and boot arguments, and whether users with only a USB keyboard can still unlock their disk after declining automatic acceptance. I'd also check whether the interface makes that consequence clear.

6. I skimmed these sentences:
   - “When sys-usb's keyboard connected, dom0's qrexec log recorded `allowed to dom0`.”
   - “That's the default unless the system booted from a USB disk.”
   - “The keyboard box starts ticked.”
   - “The fix should cover both cases.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a nested VM, with nothing checked by hand.”

7. Yes. “The fix should cover both cases” leaves me unsure whether both were tested. I'd also want to see what the nested VM test established about keyboard availability at the disk passphrase prompt.

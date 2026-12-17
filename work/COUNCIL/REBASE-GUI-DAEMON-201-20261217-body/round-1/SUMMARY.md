# Council REBASE-GUI-DAEMON-201-20261217-body, round 1 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-draft.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 33 s |
| reader body-draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-draft.md

Cut text: `/srv/lanes/council/REBASE-GUI-DAEMON-201-20261217-body/round-1/cut-body-draft.md` (11 cuts applied, 0 not found in the text).

### Cuts

- DELETE " and tooltips"
- REPLACE "The first commit adds `xfce4-screensaver` to the default list and to the `--help` text, which the man page is generated from." WITH "The first commit adds `xfce4-screensaver` to the default list and to `--help`, the source for the man page."
- DELETE "With the name in the list, a popup still shows through."
- REPLACE "When a qube maps a popup again, the popup is often already below the locker, because unmapping keeps the stacking order." WITH "A remapped popup is often already below the locker because unmapping preserves the stacking order."
- REPLACE "`restack_windows()` stops its search at the popup and finds no screensaver, so `handle_map()` raises the popup above the lock screen." WITH "`restack_windows()` stops at the popup and misses the screensaver, so `handle_map()` raises the popup above the lock screen."
- REPLACE "It also restacks the popup before mapping it. That way a new popup isn't drawn above the lock screen while the stacking order is queried." WITH "It restacks the popup before mapping it so a new popup isn't drawn above the lock screen during the stacking query."
- REPLACE "A user reported popups above the lock screen in QubesOS/qubes-issues#10465, but that report is about notifications. I tested qube popups, not notifications, so this PR is related to the issue but doesn't fix it." WITH "A user reported notifications above the lock screen in QubesOS/qubes-issues#10465. This fix covers qube popups and doesn't fix that issue."
- REPLACE "I ran this on Qubes OS 4.3.2 on real hardware, in dom0 with xfwm4 and the real xfce4-screensaver lock screen." WITH "I tested in dom0 on Qubes OS 4.3.2 hardware with xfwm4 and the xfce4-screensaver lock screen."
- REPLACE "I built RPMs from the package spec and installed them one after the other:" WITH "I built RPMs from the package spec and installed them in order:"
- REPLACE "On `main`, with the blank lock screen, the popup was above the lock screen in every sample where it was mapped, and it showed in 143 of 5,270 frames." WITH "On `main`, the popup was above the blank lock screen in every mapped sample and showed in 143 of 5,270 frames."
- REPLACE "Unlocked, the popup is still the top-most window, and the checks from #193 give the same results on this branch as on `main`." WITH "Unlocked, the popup stays on top. The #193 checks match `main`."

### Reader

1. This fixes two ways a qube's popup can appear above the lock screen. The GUI daemon doesn't recognize the default Qubes 4.3 locker, and it can raise a remapped popup above a locker it does recognize.

2. Qubes OS 4.3 users can see menus and other qube popups over the locked desktop. The text doesn't claim that anyone can unlock the screen or interact with those windows.

3. It adds `xfce4-screensaver` to the default screensaver list and updates `--help`. It searches the entire window stack for a locker and positions the popup before mapping it.

4. Unmapping preserves the stacking order, so stopping at the popup can miss a locker above it. Restacking before mapping also prevents a new popup from briefly appearing above the locker while the daemon queries the stack.

5. I'd check that both new and remapped popups stay below an active locker, that ordinary menus still appear on top when unlocked, and that `xscreensaver` still works. I'd also check how the default list change fits with #194.

6. I would have skimmed these sentences:

   > A user reported notifications above the lock screen in QubesOS/qubes-issues#10465.

   > #194 (still open) adds `kscreenlocker_greet` to the same default list.

   > Written with AI assistance: AI agents wrote the patch and this text and ran the tests, with nothing checked by hand (patch and rebase by Claude Opus 5.5 and reviewed by GPT 6.3 Astra, text by Claude Opus 5.5 and cut by GPT 6.3 Astra).

7. Yes. I'd want to know how the tests distinguish a popup that never appears above the locker from one that appears briefly and then moves below it. A final stacking sample alone wouldn't establish that.

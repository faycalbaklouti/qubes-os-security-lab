# Council RESUBMIT-V3-gui-daemon-2-PR-201-body, round 1 (prose, QubesOS/qubes-gui-daemon), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 39 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 28 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-2-PR-201-body/round-1/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On Qubes OS 4.3, a qube's popups can be drawn above the xfce4-screensaver lock screen. Popups here means menus, tooltips and other override-redirect windows." WITH "On Qubes OS 4.3, a qube's override-redirect windows, such as menus and tooltips, can appear above the xfce4-screensaver lock screen."
- REPLACE "The first commit adds `xfce4-screensaver` to the default list. It also adds it to the `--help` text, which the man page is generated from." WITH "The first commit adds `xfce4-screensaver` to the default list and the `--help` text used to generate the man page."
- DELETE "With the name in the list, popups still showed through."
- REPLACE "A popup that the qube maps again is often already below the locker, because an earlier map moved it there and unmapping doesn't change the stacking order." WITH "A remapped popup is often already below the locker because unmapping preserves its previous stacking order."
- REPLACE "`restack_windows()` stops its search when it reaches the popup itself, so it finds no screensaver. `handle_map()` then raises the popup above the lock screen." WITH "`restack_windows()` stops at the popup and misses the screensaver above it, so `handle_map()` raises the popup above the lock screen."
- REPLACE "It also restacks the popup before mapping it, so a new popup isn't drawn above the lock screen while the stacking order is being queried." WITH "It restacks the popup before mapping it so a new popup can't appear above the lock screen during the stacking query."
- REPLACE "This is related to QubesOS/qubes-issues#10465, but I can't confirm it fixes the reporter's case." WITH "I can't confirm this fixes the reporter's case in QubesOS/qubes-issues#10465."
- REPLACE "The default notification proxy has dom0 draw the notifications, and those didn't show through in my test." WITH "Notifications drawn by dom0 through the default proxy didn't show through in my test."
- REPLACE "Bubbles drawn inside a qube are covered only if the qube's notification daemon uses override-redirect windows, and xfce4-notifyd doesn't by default." WITH "In-qube notifications are covered only if the daemon uses override-redirect windows. xfce4-notifyd doesn't by default."
- REPLACE "This overlaps with #193, which changes the code around the same `XMapWindow()` call. It also overlaps with #194, which adds `kscreenlocker_greet` to the same default list." WITH "This overlaps with #193 around the same `XMapWindow()` call and with #194, which adds `kscreenlocker_greet` to the same default list."
- REPLACE "With the default blank saver, the popup appeared in 19 of 2841 frames of dom0's screen with the stock package, in 5 of 2501 with the first commit only, and in 0 of 3030 with both commits." WITH "With the default blank saver, the popup appeared in 19 of 2841 dom0 frames on stock, 5 of 2501 with the first commit and 0 of 3030 with both."
- REPLACE "On real hardware I put a stand-in window with xfce4-screensaver's window class in place of the lock screen." WITH "On real hardware I used a stand-in locker with xfce4-screensaver's window class."

### Reader

1. This fixes qube popups appearing above the lock screen on Qubes OS 4.3. The daemon doesn't recognize the default screensaver, and its stacking logic can raise a popup above even a recognized screensaver.

2. Users who lock their screens with xfce4-screensaver can have menus and tooltips from their qubes visible over the lock screen. The reported notification problem in #10465 remains unconfirmed.

3. It adds `xfce4-screensaver` to the default screensaver list and updates the help text. It also searches the entire window stack, raises the popup only if no screensaver is present, and restacks it before mapping.

4. Adding the missing screensaver alone wouldn't fix remapped popups. The current search can stop below the screensaver and mistakenly raise the popup. Restacking before mapping also prevents a new popup from briefly appearing above the locker.

5. I'd check that new and remapped popups stay below the locker without even a single visible frame, that menus still stack correctly when unlocked, and how this should be merged alongside #193 and #194.

6. I skimmed the disclosure: “Written with AI assistance: A user reported the bug, and AI agents wrote the patch and this text and ran the tests on Qubes OS 4.3.2 in a virtual machine and on real hardware, with nothing checked by hand.”

7. Yes. I'd want to see how the tests detect brief exposure during mapping, whether they cover both new and remapped popups, and what normal unlocked behavior was checked.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-daemon-2-PR-201-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is about the stacking order of qube popups and the xfce4-screensaver lock screen. The lock screen should stay above those popups.

2. The title implies that qube popups can appear over the lock screen for users of xfce4-screensaver. It doesn't say under what conditions.

3. It keeps qube popups below the lock screen. The mechanism is not stated.

4. Not stated.

5. I'd check whether the fix covers popups already open when the screen locks and new ones created while locked. I'd also check that popups behave normally after unlocking and that the fix doesn't rely on a window property a qube can spoof.

6. None. Only the title was visible.

7. Yes. I'd want to see the behavior before and after locking on a live Qubes system. No testing section was visible in the supplied text.

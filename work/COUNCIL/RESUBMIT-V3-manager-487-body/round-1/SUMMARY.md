# Council RESUBMIT-V3-manager-487-body, round 1 (prose, QubesOS/qubes-manager), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 64 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 25 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-manager-487-body/round-1/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "never shows a device as selected, even when its assignment has `no-strict-reset` set, and unselecting a device there and pressing Apply changes nothing. So the window can turn the option on but not off" WITH "shows no selection even when `no-strict-reset` is set. You can enable it, but deselecting a device and pressing Apply won't clear it"
- REPLACE "The window stores the port ids of those devices as `00:1f.3` and compares them with the `00_1f.3` form the device list uses, so nothing ever matches." WITH "The window stores port IDs as `00:1f.3`, which never matches the device list's `00_1f.3`."
- REPLACE "Keep the choice per device instead of per port: the window marks the rows whose assignment has the option, and the dialog and Apply compare devices, as Apply already does when it removes assignments." WITH "The dialog and Apply now compare devices instead of ports. The window marks each device whose assignment has the option."
- REPLACE "A device added in place of a missing one then doesn't inherit the missing device's choice, and a device-only assignment that matches two devices marks both." WITH "A replacement doesn't inherit the missing device's choice. A device-only assignment matching two devices marks both."
- REPLACE "Apply removes the option instead of storing `False`, which qubesd before qubes-core-admin 4.3.54 reads as on, and reads a stored value the way qubesd does, so a `False` written by another tool shows as off." WITH "Apply removes the option because qubesd before qubes-core-admin 4.3.54 treats `False` as on. Like newer qubesd, the window reads `False` from another tool as off."
- REPLACE "The row of a missing device is built from its assignment's port and device id, so Apply finds that assignment again instead of writing a new one for the port." WITH "For a missing device, the row keeps the assigned port and device ID so Apply reuses the assignment instead of creating one for the port."
- REPLACE "The PR is closed, so the branch can't take the two revised commits without losing the Reopen button; they are on the proof page as `final.patch` and get pushed here after a reopen." WITH "Updating the closed PR's branch would remove the Reopen button. The two revised commits are on the proof page as `final.patch` until the PR reopens, when I'll push them here."
- REPLACE "Official: the dialog shows the device unselected while the option is set, and unselecting it and Apply leave the option on. With the commits: the device is shown selected, unselecting and Apply remove the option, selecting it again and Apply in the same window set it again." WITH "Official: the device appeared unselected despite the option being on, and Apply left it on after deselection. With the commits, the device appeared selected. Apply cleared the option after deselection and restored it after reselection in the same window."
- REPLACE "Official again: as the first run; stock package restored, `rpm -V` clean." WITH "Restoring the official package reproduced the first result. `rpm -V` was clean."
- REPLACE "One limit: with qubesd before 4.3.54 an existing stored `False` shows as off here while that qubesd applies the option; selecting the device and Apply writes `True`, which every version reads as on." WITH "Before 4.3.54, qubesd applies a stored `False` even though the window shows it as off. Selecting the device and pressing Apply writes `True`, which all versions read as on."
- REPLACE "The dialog for a device whose assignment has the option, official package and with the commits:" WITH "With the option set, before and after the fix:"

### Reader

1. Qube Settings doesn't show which PCI devices have strict reset disabled, and users can't reliably turn it back on. The fix matches devices to their assignments rather than comparing differently formatted port IDs.

2. Users who set `no-strict-reset` see an empty selection when they reopen the dialog. Deselecting a device and clicking Apply leaves the option enabled.

3. The dialog selects devices whose assignments have the option, and Apply removes the option when deselected. It preserves assignments for missing devices, handles assignments matching multiple devices, and avoids transferring the setting to a replacement device.

4. The existing port IDs use incompatible formats. Matching devices also respects which devices an assignment covers. Removing the option works with older qubesd versions that interpret `False` as enabled.

5. I'd check what happens when a user deselects just one of two devices covered by the same assignment. I'd also check that Apply preserves unrelated assignment options and that the commits eventually pushed match the tested `final.patch`.

6. I would have skimmed these sentences:

   > A device-only assignment matching two devices marks both.

   > Updating the closed PR's branch would remove the Reopen button.

   > Written with AI assistance: Claude Fable 5.1 wrote the code, the tests and this text, GPT 6.3 Astra reviewed them, and the live runs and screenshots come from a script on a real Qubes OS 4.3.2 system with nothing checked by hand.

7. Yes. I'd want to see the dialog before and after the fix and confirm that Apply actually changes the stored assignment. I'd also open it to find the revised patch, since the PR branch doesn't contain it yet.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-manager-487-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This concerns the PCI `no-strict-reset` option in Qube Settings. It would let users see and clear that option.

2. not stated

3. Qube Settings will display the PCI `no-strict-reset` option and allow users to clear it.

4. Not stated.

5. Does Settings reflect the saved option for each device? Does clearing it persist after reopening Settings without changing other device options?

6. None.

7. Yes. I'd want to see the option before and after clearing it on a real Qubes system. No testing section is visible in the supplied text.

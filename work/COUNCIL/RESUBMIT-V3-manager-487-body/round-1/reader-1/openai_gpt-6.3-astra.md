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

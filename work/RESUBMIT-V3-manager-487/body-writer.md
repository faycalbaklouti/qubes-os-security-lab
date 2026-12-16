In Qube Settings, on the Devices tab, the dialog behind "Configure strict reset for PCI devices" never shows a device as selected, even when its assignment has `no-strict-reset` set. Unselecting a device there and pressing Apply changes nothing either. So the window can turn the option on but not off. @marmarek reported this in QubesOS/qubes-issues#5554, and it is still the same with qubes-manager 4.3.25-1 on Qubes OS 4.3.2 and on `main`. The window stores the port ids of those devices as `00:1f.3` and compares them with the `00_1f.3` form the device list uses, so nothing ever matches.

This change keeps the choice per device instead of per port. The window marks the rows of the devices tab whose assignment has the option, and the dialog and Apply compare devices, as Apply already does when it removes assignments. Apply removes the option instead of storing `False`, because qubesd before qubes-core-admin 4.3.54 reads a stored `False` as on. A stored value is read the way qubesd reads it, so a `False` written by another tool shows as off. After Apply the window keeps what it applied, so a second change in the same window works. Per device rather than per port, so that a device added in place of a missing one doesn't inherit the missing device's choice, and a device-only assignment that matches two devices marks both. The row of a missing device is now built from its assignment's port and device id, and one rule says which assignments a row stands for: a present device's row stands for every assignment that matches it, a missing device's row for its own only. So Apply finds a missing device's assignment again instead of writing a new port assignment, and a device-only assignment with several devices no longer makes Apply raise.

The PR is closed, so I can't update its branch without losing the Reopen button. The two revised commits are in the proof folder as `final.patch`; I'll push them here once it is reopened.

Fixes QubesOS/qubes-issues#5554

Claude Fable 5.1 wrote the code, the tests and this text, GPT 6.3 Astra reviewed them, and a Gemini 4 Carbon audit lane picked up the issue.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2, first with the official qubes-manager 4.3.25-1 package, then with the tag plus these two commits built from the repository's spec file, then with the official package again. With the official package the dialog shows the device unselected while the option is set, and unselecting it and Apply leave the option on. With the commits the device is shown selected, unselecting and Apply remove the option, selecting it again and Apply in the same window set it again. A device added in place of a missing one gets no option, and a device-only assignment that matches two identical network controllers shows both rows selected, where the official package shows neither. Adding a device with "no strict reset" chosen, removing it, and saving the Advanced tab work the same with both packages; the stock package is restored and `rpm -V` is clean. The repository's CI jobs in a container give pylint 10.00/10 and 426 passed, 1 skipped (`main`: 422); three of the four new tests fail on `main`, and the fourth fails with the closed head's per-port code.

I didn't test starting a qube with the device attached (I read the assignment back from qubesd) or pointer input (a script pressed the buttons), and Apply with a device-only assignment that matches several devices is covered by a unit test only. One limit: with qubesd before qubes-core-admin 4.3.54 a stored `False` shows as off here while that qubesd applies the option; selecting the device and Apply writes `True`, which every version reads as on.

The dialog for a device whose assignment has the option, official package and with the commits:

![official package: device not selected](SHOTS_URL/stock1-strict-off-strict-reset-dialog-1.png)
![with the commits: device selected](SHOTS_URL/v3-strict-off-strict-reset-dialog-1.png)

Full logs: PROOF_URL

</details>

<details><summary>Official package</summary>

test-hvm, assignment with `no-strict-reset='True'`: the dialog shows the device not selected; after unselecting it and Apply the assignment still has `no-strict-reset='True'`.

</details>

<details><summary>With the commits</summary>

test-hvm, same assignment: the dialog shows the device selected; after unselecting it and Apply the assignment has no `no-strict-reset` option. Selecting it again and Apply in the same window writes `no-strict-reset='True'`. The device added in place of the missing one is assigned without the option. The device-only assignment that matches both network controllers shows both rows selected.

</details>

<details><summary>Official package again</summary>

test-hvm: the dialog shows the device not selected, and after unselecting it and Apply the assignment still has `no-strict-reset='True'`.

</details>

<details><summary>Unit tests</summary>

Branch: pylint 10.00/10; pytest 426 passed, 1 skipped. `main`: 422 passed; the three new tests that apply there fail.

</details>

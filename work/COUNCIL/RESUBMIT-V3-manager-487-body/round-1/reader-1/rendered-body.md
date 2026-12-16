In Qube Settings, the dialog behind "Configure strict reset for PCI devices" shows no selection even when `no-strict-reset` is set. You can enable it, but deselecting a device and pressing Apply won't clear it (marmarek's QubesOS/qubes-issues#5554, still the same on `main`). The window stores port IDs as `00:1f.3`, which never matches the device list's `00_1f.3`.

The dialog and Apply now compare devices instead of ports. The window marks each device whose assignment has the option. A replacement doesn't inherit the missing device's choice. A device-only assignment matching two devices marks both. Apply removes the option because qubesd before qubes-core-admin 4.3.54 treats `False` as on. Like newer qubesd, the window reads `False` from another tool as off. For a missing device, the row keeps the assigned port and device ID so Apply reuses the assignment instead of creating one for the port.

Updating the closed PR's branch would remove the Reopen button. The two revised commits are on the proof page as `final.patch` until the PR reopens, when I'll push them here.

[collapsed: Testing and verification]

[collapsed: Official package: unselect and Apply leaves the option on]

[collapsed: With the commits: shown selected, cleared on Apply, set again, replacement and device-only cases]

[collapsed: Official package again]

[collapsed: Unit tests and lint]

Fixes QubesOS/qubes-issues#5554

Written with AI assistance: Claude Fable 5.1 wrote the code, the tests and this text, GPT 6.3 Astra reviewed them, and the live runs and screenshots come from a script on a real Qubes OS 4.3.2 system with nothing checked by hand.

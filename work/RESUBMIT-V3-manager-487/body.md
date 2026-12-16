In Qube Settings, the dialog behind "Configure strict reset for PCI devices" shows no selection even when `no-strict-reset` is set. You can enable it, but deselecting a device and pressing Apply won't clear it (marmarek's QubesOS/qubes-issues#5554, still the same on `main`). The window stores port IDs as `00:1f.3`, which never matches the device list's `00_1f.3`.

The dialog and Apply now compare devices instead of ports. The window marks each device whose assignment has the option. A replacement doesn't inherit the missing device's choice. A device-only assignment matching two devices marks both. Apply removes the option instead of storing `False`, because qubesd before qubes-core-admin 4.3.54 treats `False` as on. Like newer qubesd, the window reads `False` from another tool as off. For a missing device, the row keeps the assigned port and device ID so Apply reuses the assignment instead of creating one for the port.

Updating the closed PR's branch would remove the Reopen button. The two revised commits are on the proof page as `final.patch` until the PR reopens, when I'll push them here.

<details><summary><strong>Testing and verification</strong></summary>

Tested on bare-metal Qubes OS 4.3.2: the official qubes-manager 4.3.25-1 package, then the tag plus these two commits built from the repository's spec file, then the official package again. Official: the device appeared unselected despite the option being on, and Apply left it on after deselection. With the commits, the device appeared selected. Apply cleared the option after deselection and restored it after reselection in the same window. A device added in place of a missing one gets no option, and a device-only assignment that matches two identical network controllers shows both rows selected (the official package shows neither). Adding a device with "no strict reset" chosen, removing it, and saving the Advanced tab work the same with both packages. Restoring the official package reproduced the first result. `rpm -V` was clean.

Not tested: starting a qube with the device attached (the assignment was read back from qubesd), pointer input (a script pressed the buttons); Apply with a device-only assignment that matches several devices is covered by a unit test only. Before 4.3.54, qubesd applies a stored `False` even though the window shows it as off. Selecting the device and pressing Apply writes `True`, which all versions read as on.

With the option set, before and after the fix:

![official package: the device is listed but not selected](SHOTS_URL/stock1-strict-off-strict-reset-dialog-1.png)

![with the commits: the device is shown selected](SHOTS_URL/v3-strict-off-strict-reset-dialog-1.png)

Full logs, screenshots and the patch: PROOF_URL

</details>

<details><summary>Official package: unselect and Apply leaves the option on</summary>

```
$ qvm-device pci assign --required -o no-strict-reset=True test-hvm dom0:00_1f.4
$ t02.py strict-off stock1    # as user in the XFCE session on :0
  strict-reset dialog (1) lists (device, selected): [('00:1f.4 PCI_Serial_Bus: Intel Corporation Tiger Lake-H SMBus Controller', False)]
  assignments after Apply (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:0x8086:0x43a3::p0c0500 mode=required options=no-strict-reset=True
```

</details>

<details><summary>With the commits: shown selected, cleared on Apply, set again, replacement and device-only cases</summary>

```
$ t02.py strict-off v3    # as user in the XFCE session on :0
  strict-reset dialog (1) lists (device, selected): [('00:1f.4 PCI_Serial_Bus: Intel Corporation Tiger Lake-H SMBus Controller', True)]
  assignments after Apply (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:0x8086:0x43a3::p0c0500 mode=required options=-
$ t02.py strict-on v3
  assignments after the first Apply (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:0x8086:0x43a3::p0c0500 mode=required options=no-strict-reset=True
  assignments after the second Apply (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:0x8086:0x43a3::p0c0500 mode=required options=-
$ t02.py replace v3
  assignments after the replacement (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:* mode=required options=-
$ t02.py device-only v3
  strict-reset dialog (device-only) lists (device, selected): [('00:1b.0 -> 00:00.0 Network: Intel Corporation Ethernet Controller X550', True), ('00:1b.0 -> 00:00.1 Network: Intel Corporation Ethernet Controller X550', True)]
```

</details>

<details><summary>Official package again</summary>

```
$ t02.py strict-off stock2    # as user in the XFCE session on :0
  strict-reset dialog (1) lists (device, selected): [('00:1f.4 PCI_Serial_Bus: Intel Corporation Tiger Lake-H SMBus Controller', False)]
  assignments after Apply (fresh read from qubesd):
    test-hvm pci dom0:00_1f.4:0x8086:0x43a3::p0c0500 mode=required options=no-strict-reset=True
```

</details>

<details><summary>Unit tests and lint</summary>

```
$ PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager
Your code has been rated at 10.00/10
$ PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh
426 passed, 1 skipped in 59.55s
```

On `main` with the tests: `test_605`, `test_608` and `test_609` fail; 422 passed without them.

</details>

Fixes QubesOS/qubes-issues#5554

Written with AI assistance: Claude Fable 5.1 wrote the code, the tests and this text, GPT 6.3 Astra reviewed them, and the live runs and screenshots come from a script on a real Qubes OS 4.3.2 system with nothing checked by hand.

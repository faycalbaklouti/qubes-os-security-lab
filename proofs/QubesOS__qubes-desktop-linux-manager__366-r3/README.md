# qubes-desktop-linux-manager#366: device names in the devices menu

The devices tray menu reads a device's name as Pango markup. The qube that provides the device sets that name. Tags in a name change how dom0's menu looks, and a bare `&` leaves the label empty. The fix escapes device data with `GLib.markup_escape_text()` where it enters the markup, so the widget's own formatting stays.

The branch has two commits: the fix, then the test. Its tree is `f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4`, the same tree as the revision `7a335589` that the live run below installed. Only the commit layout and the messages differ.

## Live run on Qubes OS 4.3.2

The full run is on its own page: [QubesOS__qubes-desktop-linux-manager__366-r2](../QubesOS__qubes-desktop-linux-manager__366-r2/README.md). It ran on Qubes OS 4.3.2 in a virtual machine, with the change backported onto `v4.3.26`, because a dom0 package built from `main` doesn't install on 4.3. Root in a throwaway qube wrote two USB devices into that qube's QubesDB, which is where a USB qube publishes its devices.

| Device as dom0 lists it | released `4.3.26-1` | `4.3.26` + this change |
|---|---|---|
| `Mouse: CHERRY Wireless Mouse & Keyboard` (the usb.ids name of 046a:002a) | row and submenu header empty | name shown, then the NEW marker |
| `USB_Storage: <span foreground="red" size="xx-large"><b>FAKE DOM0</b></span> SER123` | "FAKE DOM0" in large red letters | the tags shown as text |
| ordinary block device, microphone, attach submenu | normal | normal |

The decisive line of the released package's journal (the run log cuts it after "semicolon"):

```
Failed to set text 'Mouse: CHERRY Wireless Mouse & Keyboard' from markup due to error parsing markup: Error on line 1: Entity did not end with a semicolon
```

The patched widget logs no such line. The screenshots are [366-official-menu.png](../QubesOS__qubes-desktop-linux-manager__366-r2/366-official-menu.png) and [366-patched-menu.png](../QubesOS__qubes-desktop-linux-manager__366-r2/366-patched-menu.png).

## Unit test and CI

`unit-and-ci.txt` holds the runs in the repository's CI image. The fix commit alone passes the existing suite: 446 passed, 1 skipped. With the test commit, 447 passed, 1 skipped. Pylint gives 10.00/10, and mypy and black are clean on both commits. The new test fails on the code of `main`, because GTK can't parse the name and leaves the label empty. It passes on the branch and fails again with the fix commit reverted.

The CI ran on commits `efcd605` and `720995f`. The test commit's message was reworded afterwards (commits `8a10e3f` and `4caa616`), and the trees are the same.

## Not covered

The "This device is a child of ..." line wasn't shown live, because dom0 rejects a parent id with markup characters before it reaches the menu, so only the unit test covers that escape. No physical device was used.

Written with AI assistance: AI models found the bug, wrote the patch and this page, and ran the tests, with nothing checked by hand.

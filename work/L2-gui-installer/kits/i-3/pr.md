Title: Save the USB keyboard choice in initial setup

`apply()` saved every option of the Qubes OS screen except "Automatically accept USB keyboard". If a USB keyboard was detected, unticking the box changed nothing: `pillar.qvm.usb-keyboard` was still enabled, so sys-usb could send keystrokes to dom0 without a prompt. Ticking the box with no USB keyboard detected was ignored too.

This adds the missing line, written the same way as the mouse line above it.

A greyed-out box (sys-usb unticked) is now saved as unticked, the same as the mouse box. #27 changes how greyed-out boxes behave. Both PRs merge cleanly together, and the test below passes with both applied.

Testing, in dom0 on Qubes OS 4.3 (qubes-anaconda-addon 4.3.4): I loaded the spoke under real GTK with a stub D-Bus service that reports one USB keyboard, clicked the keyboard box to untick it, then called `apply()`. I passed the saved values to the installed `ConfigureDefaultQubesTask`, with qubesctl replaced by a recorder.

| | `AllowUsbKeyboard` after `apply()` | `qubesctl top.enable qvm.usb-keyboard pillar=True` |
|---|---|---|
| main | True | queued |
| this PR | False | not queued |

A pytest with stub widgets (not part of this PR) covers ticking and unticking with and without a detected keyboard: 3 of 7 cases fail on `main`, and all pass with this change. I did not run a full first boot.

Fixes QubesOS/qubes-issues#<ISSUE>

Written with AI assistance.

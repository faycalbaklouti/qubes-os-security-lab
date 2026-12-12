Tested end to end on a fresh Qubes OS 4.3.2 install from the signed ISO (Xen 4.19.5, nested KVM VM with an emulated USB keyboard on xHCI). I made two copies of the installed disk before the first boot: one kept the ISO's qubes-anaconda-addon-4.3.4-1, the other got an RPM built from `d19b7de` + this commit. On both I unticked "Automatically accept USB keyboard" in initial setup and checked dom0 after the next boot:

| | `qubes.InputKeyboard` policy | dom0 `/proc/cmdline` | sys-usb's USB keyboard (dom0 qrexec log) |
|---|---|---|---|
| 4.3.4-1 (ISO), box unticked | `allow` | `usbcore.authorized_default=0` | `sys-usb -> dom0: allowed to dom0` |
| this PR, box unticked | `deny` | `rd.qubes.hide_all_usb` | `sys-usb -> dom0: denied: denied by policy` |
| this PR, box left ticked | `allow` | `usbcore.authorized_default=0` | `sys-usb -> dom0: allowed to dom0` |

In all three runs sys-usb was created with the USB controller, started on the next boot, and dom0 reached the login screen. Not tested: real hardware, UEFI, the kickstart `%addon` path. Commands, logs, package hashes and screenshots: <PROOF_URL>

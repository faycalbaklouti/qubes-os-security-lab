Title: Save the USB keyboard choice in initial setup

`apply()` saved every option of the Qubes OS screen except "Automatically accept USB keyboard". If a USB keyboard was detected, unticking the box changed nothing: `pillar.qvm.usb-keyboard` was still enabled, so sys-usb could send keystrokes to dom0 without a prompt. Ticking the box with no USB keyboard detected was ignored too.

This adds the missing line, written the same way as the mouse line above it.

A greyed-out box (sys-usb unticked) is now saved as unticked, the same as the mouse box. #27 changes how greyed-out boxes behave. Both PRs merge cleanly together.

Tested end to end on a fresh Qubes OS 4.3.2 install from the signed ISO (Xen 4.19.5, nested KVM VM with an emulated USB keyboard on xHCI). I made copies of the installed disk before the first boot: one kept the ISO's qubes-anaconda-addon-4.3.4-1, the others got an RPM built from `d19b7de` + this commit, installed with `rpm --root`. In initial setup I kept "Use a qube to hold all USB controllers" ticked and set the keyboard box, then checked dom0 after the next boot:

| | `qubes.InputKeyboard` policy | dom0 `/proc/cmdline` | sys-usb's USB keyboard (dom0 qrexec log) |
|---|---|---|---|
| 4.3.4-1 (ISO), box unticked | `allow` | `usbcore.authorized_default=0` | `sys-usb -> dom0: allowed to dom0` |
| this PR, box unticked | `deny` | `rd.qubes.hide_all_usb` | `sys-usb -> dom0: denied: denied by policy` |
| this PR, box left ticked | `allow` | `usbcore.authorized_default=0` | `sys-usb -> dom0: allowed to dom0` |

In all three runs sys-usb was created with the USB controller, started on the next boot, and dom0 reached the login screen. Not tested: real hardware, UEFI, the kickstart `%addon` path. Logs, package hashes, scripts and screenshots: <PROOF_URL>

<details><summary>Before: 4.3.4-1 from the ISO, box unticked</summary>

```
$ rpm -q qubes-anaconda-addon
qubes-anaconda-addon-4.3.4-1.fc41.noarch
$ journalctl | grep 'top.enable qvm.usb-keyboard'   # during initial setup
INFO:program:Running... qubesctl top.enable qvm.usb-keyboard pillar=True
$ grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy
qubes.InputKeyboard * sys-usb dom0 allow
$ cat /proc/cmdline
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-... rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet usbcore.authorized_default=0
$ journalctl -b | grep qubes.InputKeyboard
qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
```

</details>

<details><summary>After: this PR, box unticked</summary>

```
$ rpm -q qubes-anaconda-addon
qubes-anaconda-addon-4.3.4-1.1.usbkbd.fc41.noarch
$ journalctl | grep 'top.enable qvm.usb-keyboard'   # during initial setup
(no output)
$ grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy
qubes.InputKeyboard * sys-usb dom0 deny
$ cat /proc/cmdline
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-... rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet rd.qubes.hide_all_usb
$ journalctl -b | grep qubes.InputKeyboard
qrexec: qubes.InputKeyboard+usb-0000_00_06.0-3+3-627-1-111+68284-0000_00_04.0-3: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:2
```

</details>

<details><summary>Regression: this PR, box left ticked</summary>

```
$ grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy
qubes.InputKeyboard * sys-usb dom0 allow
$ cat /proc/cmdline
... rhgb quiet usbcore.authorized_default=0
$ qvm-ls --fields NAME,STATE,CLASS | grep sys-usb
sys-usb           Running  DispVM
$ tail -1 /var/log/xen/console/guest-sys-usb.log
[2026-12-12 20:20:28] sys-usb login:
$ journalctl -b | grep qubes.InputKeyboard
qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
```

</details>

Fixes QubesOS/qubes-issues#<ISSUE>

Written with AI assistance.

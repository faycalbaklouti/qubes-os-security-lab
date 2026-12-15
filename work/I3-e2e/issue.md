Title: Initial setup ignores the "Automatically accept USB keyboard" checkbox

### Qubes OS release

Qubes OS 4.3.2 (qubes-anaconda-addon 4.3.4, also current `main`)

### Brief summary

The graphical initial setup never saves the "Automatically accept USB keyboard" checkbox. When a USB keyboard is detected the box starts ticked, and unticking it has no effect: sys-usb is still allowed to send keystrokes to dom0 without a prompt. A YubiKey or a wireless receiver plugged in during setup counts as a USB keyboard.

### Steps to reproduce

1. Install Qubes OS 4.3 with a USB keyboard (or a YubiKey) plugged in.
2. On the Qubes OS screen of initial setup, keep "Use a qube to hold all USB controllers" ticked and untick "Automatically accept USB keyboard".
3. Finish setup, reboot, and run in dom0: `cat /etc/qubes/policy.d/50-config-input.policy; cat /proc/cmdline`

### Expected behavior

`qubes.InputKeyboard * sys-usb dom0 deny`, and `rd.qubes.hide_all_usb` on the kernel command line.

### Actual behavior

`qubes.InputKeyboard * sys-usb dom0 allow`, and `usbcore.authorized_default=0` instead of `rd.qubes.hide_all_usb`, which is what you get with the box ticked. When sys-usb starts, dom0 logs `qubes.InputKeyboard+...: sys-usb -> dom0: allowed to dom0`.

### Additional information

`QubesOsSpoke.apply()` saves the mouse box (`allow_usb_mouse`) but has no line for `allow_usb_keyboard`. So the value from `service/qubes.py` (true when a USB keyboard was detected) always wins, and `ConfigureDefaultQubesTask` enables `pillar.qvm.usb-keyboard`. The opposite case is ignored too: ticking the box when no USB keyboard was detected leaves keyboard input from sys-usb denied.

Workaround: change `allow` to `deny` (or `ask default_target=dom0`) on the `qubes.InputKeyboard` line of `/etc/qubes/policy.d/50-config-input.policy`. Only do this if you have a keyboard that isn't connected to sys-usb.

I reproduced this on a fresh install from the signed Qubes OS 4.3.2 ISO in a nested VM with an emulated USB keyboard. Initial setup listed "QEMU QEMU_USB_Keyboard" under the option, I unticked it, and the installed system came up with the `allow` policy above. Fix and a before/after test: QubesOS/qubes-anaconda-addon#<PR>.

<details><summary>dom0 after initial setup and one reboot, box unticked (qubes-anaconda-addon-4.3.4-1 from the ISO)</summary>

```
$ cat /etc/qubes/policy.d/50-config-input.policy
qubes.InputMouse * sys-usb dom0 ask default_target=dom0
qubes.InputKeyboard * sys-usb dom0 allow
# not configurable by this state
qubes.InputTablet * sys-usb dom0 deny
$ cat /proc/cmdline
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-... rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet usbcore.authorized_default=0
$ journalctl -b | grep qubes.InputKeyboard
qrexec-policy-daemon[8492]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
$ journalctl | grep 'top.enable qvm.usb-keyboard'   # during initial setup
org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.usb-keyboard pillar=True
```

Full logs and screenshots: <PROOF_URL>

</details>

Written with AI assistance.

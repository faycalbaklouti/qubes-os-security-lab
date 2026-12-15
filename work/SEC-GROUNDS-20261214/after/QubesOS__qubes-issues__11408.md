### Qubes OS release

Qubes OS 4.3.2 (qubes-anaconda-addon 4.3.4, same code as current `main`)

### Brief summary

In graphical initial setup, unticking "Automatically accept USB keyboard" has no effect. When a USB keyboard is detected the box starts ticked, and even after the user unticks it, the installed system lets sys-usb send keystrokes to dom0 without a prompt.

Keystrokes from sys-usb reach dom0 as if the user typed them, so a compromised sys-usb (for example one taken over through a malicious USB device) could run commands in dom0. Unticking the box is how the user turns this off. The stock run below shows the `allow` policy and dom0 allowing sys-usb's keyboard after the box was unticked.

### Steps to reproduce

1. Install Qubes OS 4.3.2 on a machine with a USB keyboard attached. I used a VM with a PS/2 keyboard plus QEMU's emulated USB keyboard.
2. In initial setup, on the Qubes OS screen, keep "Use a qube to hold all USB controllers" ticked and untick "Automatically accept USB keyboard":

   ![Initial setup, Qubes OS screen with the USB keyboard box unticked](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/screenshots/02-stock-spoke-box-unticked.png)

3. Finish setup, reboot, and run in dom0:

   ```
   grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy
   cat /proc/cmdline
   ```

### Expected behavior

`qubes.InputKeyboard * sys-usb dom0 deny`, and `rd.qubes.hide_all_usb` on the dom0 kernel command line.

### Actual behavior

The same result as with the box ticked:

```
qubes.InputKeyboard * sys-usb dom0 allow
... rhgb quiet usbcore.authorized_default=0
```

When sys-usb starts, dom0 logs:

```
qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
```

### Additional information

`QubesOsSpoke.apply()` saves the mouse box but has no line for `allow_usb_keyboard`, so the value set at startup (true whenever a USB keyboard is detected) always wins. The line has been missing since the option was added in QubesOS/qubes-anaconda-addon#15. The reverse case is ignored too: ticking the box when no USB keyboard was detected leaves keyboard input from sys-usb denied.

Only graphical installs where a USB keyboard was detected and the user unticked the box are affected. Devices with a keyboard interface, such as a YubiKey, are detected as USB keyboards as well. The text-mode initial setup has no keyboard option.

Existing installs keep `allow` until the policy line is changed by hand. The `qvm.usb-keyboard` pillar also stays enabled after initial setup (seen in the stock run), so re-running the `qvm.sys-usb` Salt state later would write `allow` again (from reading the state, not run).

Fix and end-to-end test: QubesOS/qubes-anaconda-addon#30. I installed from the signed 4.3.2 ISO in a nested KVM VM and ran initial setup with the stock package and with the fix. Logs, scripts and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md

<details><summary>Stock install, box unticked: key lines from the logs</summary>

```
# initial setup journal (logs/30-stock-after-firstboot.txt)
org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.usb-keyboard pillar=True

# dom0 after the next boot (logs/40-stock-after-reboot-live.txt, logs/44-stock-reboot2-sysusb-input.txt)
$ rpm -q qubes-anaconda-addon
qubes-anaconda-addon-4.3.4-1.fc41.noarch
$ grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy
qubes.InputKeyboard * sys-usb dom0 allow
$ cat /proc/cmdline
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-... rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet usbcore.authorized_default=0
$ journalctl -b | grep qubes.InputKeyboard
qrexec-policy-daemon[8492]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
```

</details>

Written with AI assistance.

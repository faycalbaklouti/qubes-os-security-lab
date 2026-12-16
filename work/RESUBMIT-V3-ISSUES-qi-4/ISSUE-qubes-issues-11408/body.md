### Qubes OS release

4.3.2 (qubes-anaconda-addon 4.3.4-1, same code on current main)

### Brief summary

An attacker who controls sys-usb, for example through a malicious USB device, can pass keyboard input to dom0 as if the user typed it. This works even after the user unticked "Automatically accept USB keyboard" in initial setup. I reproduced this on a fresh 4.3.2 install with the box unticked: the policy allowed sys-usb keyboard input, and dom0 logged the sys-usb keyboard connection as allowed. I didn't test typing keys from sys-usb into a dom0 window.

Graphical initial setup ticks the box when it detects a USB keyboard. Text-mode initial setup has no keyboard option.

### Steps to reproduce

1. Install Qubes OS 4.3.2 on a machine with a USB keyboard attached.
2. In graphical initial setup, on the Qubes OS screen, keep "Use a qube to hold all USB controllers" ticked and untick "Automatically accept USB keyboard" ([screenshot](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/screenshots/02-stock-spoke-box-unticked.png)).
3. Finish setup and reboot.
4. In dom0, run:
   ```
   grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy
   cat /proc/cmdline
   ```

### Expected behavior

The policy line is `qubes.InputKeyboard * sys-usb dom0 deny`, and the kernel command line contains `rd.qubes.hide_all_usb`. The setup screen says the USB keyboards "will not function in Qubes" if the option is disabled.

### Actual behavior

The policy allows sys-usb keyboard input, and `rd.qubes.hide_all_usb` is missing from the kernel command line:
```
qubes.InputKeyboard * sys-usb dom0 allow
... rhgb quiet usbcore.authorized_default=0
```

### Additional information

- Cause: initial setup saves the mouse choice but keeps the keyboard default. It has ignored the keyboard choice since QubesOS/qubes-anaconda-addon#15 introduced it.
- Fix: QubesOS/qubes-anaconda-addon#30 (full explanation and before/after test).
- Limitation: the fix changes initial setup only. Existing installs with the box unticked need manual changes to the allow line and kernel options.
- Workaround: in dom0, change the line in `/etc/qubes/policy.d/50-config-input.policy` to `qubes.InputKeyboard * sys-usb dom0 deny`. 
- Proof (logs, scripts, screenshots): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md

<details><summary>Decisive trace (stock install, box unticked)</summary>

```
$ rpm -q qubes-anaconda-addon
qubes-anaconda-addon-4.3.4-1.fc41.noarch
$ grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy
qubes.InputKeyboard * sys-usb dom0 allow
$ journalctl -b | grep qubes.InputKeyboard
qrexec-policy-daemon[8492]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
```

</details>

Written with AI assistance: an AI agent ran the install tests and wrote this text, and no person checked them by hand.

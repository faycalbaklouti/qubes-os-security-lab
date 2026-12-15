### Qubes OS release

Qubes OS 4.3.2 (qubes-anaconda-addon 4.3.4-1)

### Brief summary

A compromised sys-usb keeps its permission to send keyboard input to dom0 after the user unticks "Automatically accept USB keyboard" in initial setup. An attacker who controls sys-usb, for example through a malicious USB device, could then type commands in dom0. The box starts ticked when initial setup detects a USB keyboard, so this affects only installs where the user unticks it. I tested a fresh 4.3.2 install in a VM with an emulated USB keyboard: the policy still said `allow`, and dom0 logged the keyboard connection from sys-usb as allowed. I didn't test typing from sys-usb into a dom0 window.

### Steps to reproduce

1. Install Qubes OS 4.3.2 on a machine with a USB keyboard and a non-USB keyboard. I used a VM with a PS/2 keyboard and an emulated USB keyboard.
2. In graphical initial setup, open "QUBES OS". Keep "Use a qube to hold all USB controllers" ticked and untick "Automatically accept USB keyboard".
3. Finish setup and reboot. When sys-usb has started, run as root in dom0:

   ```
   grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy
   cat /proc/cmdline
   journalctl -b --no-pager -o short-iso | grep -E 'qubes\.Input(Keyboard|Mouse|Tablet)' | tail -10
   ```

### Expected behavior

dom0 refuses keyboard input from sys-usb. The screen says of the detected USB keyboards: ["If you disable the option above, they will not function in Qubes."](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L699-L700) An install with the fix gives:

```
qubes.InputKeyboard * sys-usb dom0 deny
... rhgb quiet rd.qubes.hide_all_usb
qrexec: qubes.InputKeyboard+usb-0000_00_06.0-3+3-627-1-111+68284-0000_00_04.0-3: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:2
```

### Actual behavior

The policy line says `allow`, and dom0 allows the keyboard connection when sys-usb starts:

```
qubes.InputKeyboard * sys-usb dom0 allow
... rhgb quiet usbcore.authorized_default=0
qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
```

### Additional information

Fix and before/after test: QubesOS/qubes-anaconda-addon#30.

Systems already installed with the box unticked will keep this policy line and kernel option, because initial setup doesn't run again.

Full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md

<details><summary>Install from the 4.3.2 ISO with the box unticked: the screen before "Done", then the check output of the next two boots</summary>

![Initial setup, Qubes OS screen with "Automatically accept USB keyboard" unticked](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/screenshots/02-stock-spoke-box-unticked.png)

Initial setup journal, the line that enables the keyboard state ([logs/30-stock-after-firstboot.txt]({{BASE}}/logs/30-stock-after-firstboot.txt)):

```
{{LOG30}}
```

First boot after setup, output of [scripts/live-check.sh]({{BASE}}/scripts/live-check.sh) ([logs/40-stock-after-reboot-live.txt]({{BASE}}/logs/40-stock-after-reboot-live.txt)). sys-usb had not finished starting in this boot, so the two calls into it fail:

```
{{LOG40}}
```

Second boot, with sys-usb up, output of [scripts/live-check3.sh]({{BASE}}/scripts/live-check3.sh) ([logs/44-stock-reboot2-sysusb-input.txt]({{BASE}}/logs/44-stock-reboot2-sysusb-input.txt)):

```
{{LOG44}}
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Fable 5.2.

Written with AI assistance.

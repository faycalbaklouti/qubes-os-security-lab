### Qubes OS release

Qubes OS 4.3.2 (qubes-anaconda-addon 4.3.4-1)

### Brief summary

dom0 still allows keyboard input from sys-usb after the user unticks "Automatically accept USB keyboard" in initial setup. So an attacker who controls sys-usb could type commands in dom0. Only users who untick the box are affected. It starts ticked when setup detects a USB keyboard, but its label discourages ticking it when a non-USB keyboard is available.

On a fresh 4.3.2 install in a KVM VM, the policy showed `allow` and dom0 logged the keyboard connection from sys-usb as allowed. I didn't test typing from sys-usb into a dom0 window.

Fix and before/after test: QubesOS/qubes-anaconda-addon#30.

### Steps to reproduce

1. Install Qubes OS 4.3.2 on a machine with a non-USB keyboard and a USB keyboard. I used a PS/2 keyboard and an emulated USB keyboard.
2. In graphical initial setup, open "QUBES OS". Keep "Use a qube to hold all USB controllers" ticked and untick "Automatically accept USB keyboard".
3. Finish setup and reboot. Once sys-usb has started, run as root in dom0:

   ```
   grep InputKeyboard /etc/qubes/policy.d/50-config-input.policy
   cat /proc/cmdline
   journalctl -b --no-pager -o short-iso | grep -E 'qubes\.Input(Keyboard|Mouse|Tablet)' | tail -10
   ```

### Expected behavior

dom0 refuses keyboard input from sys-usb. The setup screen lists the detected USB keyboards and says: ["If you disable the option above, they will not function in Qubes."](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L699-L700)

With the fixed addon installed before initial setup ran, dom0 denied the keyboard connection and the kernel command line included `rd.qubes.hide_all_usb`. Here are the relevant lines from step 3 (shortened):

```
qubes.InputKeyboard * sys-usb dom0 deny
... rhgb quiet rd.qubes.hide_all_usb
qrexec: qubes.InputKeyboard+usb-0000_00_06.0-3+3-627-1-111+68284-0000_00_04.0-3: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:2
```

### Actual behavior

dom0 allows keyboard input from sys-usb. On the unpatched install, step 3 showed these lines for the keyboard and kernel command line (shortened):

```
qubes.InputKeyboard * sys-usb dom0 allow
... rhgb quiet usbcore.authorized_default=0
qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
```

### Additional information

Updating the addon won't change the `allow` policy line or the kernel command line on systems already installed with the box unticked, because initial setup doesn't run again.

Full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md

<details><summary>Stock install with the box unticked: the screen before "Done", the setup journal, and dom0 after the next two boots</summary>

![Initial setup, Qubes OS screen with "Automatically accept USB keyboard" unticked](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/screenshots/02-stock-spoke-box-unticked.png)

Initial setup enabled the `qvm.usb-keyboard` pillar ([logs/30-stock-after-firstboot.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/30-stock-after-firstboot.txt)):

```
2026-12-12T16:15:32+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.usb-keyboard pillar=True
```

The networking step failed in every run, with and without the fix, because the VM had no emulated IOMMU during setup. By then, setup had written the policy and kernel options. I added the emulated IOMMU for the reboot checks.

First boot after setup, installed packages ([logs/40-stock-after-reboot-live.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/40-stock-after-reboot-live.txt), excerpt):

```
## rpm -q
qubes-anaconda-addon-4.3.4-1.fc41.noarch
qubes-mgmt-salt-dom0-virtual-machines-4.3.18-1.fc41.noarch
qubes-core-dom0-4.3.51-1.fc41.noarch
qubes-input-proxy-1.0.46-1.fc41.x86_64
xen-hypervisor-4.19.5-2.fc41.x86_64
```

Second boot, as root in dom0, with the commands in [scripts/live-check3.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/scripts/live-check3.sh). On the boot before this one, sys-usb hung while its kernel started, so the qrexec decisions come from this boot ([logs/44-stock-reboot2-sysusb-input.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/44-stock-reboot2-sysusb-input.txt)):

```
## boot_id: 86a0a8e1-4d1c-442f-aba5-9234fb552cde  date: 2026-12-12T19:28:37Z
## /proc/cmdline
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet usbcore.authorized_default=0
## policy
qubes.InputKeyboard * sys-usb dom0 allow
## qvm-ls
NAME              STATE    CLASS
sys-firewall      Halted   DispVM
sys-net           Running  AppVM
sys-usb           Running  DispVM
## lsusb in sys-usb
## input sender units in sys-usb
## dom0 journal: qrexec decisions for qubes.Input*
2026-12-12T19:24:55+00:00 dom0 qrexec-policy-daemon[8492]: qrexec: qubes.InputTablet+usb-0000_00_06.0-2+3-627-1-1+28754-0000_00_04.0-2: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:4
2026-12-12T19:24:55+00:00 dom0 qrexec-policy-daemon[8492]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
## dom0 input-proxy receiver processes

```

Three sections came back empty in this VM, in the run with the fix too: `lsusb`, the input sender units and the receiver processes. The result rests on the policy line and the qrexec decision.

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2, text by Claude Fable 5.2, Claude Opus 5.5 and GPT 6.3 Astra.

Written with AI assistance.

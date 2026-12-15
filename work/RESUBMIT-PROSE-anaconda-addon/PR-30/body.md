The graphical initial setup ignores unticking "Automatically accept USB keyboard". On the installed system, dom0 still accepts keyboard input from sys-usb without a prompt, as if the box had stayed ticked.

Security grounds: a compromised sys-usb controls that keyboard input, so it could type commands into dom0 as if it were the user. The bug affects users who keep sys-usb, the default unless the system boots from a USB disk, and untick the keyboard box. That box starts ticked when setup detects a USB keyboard, so unticking it is a non-default choice. But its [label](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L543) says "discouraged if non-USB keyboard is available". The runs below showed the policy decision in dom0. I didn't test typing from sys-usb into a dom0 window.

When the user leaves the Qubes OS screen, `apply()` copies each check box into the setup service but skips the keyboard box. So the service keeps its start value, whatever the user chose: on when setup detects a USB keyboard, off otherwise. `apply()` now saves the keyboard box like the USB mouse box above it.

While the sys-usb box is unticked, the keyboard box is greyed out and now saves as off, like the mouse box. So after you untick sys-usb, leave the screen and tick sys-usb again, the keyboard box comes back unticked.

I tested it on a fresh Qubes OS 4.3.2 install from the signed ISO, in a KVM virtual machine with an emulated USB keyboard. Copies of the installed disk got either qubes-anaconda-addon-4.3.4-1 from the ISO or an RPM built from `main` plus this commit. "Use a qube to hold all USB controllers" stayed ticked in every run.

With the keyboard box unticked, the stock install got `allow` in the keyboard policy, and after a reboot dom0 allowed the keyboard from sys-usb. With the fix, the policy said `deny`, and dom0 denied the keyboard. With the box left ticked, the fixed install still got `allow`, and dom0 allowed the keyboard. In all three runs sys-usb started with the USB controller, and dom0 reached the login screen.

Updating the addon doesn't fix systems already installed with the box unticked, because initial setup doesn't run again. Logs, scripts, package hashes and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md

<details><summary>Before: stock 4.3.4-1 from the ISO, box unticked</summary>

The first boot ran without an emulated IOMMU, so the later "Setup networking" step failed, the same way in all three runs. That step comes after the one that writes the policy, and the reboot checks ran with an IOMMU.

After the first boot, read from the dom0 disk by [scripts/inspect.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/scripts/inspect.sh). This is an excerpt of [logs/30-stock-after-firstboot.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/30-stock-after-firstboot.txt): `...` marks skipped lines, and the hash line drops the mount point from its path. `7935a4e0` is the hash of the file on `main`.

```
### rpm -q qubes-anaconda-addon (target rpmdb) and spoke file hash
qubes-anaconda-addon-4.3.4-1.fc41.noarch
qubes-mgmt-salt-dom0-virtual-machines-4.3.18-1.fc41.noarch
initial-setup-0.3.101-9.fc41.x86_64
xen-hypervisor-4.19.5-2.fc41.x86_64
kernel-6.18.51-1.qubes.fc41.x86_64
7935a4e0b7a2a9c33d3e30ea0ea1c904922d1a15718b7569510fcfecbbaa4afd  /usr/share/anaconda/addons/org_qubes_os_initial_setup/gui/spokes/qubes_os.py
### /etc/qubes/policy.d/50-config-input.policy
qubes.InputMouse * sys-usb dom0 ask default_target=dom0
qubes.InputKeyboard * sys-usb dom0 allow
# not configurable by this state
qubes.InputTablet * sys-usb dom0 deny
### GRUB_CMDLINE_LINUX in /etc/default/grub
GRUB_CMDLINE_LINUX="rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet"
GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX usbcore.authorized_default=0"
...
### salt pillar / top enabled
qvm.disposable-sys-firewall.top
qvm.disposable-sys-usb.top
qvm.usb-keyboard.top
...
### journal: any process cmdline with qubesctl top.enable
...
2026-12-12T16:11:20+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.sys-net
2026-12-12T16:11:48+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.sys-firewall
2026-12-12T16:12:11+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.default-dispvm
2026-12-12T16:12:36+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-firewall pillar=True
2026-12-12T16:13:30+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-usb pillar=True
2026-12-12T16:14:36+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.sys-usb
2026-12-12T16:15:32+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: INFO:program:Running... qubesctl top.enable qvm.usb-keyboard pillar=True
2026-12-12T16:39:41+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[5204]: Setting up state: pillar.qvm.usb-keyboard
...
```

After a reboot, as root in dom0 by [scripts/live-check3.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/scripts/live-check3.sh), complete [logs/44-stock-reboot2-sysusb-input.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/44-stock-reboot2-sysusb-input.txt):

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

</details>

<details><summary>After: patched, box unticked</summary>

Same first boot as above, including the failed "Setup networking" step. Excerpt of [logs/31-patched-unticked-after-firstboot.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/31-patched-unticked-after-firstboot.txt), made the same way. `b47816b7` is the hash of the file on this branch.

```
### rpm -q qubes-anaconda-addon (target rpmdb) and spoke file hash
qubes-anaconda-addon-4.3.4-1.1.usbkbd.fc41.noarch
qubes-mgmt-salt-dom0-virtual-machines-4.3.18-1.fc41.noarch
initial-setup-0.3.101-9.fc41.x86_64
xen-hypervisor-4.19.5-2.fc41.x86_64
kernel-6.18.51-1.qubes.fc41.x86_64
b47816b7a87e1bd7aeee0c43a06ea3c26a5d11c281f96fe2e9d8883bc9a7e12b  /usr/share/anaconda/addons/org_qubes_os_initial_setup/gui/spokes/qubes_os.py
### /etc/qubes/policy.d/50-config-input.policy
qubes.InputMouse * sys-usb dom0 ask default_target=dom0
qubes.InputKeyboard * sys-usb dom0 deny
# not configurable by this state
qubes.InputTablet * sys-usb dom0 deny
### GRUB_CMDLINE_LINUX in /etc/default/grub
GRUB_CMDLINE_LINUX="rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet"
GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX rd.qubes.hide_all_usb"
...
### salt pillar / top enabled
qvm.disposable-sys-firewall.top
qvm.disposable-sys-usb.top
...
### journal: any process cmdline with qubesctl top.enable
...
2026-12-12T17:47:40+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.sys-net
2026-12-12T17:48:01+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.sys-firewall
2026-12-12T17:48:22+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.default-dispvm
2026-12-12T17:48:50+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-firewall pillar=True
2026-12-12T17:49:12+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-usb pillar=True
2026-12-12T17:49:32+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[2909]: INFO:program:Running... qubesctl top.enable qvm.sys-usb
...
```

After a reboot, as root in dom0, complete [logs/45-patched-unticked-reboot2-sysusb-input.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/45-patched-unticked-reboot2-sysusb-input.txt). The lines before `## boot_id` show sys-usb running and its console at the login prompt, and the rest comes from [scripts/live-check3.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/scripts/live-check3.sh).

```
sys-usb                                      1   284     2     -b----     438.8
sys-usb-dm                                   2   144     1     -b----      17.0
[2026-12-12 19:44:00] sys-usb login: 
## boot_id: be281607-8c67-4f5b-8dce-97323e661279  date: 2026-12-12T19:48:21Z
## /proc/cmdline
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet rd.qubes.hide_all_usb
## policy
qubes.InputKeyboard * sys-usb dom0 deny
## qvm-ls
NAME              STATE    CLASS
sys-firewall      Halted   DispVM
sys-net           Running  AppVM
sys-usb           Running  DispVM
## lsusb in sys-usb
## input sender units in sys-usb
## dom0 journal: qrexec decisions for qubes.Input*
2026-12-12T19:43:46+00:00 dom0 qrexec-policy-daemon[6333]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-3+3-627-1-111+68284-0000_00_04.0-3: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:2
2026-12-12T19:43:47+00:00 dom0 qrexec-policy-daemon[6333]: qrexec: qubes.InputTablet+usb-0000_00_06.0-2+3-627-1-1+28754-0000_00_04.0-2: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:4
## dom0 input-proxy receiver processes
```

</details>

<details><summary>Regression: patched, box left ticked</summary>

Same first boot as above. Excerpt of [logs/32-patched-ticked-after-firstboot.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/32-patched-ticked-after-firstboot.txt), made the same way:

```
### rpm -q qubes-anaconda-addon (target rpmdb) and spoke file hash
qubes-anaconda-addon-4.3.4-1.1.usbkbd.fc41.noarch
qubes-mgmt-salt-dom0-virtual-machines-4.3.18-1.fc41.noarch
initial-setup-0.3.101-9.fc41.x86_64
xen-hypervisor-4.19.5-2.fc41.x86_64
kernel-6.18.51-1.qubes.fc41.x86_64
b47816b7a87e1bd7aeee0c43a06ea3c26a5d11c281f96fe2e9d8883bc9a7e12b  /usr/share/anaconda/addons/org_qubes_os_initial_setup/gui/spokes/qubes_os.py
### /etc/qubes/policy.d/50-config-input.policy
qubes.InputMouse * sys-usb dom0 ask default_target=dom0
qubes.InputKeyboard * sys-usb dom0 allow
# not configurable by this state
qubes.InputTablet * sys-usb dom0 deny
### GRUB_CMDLINE_LINUX in /etc/default/grub
GRUB_CMDLINE_LINUX="rd.luks.uuid=luks-39cd6d86-b022-489b-8ecf-f7a41004d452 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles rhgb quiet"
GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX usbcore.authorized_default=0"
...
### salt pillar / top enabled
qvm.disposable-sys-firewall.top
qvm.disposable-sys-usb.top
qvm.usb-keyboard.top
...
### journal: any process cmdline with qubesctl top.enable
...
2026-12-12T20:03:21+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.sys-net
2026-12-12T20:03:25+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.sys-firewall
2026-12-12T20:03:29+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.default-dispvm
2026-12-12T20:03:32+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-firewall pillar=True
2026-12-12T20:03:36+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.disposable-sys-usb pillar=True
2026-12-12T20:03:39+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.sys-usb
2026-12-12T20:03:43+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: INFO:program:Running... qubesctl top.enable qvm.usb-keyboard pillar=True
2026-12-12T20:11:56+00:00 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3672]: Setting up state: pillar.qvm.usb-keyboard
...
```

After a reboot, as root in dom0, complete [logs/46-patched-ticked-reboot-sysusb-input.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/logs/46-patched-ticked-reboot-sysusb-input.txt). The lines before `## boot_id` show sys-usb running, its console at the login prompt and the installed addon package, and the rest comes from [scripts/live-check3.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/608db4e1a692fb2e5a9c656d9f091b597d67a3da/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/scripts/live-check3.sh).

```
sys-usb                                      1   284     2     -b----     170.7
sys-usb-dm                                   2   144     1     -b----       7.3
[2026-12-12 20:20:28] sys-usb login: 
qubes-anaconda-addon-4.3.4-1.1.usbkbd.fc41.noarch
## boot_id: ed5b4eed-c9c0-4a43-b9c9-5f27a2c20a1d  date: 2026-12-12T20:31:59Z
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
2026-12-12T20:20:16+00:00 dom0 qrexec-policy-daemon[5731]: qrexec: qubes.InputTablet+usb-0000_00_06.0-2+3-627-1-1+28754-0000_00_04.0-2: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:4
2026-12-12T20:20:17+00:00 dom0 qrexec-policy-daemon[5731]: qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
## dom0 input-proxy receiver processes
```

</details>

<details><summary>CI: GitLab pipeline 3190551200</summary>

The GitLab API record of the pipeline for the merge of this commit into `main`, read on 15 Dec:

```
GitLab CI for QubesOS/qubes-anaconda-addon#30 (anonymous GitLab API, 2026-12-15 ~10:50 UTC)

GET https://gitlab.com/api/v4/projects/QubesOS%2Fqubes-anaconda-addon/pipelines/3190551200
ref pr-30 sha 52cb49a86366e6e6182bfa4e10e2fa5fbffc9fa8 status success finished 2026-12-12T21:18:15.430Z https://gitlab.com/QubesOS/qubes-anaconda-addon/-/pipelines/3190551200

GET .../pipelines/3190551200/jobs
repro r4.3:repro:host-fc41 success 2026-12-12T21:18:13.869Z https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176786
install r4.3:install:host-fc41 success 2026-12-12T20:57:20.584Z https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176785
build r4.3:build:host-fc41 success 2026-12-12T20:53:02.458Z https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176784
sources r4.3:prep:sources success 2026-12-12T20:50:30.479Z https://gitlab.com/QubesOS/qubes-anaconda-addon/-/jobs/18916176783

52cb49a8 = merge of 10761f1d into d19b7de:
52cb49a86366e6e6182bfa4e10e2fa5fbffc9fa8 d19b7de1a14db30e59918a16077499faa7c2bb16 10761f1d38a72fb4e28b0c4fc748de4ecdbb5215 Merge 10761f1d38a72fb4e28b0c4fc748de4ecdbb5215 into d19b7de1a14db30e59918a16077499faa7c2bb16
```

</details>

Fixes QubesOS/qubes-issues#11408

Models used: finding by an unknown model, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by Claude Opus 5.5, Claude Fable 5.2, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.

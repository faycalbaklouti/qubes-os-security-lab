# qubes-anaconda-addon: unticking "Automatically accept USB keyboard" is ignored

The graphical initial setup ignores it when the user unticks "Automatically accept USB keyboard". On a fresh Qubes OS 4.3.2 install from the signed ISO, the stock package still let dom0 accept the USB keyboard of sys-usb with the box unticked. With the pull request, dom0 refuses it, and leaving the box ticked still accepts it.

This folder is the end-to-end test record for [QubesOS/qubes-anaconda-addon#30](https://github.com/QubesOS/qubes-anaconda-addon/pull/30), which fixes [QubesOS/qubes-issues#11408](https://github.com/QubesOS/qubes-issues/issues/11408). The pull request was merged on 16 December 2026 at head `60965dbc`, the signed commit of the amended tree `543bd612` that the last section checks. The issue was closed as completed the same day.

## Why it is a security issue

The attacker is a compromised sys-usb, for example one taken over through a malicious USB device. Qubes OS treats sys-usb as untrusted. sys-usb forwards its USB keyboard to dom0 through `qubes.InputKeyboard`. When dom0 allows that call, keystrokes from sys-usb reach dom0 as if the user typed them, so a compromised sys-usb could type commands into dom0.

The precondition is a graphical first boot with a USB keyboard detected and "Use a qube to hold all USB controllers" ticked. That box is ticked by default unless the system booted from a USB disk. The keyboard box then starts ticked, and unticking it is the only way this screen offers to turn the path off. With the stock package the untick had no effect. The input policy of dom0 said `allow`, and dom0 logged `sys-usb -> dom0: allowed to dom0` when the USB keyboard of sys-usb connected.

## What the PR changes

When the user leaves the Qubes OS screen, `QubesOsSpoke.apply()` saves each check box into the Initial Setup service. It had no line for the keyboard box, so the service kept its start value: on when a USB keyboard is detected, off otherwise. The PR adds that line, written like the mouse line above it.

The line saves the box as shown, so a greyed-out keyboard box (sys-usb unticked) saves as off, as the mouse box already does. A user who unticks sys-usb and ticks it again on a later visit to the screen has to tick the keyboard box again. Initial setup runs once, at first boot, so systems already installed with the box unticked keep `allow` until the policy line is changed by hand. These three points come from reading the code and weren't run.

The patched package carries the change of the only commit of the PR as tested, `10761f1d`: three added lines. Its base is `main` at `d19b7de1a14db30e59918a16077499faa7c2bb16` ("version 4.3.4"). On 16 Dec 2026 both were unchanged, so this record covered the PR as it was then. The CI of the repository passed on the PR in [GitLab pipeline 3190551200](https://gitlab.com/QubesOS/qubes-anaconda-addon/-/pipelines/3190551200), which fetches the sources, builds, installs and checks the reproducibility of the package for dom0.

## Result

With the box unticked:

| What dom0 got | stock 4.3.4-1 (from the ISO) | patched 4.3.4-1.1 |
|---|---|---|
| Keyboard input policy | **`allow`** | `deny` |
| USB controllers on the next boot | **not hidden** | all hidden |
| Salt top for the USB keyboard | **enabled** | not enabled |
| Decision logged when the USB keyboard of sys-usb connects | **allowed** | denied by policy |

The regression run left the box ticked on the patched build. It gave the same four results as the stock build above: `allow`, not hidden, enabled and allowed.

The policy is the `qubes.InputKeyboard` line of dom0. "Not hidden" means that the dom0 kernel command line had `usbcore.authorized_default=0`, so USB devices were not authorised by default. "All hidden" means `rd.qubes.hide_all_usb`. "Enabled" means that initial setup ran `qubesctl top.enable qvm.usb-keyboard`. The two decisions are `sys-usb -> dom0: allowed to dom0` and `sys-usb -> dom0: denied: denied by policy`.

In all three runs sys-usb was created as a disposable with the xHCI controller attached and started on the next boot. dom0 booted to the LightDM login screen every time. sys-usb reached its login prompt on every patched boot and on the second stock boot, as "Not covered" explains.

Key lines from the logs, shortened where a line starts with `...`:

```text
# stock, box unticked (logs/30, logs/40, logs/44)
qubes.InputKeyboard * sys-usb dom0 allow
... rhgb quiet usbcore.authorized_default=0
INFO:program:Running... qubesctl top.enable qvm.usb-keyboard pillar=True
qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0

# patched, box unticked (logs/31, logs/42, logs/45)
qubes.InputKeyboard * sys-usb dom0 deny
... rhgb quiet rd.qubes.hide_all_usb
qrexec: qubes.InputKeyboard+usb-0000_00_06.0-3+3-627-1-111+68284-0000_00_04.0-3: sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:2

# patched, box left ticked (logs/32, logs/46)
qubes.InputKeyboard * sys-usb dom0 allow
... rhgb quiet usbcore.authorized_default=0
qrexec: qubes.InputKeyboard+usb-0000_00_06.0-1+3-627-1-111+68284-0000_00_04.0-1: sys-usb -> dom0: allowed to dom0
```

The screenshots are full 1280x800 captures of the VM framebuffer over VNC, each checked visually by the AI model that ran the test. Both builds were tested with the box unticked, and the patched build also with it ticked:

| Screen | stock | patched | ticked |
|---|---|---|---|
| Qubes OS screen, as shown | [01](screenshots/01-stock-spoke-usb-keyboard-detected-box-ticked.png) | [07](screenshots/07-patched-spoke-usb-keyboard-detected-box-ticked.png) | |
| Qubes OS screen, before Done | [02](screenshots/02-stock-spoke-box-unticked.png) | [08](screenshots/08-patched-spoke-box-unticked.png) | [12](screenshots/12-regression-patched-spoke-box-left-ticked.png) |
| Login after first boot | [04](screenshots/04-stock-login-after-firstboot.png) | [09](screenshots/09-patched-login-after-firstboot.png) | [13](screenshots/13-regression-login-after-firstboot.png) |
| Disk prompt, next boot | [05](screenshots/05-stock-reboot-luks-prompt-usb-keyboard-types.png) | [10](screenshots/10-patched-reboot-luks-prompt-usb-keyboard-ignored.png) | [14](screenshots/14-regression-reboot-luks-prompt-usb-keyboard-types.png) |
| Login after the next boot | [06](screenshots/06-stock-login-after-reboot.png) | [11](screenshots/11-patched-login-after-reboot.png) | [15](screenshots/15-regression-login-after-reboot.png) |

The first row shows the screen as it opened, with the USB keyboard detected and the box ticked by default. The second row shows it just before "Done". At the disk passphrase prompt of the next boot, the test typed with the USB keyboard: the text appears in 05 and 14, and nothing appears in 10.

On the patched system with the box unticked, the USB keyboard couldn't type the disk passphrase ([screenshot 10](screenshots/10-patched-reboot-luks-prompt-usb-keyboard-ignored.png)), because the USB keyboard is hidden from dom0. The Qubes OS screen warns about this: "If you disable the option above, they will not function in Qubes." The passphrase was typed with the PS/2 keyboard of the VM instead, as "How the runs were driven" explains.

## Environment

- Host: a KVM host with an Intel Xeon 6975P-C and QEMU 8.2.2, with nested virtualization on. KSM was on in the host. The test makes no timing or memory claims.
- VM: q35 with SeaBIOS, 4 vCPUs and 10 GiB of memory. Its disk was a 120 GB qcow2 image on virtio-scsi. It had an xHCI controller with an emulated USB keyboard and tablet, the PS/2 keyboard of q35, and an e1000e network card. A virtio-serial console gave a root shell, and VNC ran on a unix socket. The reboot checks after first boot added an emulated Intel IOMMU (`-device intel-iommu,intremap=on,caching-mode=on`), so sys-usb and sys-net could get their PCI devices.
- ISO: `Qubes-R4.3.2-x86_64.iso`, sha256 `13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`. Both the digests file and the ISO gave `Good signature from "Qubes OS Release 4.3 Signing Key"`, key F3FA 3F99 D628 1F7B 3A3E 5E87 1C3D 9B62 7F3F ADA4. The Qubes Master Signing Key, 427F 11FD 0FAA 4B08 0123 F01C DDFA 1A3E 3687 9494, certifies that key. The log is [logs/00-iso-verification.txt](logs/00-iso-verification.txt).

Installed dom0, from the ISO and not updated:

| Component | Version |
|---|---|
| Xen | `xen-hypervisor-4.19.5-2.fc41` |
| dom0 kernel | 6.18.51-1.qubes.fc41 |
| `qubes-core-dom0` | 4.3.51-1 |
| `qubes-mgmt-salt-dom0-virtual-machines` | 4.3.18-1 |
| `initial-setup` | 0.3.101-9 |
| `qubes-input-proxy` | 1.0.46-1 |
| template `fedora-44-xfce` | 4.3.0-202609140233 |

## Packages

- On the ISO: `qubes-anaconda-addon-4.3.4-1.fc41.noarch`. RPM sha256 `049e8861fb84c492df3b4fa8bacc6412765f416f0ee9d1b450732602dd3e3f92`. The spoke file `gui/spokes/qubes_os.py` has sha256 `7935a4e0b7a2a9c33d3e30ea0ea1c904922d1a15718b7569510fcfecbbaa4afd`.
- Stock rebuild of `d19b7de`: `qubes-anaconda-addon-4.3.4-1.fc41.noarch`. RPM sha256 `fcb7e978b8ecc5daafa890388dc920f80ed1c15175e09802806afaec5d5c4029`, and the spoke file is the same as on the ISO (all 20 files identical).
- Patched (`d19b7de` plus the PR commit): `qubes-anaconda-addon-4.3.4-1.1.usbkbd.fc41.noarch`. RPM sha256 `70d21832566297ce3cafe6c24744e0d92354c0534faa35d27dfffd285ed22db3`, and the spoke file sha256 `b47816b7a87e1bd7aeee0c43a06ea3c26a5d11c281f96fe2e9d8883bc9a7e12b`, the only file that differs.

The patched spoke file is byte for byte the file at the tested head of the PR, and the stock one is the file on `main`. Both RPMs were built with rpmbuild from the upstream spec in a Fedora 41 container, by [scripts/build.sh](scripts/build.sh). [logs/01-rpm-build-and-hashes.txt](logs/01-rpm-build-and-hashes.txt) has the hashes of every file and the diff. The patched RPM went into the installed, never booted target root with `rpm --root /target -Uvh`, using the rpm of Fedora 41 as in dom0. Then `rpm -V` was clean ([logs/10-install-patched-rpm.log](logs/10-install-patched-rpm.log)). The stock disk kept the package from the ISO.

## Steps

1. Install Qubes OS 4.3.2 from the ISO with [scripts/ks.cfg](scripts/ks.cfg), passed with an `inst.ks=hd:LABEL=...:/ks.cfg` option from the GRUB menu. The kickstart sets the language, the user, the root password, LUKS with LVM thin autopart, and `firstboot --enable`. It has no `%addon org_qubes_os_initial_setup`, so the Qubes OS screen of initial setup stays fully interactive. The installer powered off at the end.
2. Make qcow2 overlays of the installed disk. `stock` stays unchanged. `patched-pre` gets the patched RPM from [scripts/install-patched-rpm.sh](scripts/install-patched-rpm.sh), and the two patched runs use overlays of it.
3. Boot each disk for the first time and unlock LUKS. In initial setup, open "QUBES OS". The screen lists "QEMU QEMU_USB_Keyboard" as a detected USB keyboard and has "Automatically accept USB keyboard" ticked. To save time, untick the Debian and Whonix templates and "Create default application qubes", the same in every run. Keep "Use a qube to hold all USB controllers" ticked. Untick "Automatically accept USB keyboard", except in the regression run, which leaves it ticked. Then click "Done" and "Finish configuration".
4. Shut down from the login screen. Read the dom0 root offline with [scripts/offline.sh](scripts/offline.sh) and [scripts/inspect.sh](scripts/inspect.sh): the input policy, the GRUB settings, the qube definitions, the enabled Salt tops and the initial-setup journal.
5. Boot again with the emulated IOMMU. As root in dom0, run [scripts/live-check.sh](scripts/live-check.sh) or [scripts/live-check3.sh](scripts/live-check3.sh). They print the kernel command line of dom0, the input policy, the qube list, the settings and PCI devices of sys-usb, and the qrexec policy log for the input services.

## How the runs were driven

These notes are here so that nothing is mistaken for a manual result.

- Pointer clicks went to the VM over VNC, through the USB tablet with vncdotool. Keys went through the QMP `send-key` command. The screenshots are captures of the whole VNC framebuffer.
- The test transport was a root getty on the virtio console `hvc1`. [scripts/enable-hvc1.sh](scripts/enable-hvc1.sh) enabled it in the dom0 root offline, after first boot and before the reboot checks, the same way on all three disks.
- On the patched disk with the box unticked, the USB keyboard can't reach dom0 at the LUKS prompt ([screenshot 10](screenshots/10-patched-reboot-luks-prompt-usb-keyboard-ignored.png)). To type the passphrase, the emulated USB keyboard was hot-removed from QEMU with QMP `device_del`, so QEMU sent the keys to the PS/2 keyboard. About 30 s after the passphrase it was hot-added back with `device_add usb-kbd,bus=xhci.0`, so sys-usb found a USB keyboard when it started ([logs/45](logs/45-patched-unticked-reboot2-sysusb-input.txt)).

## Not covered, and environment problems

- The "Setup networking" step of first boot failed in all three runs with `Failed to start an HVM qube with PCI devices assigned - hardware does not support IOMMU/VT-d/AMD-Vi` (screenshot [03](screenshots/03-stock-firstboot-sys-firewall-start-error-no-iommu.png)). The first boots had no emulated IOMMU. That step comes after the Salt step that writes the policy and the kernel options, and it failed the same way with the stock and the patched package. The reboot checks then ran with the emulated IOMMU, and sys-net and sys-usb started.
- sys-firewall stayed halted. It is a disposable based on `default-dvm`, and the failed networking step didn't start it. This isn't related to USB.
- In the first stock reboot ([logs/40](logs/40-stock-after-reboot-live.txt), [logs/41](logs/41-stock-after-reboot-sysusb.txt)) the kernel of sys-usb sat at "APIC: Switch to symmetric I/O mode setup" for 13 minutes in this nested setup. A second stock boot ([logs/44](logs/44-stock-reboot2-sysusb-input.txt)) and every patched boot brought sys-usb up to its login prompt. The qrexec decisions come from those boots.
- The first attempt of the regression run failed while installing the template, before any USB setting was applied, with `StoragePoolException: Activation of logical volume qubes_dom0/vm-pool is prohibited while logical volume qubes_dom0/vm-pool_tmeta is active` (screenshot [90](screenshots/90-regression-first-attempt-template-install-error.png)). That overlay was discarded, and the run was repeated from the same `patched-pre` disk. The repeat is the one reported.
- dom0 wasn't updated to the latest or `security-testing` packages. It is a fresh install from the ISO, with no network for dom0. The tested addon is 4.3.4, which was the version on upstream `main` at the time of the runs. The Salt states came from `qubes-mgmt-salt-dom0-virtual-machines-4.3.18` on the ISO. An earlier source comparison found the sys-usb, hide-usb-from-dom0 and usb-keyboard state files identical in 4.3.19 and on `main`. This run didn't check that again.
- Only the graphical initial setup was tested. The text-mode screen has no keyboard option, and kickstart `%addon` input wasn't tested.
- The reverse case, ticking the box when no USB keyboard is detected, wasn't run. The stock code ignores that tick too, and the PR saves it the same way.
- Real hardware, a real YubiKey or wireless receiver, and UEFI boot weren't tested. The detected device was the emulated USB keyboard of QEMU.
- No keystrokes from the USB keyboard were typed into a dom0 window. The proof of the security-relevant behaviour is the qrexec policy decision, `allowed to dom0` or `denied`, that dom0 logged when the input sender of sys-usb connected.

## The one-line revision of 16 Dec

A maintainer asked to put the added statement on one line, because this repository doesn't enforce a line limit ([review comment](https://github.com/QubesOS/qubes-anaconda-addon/pull/30#discussion_r4946199391)). The amended commit drops the wrapping parentheses and changes nothing else, so the diff against `main` shrinks from 3 added lines to 1. The tested commit was `10761f1d`. The amended tree is `543bd61259c6f61196a34863846694f77c2e7501`. Signed at push time, it became the commit `60965dbc`, which was merged.

The Python syntax tree of the changed file is identical before and after the amend, so the end-to-end runs above still hold for the amended tree. [ast_check.py](ast_check.py), run from a checkout of the branch, compares `ast.dump()` of `org_qubes_os_initial_setup/gui/spokes/qubes_os.py` at the old and the new head ([logs/50](logs/50-oneline-ast-check.txt)):

```text
old head 10761f1d38a72fb4e28b0c4fc748de4ecdbb5215 ast.dump sha256 4fd127d82b4160e47fb78cf34debdf37ac2ffadb5e1d3b6360fd2a23e58a4f99
new head 675ffc75414308667f57788009266df3a0eacaf8 ast.dump sha256 4fd127d82b4160e47fb78cf34debdf37ac2ffadb5e1d3b6360fd2a23e58a4f99
ast.dump equal: True
```

The new head in this check is the amended commit before it was signed, with the same tree. Every Python file of the addon compiles with `python3 -m py_compile` ([logs/51](logs/51-oneline-py-compile.txt)). The noarch RPM builds from the amended tree with `rpmbuild` in the Qubes builder container ([logs/52](logs/52-oneline-rpm-build.txt)). That container runs Fedora 42 with `dist .fc41`, while CI builds for host-fc41 with qubes-builderv2.

<!-- models: QubesOS/qubes-anaconda-addon#30 -->
## Models used for each step of QubesOS/qubes-anaconda-addon#30

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | a source-audit lane configured for Gemini 4 Carbon (30 Nov); answering model not recorded |
| code | Claude Opus 5.5 wrote commit 10761f1d (12 Dec); Claude Fable 5.2 rewrote it from main with the same bytes (14 Dec); the one-line amend of 16 Dec by Claude Opus 5.5 (this lane) |
| verification | end-to-end runs by Claude Opus 5.5 (12 Dec); AST check, py_compile and RPM build of the amended tree by Claude Opus 5.5 (16 Dec) |
| text | PR body unchanged (Claude Opus 5.5 via prose_writer.py, cuts by GPT 6.3 Astra); reply drafted by Claude Fable 5.1 (prose_writer.py, MODEL claude-fable-5-1), disclosure added by Claude Opus 5.5; proof README section by Claude Opus 5.5 |
| review | shape round on tree 543bd612 by GPT 6.3 Astra, ship (16 Dec), reply cut and reader round by GPT 6.3 Astra, clean (16 Dec) |
<!-- /models: QubesOS/qubes-anaconda-addon#30 -->

AI models found the bug, wrote the patch, the PR text and this page, and ran the tests on Qubes OS 4.3.2 in a nested VM, with nothing checked by hand.

Models used: finding by a source-audit lane configured for Gemini 4 Carbon, whose answering model no record names (30 Nov, verification/adversarial-review/02-gemini-carbon-remaining-dom0-code.md), patch by Claude Opus 5.5 (12 Dec) and written again from main with the same bytes by Claude Fable 5.2 (14 Dec), end-to-end runs and the first version of this page by Claude Opus 5.5 (12 Dec), answer in the PR's review thread by Claude Opus 5.5 (12 Dec), security-grounds edit of the PR description by Claude Opus 5.5 (14 Dec), reviews of the final tree by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (15 Dec) and by GPT 6.3 Astra (16 Dec), the 16 Dec re-check of the unchanged PR and this page by Claude Opus 5.5, PR description by Claude Opus 5.5 with cuts and a reader check by GPT 6.3 Astra in two rounds (16 Dec), the one-line amend, its checks and the 16 Dec revision section of this page by Claude Opus 5.5, the review of the amended tree by GPT 6.3 Astra, the reply to the maintainer drafted by Claude Fable 5.1 with a cut by GPT 6.3 Astra (16 Dec), and the 18 Dec page text by Claude Opus 5.5 with a text review by GPT 6.3 Astra.

Written with AI assistance.

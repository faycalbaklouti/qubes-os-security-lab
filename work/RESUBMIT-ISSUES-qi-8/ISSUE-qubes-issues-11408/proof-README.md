# qubes-anaconda-addon: "Automatically accept USB keyboard" untick is ignored (end-to-end proof)

The graphical initial setup ignores the user unticking "Automatically accept USB keyboard". On a real Qubes OS 4.3.2 install from the official ISO, with the box unticked, the stock package still configured `qubes.InputKeyboard * sys-usb dom0 allow` and `usbcore.authorized_default=0`. After the next boot, dom0 accepted keyboard input from sys-usb without a prompt. The same install with the one-line fix gives `deny` and `rd.qubes.hide_all_usb`, and dom0 refuses the keyboard from sys-usb. Leaving the box ticked still gives `allow`.

Fix tested: upstream `QubesOS/qubes-anaconda-addon` `main` = `d19b7de1a14db30e59918a16077499faa7c2bb16` ("version 4.3.4") plus `0001-Save-the-USB-keyboard-choice-in-initial-setup.patch` (3 added lines in `QubesOsSpoke.apply()`). `main` was still `d19b7de` on 12 Dec 2026 20:40 UTC (`git ls-remote`).

## Result

| Run | Box at firstboot | `qubes.InputKeyboard` policy | dom0 kernel command line (next boot, `/proc/cmdline`) | `qubesctl top.enable qvm.usb-keyboard` | dom0 qrexec log when sys-usb's USB keyboard connects |
|---|---|---|---|---|---|
| stock 4.3.4-1 (from ISO) | unticked | **`allow`** | **`usbcore.authorized_default=0`** | **run** | **`sys-usb -> dom0: allowed to dom0`** |
| patched 4.3.4-1.1 | unticked | `deny` | `rd.qubes.hide_all_usb` | not run | `sys-usb -> dom0: denied: denied by policy` |
| patched 4.3.4-1.1 (regression) | left ticked | `allow` | `usbcore.authorized_default=0` | run | `sys-usb -> dom0: allowed to dom0` |

In all three runs sys-usb was created as a disposable with the xHCI controller attached, autostarted on the next boot, reached its login prompt, and dom0 booted to the LightDM login screen.

Verbatim key lines:

```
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

Screenshots (full VM framebuffer over VNC, each checked by eye):

| | stock | patched | patched, box ticked |
|---|---|---|---|
| Qubes OS screen as shown (keyboard detected, box ticked by default) | `screenshots/01-...` | `screenshots/07-...` | |
| Qubes OS screen just before "Done" | `screenshots/02-stock-spoke-box-unticked.png` | `screenshots/08-patched-spoke-box-unticked.png` | `screenshots/12-regression-patched-spoke-box-left-ticked.png` |
| Login screen after firstboot | `04` | `09` | `13` |
| LUKS prompt on the next boot, typing with the USB keyboard | `05` (text appears) | `10` (nothing appears: the USB keyboard is hidden from dom0) | `14` (text appears) |
| Login screen after the next boot | `06` | `11` | `15` |

On the patched, unticked system the USB keyboard could not type the disk passphrase (screenshot 10). That is the documented effect of the user's choice ("If you disable the option above, they will not function in Qubes"); the passphrase was typed with the VM's PS/2 keyboard instead (see "How the runs were driven").

## Environment

- Host: AWS `m8i.2xlarge`-class KVM host (Intel Xeon 6975P-C, Ubuntu kernel 7.0.0-1018-aws, QEMU 8.2.2), nested virtualization on, KSM on (host level, `mem-merge=on`). This test checks configuration and qrexec decisions; KSM can't affect it.
- VM: q35, SeaBIOS, 4 vCPU, 10 GiB, virtio-scsi disk (120 GB qcow2), `qemu-xhci` with `usb-kbd` and `usb-tablet`, e1000e, PS/2 keyboard (q35 default), virtio-serial console for a root shell, VNC on a unix socket. Reboot checks after firstboot added `-device intel-iommu,intremap=on,caching-mode=on` so sys-usb/sys-net can get their PCI devices.
- ISO: `Qubes-R4.3.2-x86_64.iso`, sha256 `13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`, `Good signature from "Qubes OS Release 4.3 Signing Key"` (F3FA 3F99 D628 1F7B 3A3E 5E87 1C3D 9B62 7F3F ADA4, certified by the Qubes Master Signing Key 427F 11FD 0FAA 4B08 0123 F01C DDFA 1A3E 3687 9494) on both the `.DIGESTS` and the ISO. `logs/00-iso-verification.txt`.
- Installed dom0 (from the ISO, not updated): Xen 4.19.5 (`xen-hypervisor-4.19.5-2.fc41`), kernel 6.18.51-1.qubes.fc41, `qubes-core-dom0-4.3.51-1`, `qubes-mgmt-salt-dom0-virtual-machines-4.3.18-1`, `initial-setup-0.3.101-9`, `qubes-input-proxy-1.0.46-1`, template `fedora-44-xfce` 4.3.0-202609140233.

## Packages

| | NVR | RPM sha256 | `gui/spokes/qubes_os.py` sha256 |
|---|---|---|---|
| on the ISO | `qubes-anaconda-addon-4.3.4-1.fc41.noarch` | `049e8861fb84c492df3b4fa8bacc6412765f416f0ee9d1b450732602dd3e3f92` | `7935a4e0b7a2a9c33d3e30ea0ea1c904922d1a15718b7569510fcfecbbaa4afd` |
| stock rebuild of `d19b7de` | `qubes-anaconda-addon-4.3.4-1.fc41.noarch` | `fcb7e978b8ecc5daafa890388dc920f80ed1c15175e09802806afaec5d5c4029` | same as ISO (all 20 files identical) |
| patched (`d19b7de` + patch) | `qubes-anaconda-addon-4.3.4-1.1.usbkbd.fc41.noarch` | `70d21832566297ce3cafe6c24744e0d92354c0534faa35d27dfffd285ed22db3` | `b47816b7a87e1bd7aeee0c43a06ea3c26a5d11c281f96fe2e9d8883bc9a7e12b` (only file that differs) |

Built in a `fedora:41` container with `rpmbuild` from the upstream spec (`scripts/build.sh`; `logs/01-rpm-build-and-hashes.txt` has the file-by-file hashes and the diff). The patched RPM was installed into the installed-but-never-booted target root with `rpm --root /target -Uvh` (Fedora 41 rpm, same as dom0), then `rpm -V` was clean (`logs/10-install-patched-rpm.log`). The stock disk kept the ISO package.

## Steps

1. Install Qubes OS 4.3.2 from the ISO with `scripts/ks.cfg` (passed as `inst.ks=hd:LABEL=I3KS:/ks.cfg` from the GRUB menu). The kickstart sets language, user, root password, LUKS + LVM thin autopart and `firstboot --enable`; it has no `%addon org_qubes_os_initial_setup`, so the Qubes OS screen of initial setup stays fully interactive. The installer powered off at the end.
2. Make qcow2 overlays of the installed disk: `stock` (unchanged) and `patched-pre` (patched RPM installed with `scripts/install-patched-rpm.sh`); `patched-unticked` and `patched-ticked` are overlays of `patched-pre`.
3. First boot of each disk; unlock LUKS; in initial setup open "QUBES OS". The screen lists "QEMU QEMU_USB_Keyboard" as a detected USB keyboard and has "Automatically accept USB keyboard" ticked. Untick Debian and Whonix templates and "Create default application qubes" (to save time; same in every run), keep "Use a qube to hold all USB controllers" ticked, untick "Automatically accept USB keyboard" (left ticked in the regression run), Done, Finish configuration.
4. Shut down from the login screen; read the dom0 root offline (`scripts/offline.sh` + `scripts/inspect.sh`: policy file, `/etc/default/grub`, `grub.cfg`, `qubes.xml`, enabled Salt tops, initial-setup journal).
5. Boot again with the emulated IOMMU; run `scripts/live-check.sh` / `scripts/live-check3.sh` as root in dom0 (`/proc/cmdline`, policy, `qvm-ls`, `qvm-prefs sys-usb`, `qvm-pci ls sys-usb`, qrexec policy log for `qubes.Input*`).

## How the runs were driven (so nothing is mistaken for a manual result)

- All GUI input went to the VM over VNC (pointer clicks via the USB tablet, `vncdotool`) or QMP `send-key` (keyboard). Screenshots are full 1280x800 VNC framebuffer captures.
- A root getty on the virtio console (`hvc1`) is the test transport. It was enabled in the dom0 root offline, after firstboot and before the reboot checks, the same way on all three disks (`scripts/enable-hvc1.sh`).
- On the patched, unticked disk the USB keyboard can't reach dom0 at the LUKS prompt (screenshot 10). To type the passphrase the `usb-kbd` device was hot-removed from QEMU (QMP `device_del`) so QEMU input went to the PS/2 keyboard, and was hot-added back (`device_add usb-kbd,bus=xhci.0`) about 30 s after the passphrase, so sys-usb found a USB keyboard when it started (`logs/45`).

## Not covered, and environment problems

- The firstboot "Setup networking" step failed in all three runs with `Failed to start an HVM qube with PCI devices assigned - hardware does not support IOMMU/VT-d/AMD-Vi` (screenshot 03): the firstboot boots had no emulated IOMMU. This is after the Salt step that writes the policy and kernel options, and it happened the same way on stock and patched. The reboot checks then ran with `intel-iommu`, where sys-net and sys-usb started.
- sys-firewall stayed halted (it is created as a disposable based on `default-dvm` and wasn't started by the failed networking step). Not related to USB.
- In the first stock reboot (`logs/40`, `logs/41`) sys-usb's kernel sat at "APIC: Switch to symmetric I/O mode setup" for 13 minutes in this nested setup. A second stock boot (`logs/44`) and every patched boot brought sys-usb up to its login prompt. The qrexec decisions are from those boots.
- The first attempt of the regression run failed while installing the template (`StoragePoolException: Activation of logical volume qubes_dom0/vm-pool is prohibited while logical volume qubes_dom0/vm-pool_tmeta is active`, screenshot 90), before any USB setting was applied. That overlay was discarded and the run repeated from the same `patched-pre` disk; the repeat is the one reported.
- dom0 was not updated to the latest or `security-testing` packages (fresh ISO install, no network for dom0). The tested addon is 4.3.4, the same as current upstream `main`. Salt states came from `qubes-mgmt-salt-dom0-virtual-machines-4.3.18` (the ISO). An earlier source comparison found the `sys-usb`, `hide-usb-from-dom0` and `usb-keyboard` files identical in 4.3.19 and on `main`; that was not re-checked in this run.
- Only the graphical initial setup was tested. The text-mode screen has no keyboard option. Kickstart `%addon` input was not tested.
- Real hardware, a real YubiKey or wireless receiver, and UEFI boot were not tested. The detected device was QEMU's emulated USB keyboard.
- Keystrokes from the USB keyboard into a dom0 window were not injected; the proof of the security-relevant behaviour is the qrexec policy decision (`allowed to dom0` vs `denied`) logged by dom0 when sys-usb's input sender connected.

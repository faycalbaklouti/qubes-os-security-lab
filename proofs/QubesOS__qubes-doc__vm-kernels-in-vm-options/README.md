# A qube that boots its own kernel ignores the kernel options set in dom0, and the VM kernels page doesn't say so

dom0 passes no kernel command line to a qube that boots its own kernel. So the `kernelopts` property and the AppArmor and SELinux features stop working, without a message. In the test, options set in dom0 never reached the qube, and an option set in the template's GRUB configuration did. No security impact is claimed, because no attacker is involved. But a user who hardened a qube from dom0, for example with `qvm-features <qube> apparmor 1`, loses those kernel options when following this section. The test checked the kernel command line, not whether AppArmor was active afterwards.

## What the page says

The page shows how to set options from dom0 ([line 53 at qubes-doc `43dfee9c`](https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/advanced-topics/managing-vm-kernels.rst#L53)):

```text
[user@dom0 ~]$ qvm-prefs my-appvm kernelopts "swiotlb=10240 apparmor=1 security=apparmor"
```

The section ["Using kernel installed in the VM"](https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/advanced-topics/managing-vm-kernels.rst#L286-L295) then sets `virt_mode hvm` and `kernel ''` on a clone of the template. It doesn't mention what happens to these options.

## Why

The libvirt template of qubesd writes the kernel command line only when the `kernel` property of the qube is set ([lines 63-73 of the template at qubes-core-admin `2f4ebb5d`](https://github.com/QubesOS/qubes-core-admin/blob/2f4ebb5db6e6ddb1feae186f2f866e3a6a6e1bf0/templates/libvirt/xen.xml#L63-L73)). With an empty `kernel` property, GRUB inside the qube builds the command line from `/etc/default/grub` of the template.

## Result

Each arm boots a throwaway clone of `fedora-44-xfce` set up as the page says, and prints `/proc/cmdline` inside it:

| Arm | What was set | In the qube's command line |
|---|---|---|
| The page as written, [85-kernel-clone.log][l85] | dom0: `kernelopts "testmarker=1"` | `testmarker` absent. The qube booted its own kernel, 7.3.8-200.fc44. |
| The page as written, [86-kernel-cmdline.log][l86], arm 1 | dom0: `kernelopts "testdom0opt=1"` and the feature `apparmor=1` | `testdom0opt` and `security=apparmor` absent |
| The patch, [88-kernel-cmdline-patched.log][l88], arm P | the patch's two commands in the template, adding `testgrubopt=1`; the dom0 settings kept | `testgrubopt=1` present, the dom0 options still absent |
| The patch reverted (same log, arm R) | the added line removed and the GRUB configuration built again | `testgrubopt` absent again |

```text
##### ARM P (patched page): the two commands of the new note, run as root in the template
GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX testgrubopt=1"
grub2-mkconfig rc=0
testgrubopt in grub.cfg: 18
start rc=0 after 84s
cmdline: BOOT_IMAGE=/boot/vmlinuz-7.3.8-200.fc44.x86_64 root=/dev/mapper/dmroot ro root=/dev/mapper/dmroot console=tty0 console=hvc0 swiotlb=8192 noresume clocksource=tsc xen_privcmd.unrestricted testgrubopt=1
  testdom0opt: absent
  security=apparmor: absent
  testgrubopt: present
```

Arms 2 and 2b of [86-kernel-cmdline.log](86-kernel-cmdline.log) were set-up mistakes. Arm 2 assumed a `GRUB_CMDLINE_LINUX` line and arm 2b assumed `grubby`, and the template had neither. Arm 3 of that log is the page as written again.

The non-minimal template already has the GRUB packages and `qubes-kernel-vm-support`, as the page says. dom0 still sets the virtualization mode, memory and vCPUs. With 2 vCPUs and 2000 MB set in dom0, the qube saw 2 CPUs and `MemTotal: 1916040 kB` ([86-kernel-cmdline.log](86-kernel-cmdline.log)).

## The patch

[0006-managing-vm-kernels-say-where-an-in-VM-kernel-takes-.patch](0006-managing-vm-kernels-say-where-an-in-VM-kernel-takes-.patch) adds 7 lines after the `kernel ''` step. They say that the qube takes its kernel and command line from the GRUB configuration in the template, so `kernelopts` and the two features no longer reach it. They give arm P's two commands for adding a Fedora kernel option. The Debian way (`update-grub`) was not tested, so the patch gives only the Fedora example. The patch applies to qubes-doc `43dfee9c` and builds without new warnings ([sphinx-check.log](../QubesOS__qubes-doc__recipes-that-held/sphinx-check.log)). It stayed in the tracker because the documentation error has no security impact.

## Setup

A shared Qubes OS 4.3.2 system in a KVM virtual machine, dom0 boot_id `bc0c5942-3438-4f30-a797-90a308f0e0b7`. Xen 4.19.6-7, dom0 kernel 6.18.66-2, `qubes-core-dom0` 4.3.53. The throwaway clones of `fedora-44-xfce` had `qubes-core-agent` 4.3.48, `qubes-kernel-vm-support` 4.3.19 and `grub2-pc` 2.12-66.fc44, and all were removed. KSM was on at the host, and nothing here depends on timing or memory.

## Not tested

Minimal templates, the Debian sections, and booting with `pvgrub2` or `pvgrub2-pvh`.

## Files

- [85-kernel-clone.sh](85-kernel-clone.sh), [85-kernel-clone.log](85-kernel-clone.log): the clone as the page says, and what dom0 still controls.
- [86-kernel-cmdline.sh](86-kernel-cmdline.sh), [86-kernel-cmdline.log](86-kernel-cmdline.log): the page as written, with options set from dom0.
- [88-kernel-cmdline-patched.sh](88-kernel-cmdline-patched.sh), [88-kernel-cmdline-patched.log](88-kernel-cmdline-patched.log): the patched and reverted arms.

The scripts change dom0. Run them only on a scratch installation. Test qube names and markers were replaced with neutral ones. Nothing else was changed.

[l85]: 85-kernel-clone.log
[l86]: 86-kernel-cmdline.log
[l88]: 88-kernel-cmdline-patched.log

Models used: finding and patch by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5, review of the text by GPT 6.3 Astra.

Written with AI assistance.

# Finding 10: managing-vm-kernels.rst: a qube that boots its own kernel ignores the kernel options set in dom0, and the page doesn't say so

**Page:** `user/advanced-topics/managing-vm-kernels.rst` (QubesOS/qubes-doc `main` at `43dfee9c`, 2026-12-09), section "Using kernel installed in the VM".
**Tested on:** the shared nested Qubes OS 4.3.2 lab on a second KVM host (dom0 boot_id `bc0c5942-3438-4f30-a797-90a308f0e0b7`, Xen `4.19.6-7`, dom0 kernel `6.18.66-2.qubes.fc41`, `qubes-core-dom0-4.3.53`), throwaway clones `test-kerntpl`, `-kern2`, `-kern3` of `fedora-44-xfce` (`qubes-core-agent-4.3.48`, `qubes-kernel-vm-support-4.3.19`, `grub2-pc-2.12-66.fc44`). Nested lab, KSM on at L0.

No security impact is claimed, because no attacker is involved. A user who hardened a qube from dom0 (for example `qvm-features <qube> apparmor 1`, or the page's own example `kernelopts "swiotlb=10240 apparmor=1 security=apparmor"`) and then follows this section loses those options without any message.

## What the page says

The top of the page lists what dom0-provided kernels give: "You can modify kernel options (using `qvm-prefs` commandline tool)", with a `qvm-prefs my-appvm kernelopts "swiotlb=10240 apparmor=1 security=apparmor"` example. The section "Using kernel installed in the VM" then says to run `qvm-prefs <clone> virt_mode hvm` and `qvm-prefs <clone> kernel ''`, and later to adjust `/etc/default/grub` for settings such as `GRUB_TIMEOUT`. It never says that `kernelopts` stops applying.

## What the code does

`templates/libvirt/xen.xml` in qubes-core-admin (`2f4ebb5d`, 2026-12-03) writes the `<cmdline>` element only inside `{% if vm.kernel %}`. With `kernel ''` the domain gets no command line from dom0 at all: not `kernelopts_common`, not `kernelopts`, not the `apparmor=1 security=apparmor` or `selinux=1 security=selinux` added by the `apparmor` and `selinux` features, and not the 4.3 boot-mode options. GRUB inside the qube builds the command line from `/etc/default/grub`, which sources `/etc/default/grub.qubes` (`qubes-core-agent`) and `/etc/default/grub.qubes-kernel-vm-support`; both append to `GRUB_CMDLINE_LINUX` and set `GRUB_ENABLE_BLSCFG=false`.

## Live runs

| Arm | What was set | `/proc/cmdline` in the qube |
|---|---|---|
| page as written (`logs/85-kernel-clone.log`) | clone as the page says; dom0 `kernelopts "testmarker=1"` | the qube's own kernel booted (`7.3.8-200.fc44`); `testmarker` absent |
| page as written (`logs/86-kernel-cmdline.log`, ARM 1) | dom0 `kernelopts "testdom0opt=1"`, feature `apparmor=1` | `testdom0opt` absent, `security=apparmor` absent |
| patched page (`logs/88-kernel-cmdline-patched.log`, ARM P) | the note's two commands run as root in the template (`testgrubopt=1`); dom0 `kernelopts` and `apparmor` still set | `testgrubopt=1` present at the end; `testdom0opt` and `security=apparmor` still absent |
| patch reverted (same log, ARM R) | the appended line removed, `grub2-mkconfig` run again | `testgrubopt` absent again; dom0's options still absent |

The full command line in every boot was `BOOT_IMAGE=/boot/vmlinuz-7.3.8-200.fc44.x86_64 root=/dev/mapper/dmroot ro root=/dev/mapper/dmroot console=tty0 console=hvc0 swiotlb=8192 noresume clocksource=tsc xen_privcmd.unrestricted`, plus the marker where it says present. ARMs 2 and 2b of `86-kernel-cmdline.log` were set-up mistakes, not tests of the patch: the `sed` looked for a `GRUB_CMDLINE_LINUX` line that the template's `/etc/default/grub` doesn't have, and `grubby` isn't installed in the template. They are kept in the log as run.

dom0 still controls the virtualization mode, memory and vCPUs: with `vcpus 2` and `memory 2000`, the qube saw 2 CPUs and `MemTotal: 1916040 kB`.

## Fix

Patch `patch/0006-managing-vm-kernels-say-where-an-in-VM-kernel-takes-.patch` (qubes-doc branch `vm-kernels-cmdline`, commit `26aef2c4`, author faycalbaklouti, unsigned), 7 lines added after the `kernel ''` step. It says that the qube takes its kernel and command line from the template's GRUB configuration, so `kernelopts` and the `apparmor` and `selinux` features no longer reach it. Then it shows the Fedora way to add an option:

```
[root@fedora-vm ~]# echo 'GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX your-option=1"' >> /etc/default/grub
[root@fedora-vm ~]# grub2-mkconfig -o /boot/grub2/grub.cfg
```

The Debian variant (`update-grub`) was not tested, so the note gives only the Fedora example.

## Status

Tracker-only: functional documentation gap, no security impact claimed (user decision 14 Dec). Duplicate check (14 Dec): qubes-doc search `kernelopts` finds #1733 (open, qvm-service/qvm-features references), #1631 (open, seamless mode), and closed #1763, #796 and #622; none is about in-VM kernels. qubes-issues searches `kernelopts "in-vm kernel"` and `kernelopts ignored hvm` find no report of this. qubes-issues#9750 (closed) specified the 4.3 boot modes, and qubes-issues#5212 (open) is the general "promote using in-vm kernel" issue. Finding 09 changes other lines of the same page (the pvgrub notes); the two patches don't overlap.

---

Lab host names, internal paths and test-qube names in this folder were replaced with neutral ones (`test-...`, `<workdir>`, `other-lab-qube`); nothing else in the logs was changed.

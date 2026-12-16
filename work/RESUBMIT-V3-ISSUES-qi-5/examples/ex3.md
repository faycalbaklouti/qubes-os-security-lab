Title: Arch Linux VMs with 6.19.10 in-VM kernel fail to boot due to xen_privcmd lockdown

### Qubes OS release

R4.3

### Brief summary

Arch Linux VMs using an in-VM kernel fail to initialize Qubes services after a recent kernel upgrade. The update includes the Xen XSA-482 (CVE-2026-31788) security patch, which aggressively locks down the xen_privcmd driver. The VM gets stuck during boot, on starting `qubes-early-vm-config.service`, and eventually times out.

### Steps to reproduce

1. In Dom0: Create an Arch Linux AppVM using the community template.
2. In AppVM: pull the latest `linux` kernel (I am running `6.19.10-arch1`) and follow the steps to enable booting with in-VM kernel: `pacman -S qubes-vm-kernel-support`, `grub-install`, `grub-mkconfig` etc. Shutdown the VM.
3. In Dom0: configure the AppVM to boot using in-VM kernel: `qvm-prefs <vm_name> kernel ""` and `qvm-prefs <vm_name> virt_mode hvm`.
4. In Dom0: `qvm-start <vm_name>`

### Expected behavior

The VM boots normally.

### Actual behavior

The VM starts but appears to hang indefinitely from Dom0's perspective (no GUI, qrexec times out).

When observing the boot process via `qvm-prefs <vm_name> debug true`, the kernel successfully loads and mounts the root filesystem, but `dmesg` shows `xen_privcmd: No target domain found blocking all hypercalls`

### Additional information

**Workaround:** Appending `xen_privcmd.unrestricted=1` to the `GRUB_CMDLINE_LINUX_DEFAULT` string in `/etc/default/grub` inside the VM resolves the issue. This bypasses the new lockdown behavior and allows hypercalls to function normally again.

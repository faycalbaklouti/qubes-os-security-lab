I added a second commit for that. A generic initramfs now takes the device list from `rd.qubes.lvm_device=<IDTYPE>:<PART>:<IDNAME>`, one per PV, with the fields of that PV's line in `/etc/lvm/devices/system.devices`, and writes its own devices file from it. `dracut --print-cmdline` prints the options next to `rd.luks.uuid=`.

I built unified images the way the qubes-vmm-xen-unified spec does and booted their initramfs with a conflicting `qubes_dom0` VG on a second disk. The stock and reverted ones boot that disk's root, the patched one boots dom0. The details, including why those boots ran under BIOS rather than UEFI in my lab, are in the updated description.

Who should add the option to the command line? The installer could write it into `GRUB_CMDLINE_LINUX` next to `rd.luks.uuid=`, plus a one-time step for existing installs. Or `25_unified_xen_linux` could take it from `dracut --print-cmdline` at `grub2-mkconfig` time, which follows disk changes but only reaches the UKI entries. I can send either.

Written with AI assistance.

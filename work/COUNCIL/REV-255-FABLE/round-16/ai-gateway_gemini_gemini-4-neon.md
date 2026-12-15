BLOCKING: none

NON-BLOCKING: none

CHOICE: Use only the LUKS devices already named on the kernel command line for now, and leave adding an explicit device-list option to marmarek's answer on https://github.com/QubesOS/qubes-core-admin-linux/pull/255. Reusing the existing LUKS UUID and name options covers every tested encrypted layout (LUKS1, LUKS2, custom mapping names, unprefixed LUKS options, and a root VG spanning two LUKS devices) while keeping unencrypted boots and secondary dom0 LVM pools working, avoids changes to the installer and GRUB, preserves Xen's 1024-byte kernel command line limit, and avoids inventing a new kernel option before a maintainer asks for one (matching qubes-code-quality C3.1, C3.2 and C6.3 and the scope norm in qubes-core-admin-linux.md citing https://github.com/QubesOS/qubes-core-admin-linux/pull/85).

VERDICT: ready

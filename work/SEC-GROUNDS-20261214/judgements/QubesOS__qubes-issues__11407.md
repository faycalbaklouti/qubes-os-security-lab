# QubesOS/qubes-issues#11407

dom0 initramfs boots a qubes_dom0 volume group from any internal disk, ignoring the LVM devices file [sec:mid]

Decision: left as is.

Lead names who can set it up (a qube given the disk with qvm-block, a dual-boot OS, brief physical access with AEM), what they control (a second internal disk), the boundary (dom0 boots the attacker's root with the user's LUKS unlocked) and the precondition (internal SATA/NVMe, next boot, not USB). The live initramfs boot trace follows directly in Actual behavior.

# QubesOS/qubes-core-admin-linux#255

dracut: include the LVM devices file in hostonly initramfs [sec:mid]

Decision: left as is.

Second paragraph says who can set it up (a qube the disk was attached to, a dual-boot OS, an evil maid), the effect (dom0 boots their root with the real LUKS container unlocked) and points to qubes-issues#11407 for the run. marmarek has answered the PR (13 Dec), so it is not edited.

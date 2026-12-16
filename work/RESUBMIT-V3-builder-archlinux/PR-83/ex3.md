Initialize /etc/fstab only if qubes-vm-core package hasn't done it yet

/etc/fstab is managed by core-agent-linux, let it install the file. But
keep installing the file, if it's in pristine state (R4.2).

QubesOS/qubes-issues#9975

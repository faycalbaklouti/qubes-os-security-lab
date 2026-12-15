# linuxboot/heads#2280

Untrusted boot media reaches eval/sed and BusyBox cpio traversal in initrd, and Restricted Boot allows unsigned ISOs [sec:high]

Decision: left as is.

First paragraph names the attacker (a crafted USB stick or ISO), what it gets (root shell commands in the Heads initrd), why it matters (before lock_chip.sh and kexec_finalize; a validly signed ISO still triggers it after a rename) and the QEMU + swtpm ROM runs that confirm it.

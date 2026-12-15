Yes, QubesOS/qubes-core-admin#1030 adds two integration tests that back up dom0 and restore its home, one with a root-owned file and one with an immutable file; both fail with the chown and pass without it. The PR removes the chown instead of saving and restoring immutable flags: qubesd runs that tar as root now and restore sets the owner itself, so a backup leaves dom0's home untouched, and `tar --owner` isn't needed either.

Written with AI assistance.

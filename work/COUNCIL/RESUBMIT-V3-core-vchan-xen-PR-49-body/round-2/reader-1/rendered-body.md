qrexec doesn't start in a qube with restricted privcmd.  libvchan opens libxenctrl for every connection there, only to check the peer with EVTCHNOP_status, and privcmd blocks that hypercall. Default installs aren't affected.

Keep the domctl checks and the @releaseDomain watch in dom0 ("control_d" in /proc/xen/capabilities), which opens libxenctrl at init as before, and so do stubdomains. Elsewhere, use IOCTL_EVTCHN_STATUS on /dev/xen/evtchn when both the build headers and the running kernel support it. Otherwise, open libxenctrl on the first peer check. If libvchan can't open the device for the check, it treats the peer as gone instead of waiting forever.

No upstream kernel has IOCTL_EVTCHN_STATUS yet, so today's builds compile that code out. I kept it so that qubes can stop opening privcmd at all once the kernel has it.

With restricted privcmd and no status ioctl, libvchan_is_open() can only rely on the ring flags, so a caller can keep waiting after the peer is destroyed.

Please check the dom0 detection. A missing /proc/xen/capabilities counts as "not dom0", since qubes don't mount xenfs.

[collapsed: Testing and verification]

[collapsed: Before: main, restricted privcmd]

[collapsed: After: this branch with RFC headers, kernel with the ioctl, restricted privcmd]

[collapsed: After: this branch with today's headers, restricted privcmd]

[collapsed: dom0: main, then this branch]

Related to QubesOS/qubes-issues#9717

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the builds and tests on a Qubes OS 4.3.2 test host, with no step checked by hand.

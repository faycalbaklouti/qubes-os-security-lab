qrexec doesn't start in a qube with restricted privcmd, which QubesOS/qubes-issues#9717 needs. `qvm-start` gives up after 150 s. libvchan opens libxenctrl per connection just to check the peer. Restricted privcmd blocks the EVTCHNOP_status hypercall. Current installs are unaffected because Qubes ships unrestricted privcmd.

dom0 and stubdomains still open libxenctrl at init. The domctl checks and @releaseDomain watch from #48 stay unchanged.  Other qubes use IOCTL_EVTCHN_STATUS on /dev/xen/evtchn if the build headers and running kernel both support it. Otherwise they open libxenctrl on the first peer check. If they can't open it, the check fails instead of treating the peer as alive.

No upstream Linux has IOCTL_EVTCHN_STATUS yet. I sent it to xen-devel as an RFC on 11 Dec and have had no reply. Builds with today's headers omit the ioctl. With restricted privcmd, libvchan_is_open() then relies on ring flags alone. A caller can keep waiting after its peer is destroyed.

[collapsed: Testing and verification]

[collapsed: Results]

Related to QubesOS/qubes-issues#9717

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the builds and tests on a Qubes OS 4.3.2 test host, with no step checked by hand.

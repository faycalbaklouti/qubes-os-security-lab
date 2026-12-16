tag: [bug:low]
covers: QubesOS/qubes-issues#11354, QubesOS/qubes-vmm-xen#226
Attacker and control: none shown. Both triggers were driven by a root probe in dom0 through /dev/xen/privcmd, not by a qube; dom0 is trusted.
Boundary: none crossed. The result is a hang of dom0's own toolstack (locked domctls never return), which is availability, and Qubes does not treat denial of service as a security boundary. So kind is bug, not sec; no maintainer has set a security label.
Precondition 1: the 32,752nd domain creation since one boot (patch 1011 never reuses IDs; each qube start, disposable and HVM stubdomain takes one). Normal use takes tens to a few hundred per day, so it needs weeks to months of uptime with heavy disposable use. A qube could in principle drive it through the default @dispvm allow rules, but that was not shown and would take days of continuous disposable starts.
Precondition 2: an explicit domain ID in XEN_DOMCTL_createdomain. Patch 1011 refuses these with -EINVAL, and the Qubes toolstack (qubesd, libvirt, libxl default policy) does not send one in normal use.
Shown: on the shipped xen-hypervisor-4.19.6-7.fc41 and a release4.3 build, both cases return their error and the next locked domctl does not return within 20 s; with #226 it completes. R4.3 only; main is unaffected.
Why not mid: neither trigger occurs in common setups, and at ID exhaustion Xen already says to reboot, because no new qube can start either way. The bug only adds that stopping or shutting down qubes cleanly also hangs before that reboot. No data loss was shown.
Why not lower: low is the lowest tag; it is still a real hang in shipped code with a tested one-patch fix.
The existing P: default label came from the Bug report template, not from a maintainer's rating. Both titles change from [bug:mid] to [bug:low] together.

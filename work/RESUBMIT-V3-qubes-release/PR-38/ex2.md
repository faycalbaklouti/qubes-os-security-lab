If user tries to install some conflicting package, it may happen
dependencies will try to remove qubes packages (for example due to
different xen version requirement). Prevent this from happening.

Fixes QubesOS/qubes-issues#10222

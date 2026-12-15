# QubesOS/qubes-issues#11325

xen-hypervisor: ioreq legacy GFN P2M re-insertion after XENMEM_decrease_reservation leaves freed host page mapped R/W [sec:high]

Decision: changed (security grounds added to the first lines).

Inserted text:

Qubes runs QEMU for `sys-net` and `sys-usb` in these stubdomains so that a guest that takes over its QEMU still can't reach other domains. This bug lets code in the stubdomain get past that: in the run below (nested 4.3.2 lab), `sys-usb` read and wrote a marker in `sys-net`'s memory through the freed page. The lab gave the test root in `sys-usb-dm`; getting code running there first, for example through a QEMU bug, was not part of the test.

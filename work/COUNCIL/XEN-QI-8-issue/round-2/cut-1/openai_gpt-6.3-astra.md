REPLACE "The kernel of an HVM qube" WITH "An HVM qube's kernel" because the shorter subject names the same actor.
REPLACE "The default `sys-net` and `sys-usb` are two-vCPU HVM qubes, and so are Windows qubes." WITH "The default `sys-net` and `sys-usb` and Windows qubes are two-vCPU HVMs." because the three examples share one description.
REPLACE "Tests ran on upstream Xen under KVM. On Qubes OS, only the source was checked." WITH "Tests ran on upstream Xen under KVM. Qubes OS checks were source-only." because the distinction between live tests and source checks stays explicit.
REPLACE "The host keeps running regardless of how a qube's kernel uses its emulated PIC." WITH "The host keeps running however a qube's kernel uses its emulated PIC." because the shorter wording preserves the expected behavior.
REPLACE "and the whole host panics:" WITH "and the host panics:" because a host panic already implies the whole host.
REPLACE "The Xen security team received and acknowledged the public report without a patch on 16 Dec." WITH "The Xen security team acknowledged the public report without a patch on 16 Dec." because acknowledgment implies receipt.
REPLACE "No advisory or fix is public as of 21 Dec (the newest XSA is XSA-552 of 15 Dec)." WITH "As of 21 Dec, no advisory or fix is public (latest: XSA-552, 15 Dec)." because the shorter parenthetical retains the advisory number and date.
REPLACE "Whether Qubes HVMs have that serial port is unverified." WITH "That port is unconfirmed on Qubes HVMs." because the shorter sentence preserves the uncertainty about applicability.

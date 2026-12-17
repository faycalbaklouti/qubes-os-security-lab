Issue: QubesOS/qubes-issues#11325, open, tag [sec:high]. Bug report template. The bug is in Xen. There is no open Qubes PR: marmarek closed our QubesOS/qubes-vmm-xen#227 with "For stuff like this, we will apply the official patch when available." The bug and a proposed fix are on xen-devel: https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00877.html ("[RFC PATCH] x86/ioreq: prevent mapping freed page into guest P2M", 11 Dec 2026). It was also reported to security@xenproject.org (no reply recorded). So the issue tracks the Xen fix; keep it short.

Title (new): A device-model stub domain can keep a freed host page mapped in its HVM qube [sec:high]

Qubes OS release: R4.3, xen-hypervisor 4.19.6-6. Upstream Xen staging was still unfixed on 12 Dec 2026 (source reading).

Security grounds (must open the Brief summary):
- Attacker: code running in a device-model stub domain (sys-net-dm or sys-usb-dm), that is, a qube that first took over its QEMU. It controls the ioreq-server device-model calls for its HVM qube and the memory reservation of that qube.
- Boundary: the stub domain is meant to contain a compromised QEMU. With this bug, a host page that Xen has freed stays mapped read-write in the HVM qube's memory, so the HVM qube reaches whatever domain gets that page next.
- Precondition: an HVM qube with a stub domain, the default for sys-net and sys-usb. Getting code into the stub domain was not part of the test: the lab gave the test root there.
- Shown: on Qubes OS 4.3.2 with xen-hypervisor 4.19.6-6 (nested test system), the sequence run as root in sys-usb-dm left the freed page mapped in sys-usb, and sys-usb read and wrote a marker in sys-net's memory through it.

The sequence (five calls from the stub domain against its HVM qube): create an ioreq server; enable it; get its info, which maps the legacy ioreq page (gfn 0xfeff0); decrease_reservation on that page; destroy the server. On destroy Xen puts the page back into the HVM qube's P2M as normal RAM although it is no longer allocated, and then frees it.

Steps to reproduce (in words, for a throwaway test system; root in sys-usb-dm stands in for a compromised QEMU):
1. As root in sys-usb-dm, run the five calls above against sys-usb.
2. Let another domain allocate memory.
3. In sys-usb, read and write gfn 0xfeff0.

Expected (observation): Xen refuses the sequence or leaves gfn 0xfeff0 unmapped.
Actual (observation): gfn 0xfeff0 stays mapped read-write in sys-usb after Xen freed the page; a value written through a page newly given to another mapping is read back through 0xfeff0.

Cause pointer: the xen-devel post above explains the cause (the ioreq server's destroy path re-inserts the legacy ioreq GFN without checking that the page is still allocated).
Workaround: none known.
Affected releases: R4.3 (xen-hypervisor 4.19.6-6 tested live). Other releases not tested.
Fix: upstream Xen; Qubes OS will apply the official patch (marmarek, QubesOS/qubes-vmm-xen#227).
Proof page (with the full trace): PROOF_URL (write this placeholder exactly where the link goes; it is replaced with the permalink when the page is published).
The only fold, at the end of Additional information, is a bold `<details><summary><strong>Testing and verification</strong></summary>` fold. Inside it: one sentence on where it ran (Qubes OS 4.3.2 with xen-hypervisor 4.19.6-6 on a nested test system; root in sys-usb-dm was given by the test setup), these decisive lines in a code block, and the proof page link. Decisive trace lines (run as root in sys-usb-dm against sys-usb, then the alias check):
create       rc=0 errno=0 (none)
enable       rc=0 errno=0 (none)
get_info     rc=0 errno=0 (none)
ioreq_gfn=0xfeff0 bufioreq_gfn=0x0
decrease     rc=1 nr_done=1 errno=0 (none)
destroy      rc=0 errno=0 (none)
map target=3 gfn=0x18000 va=0x7a45620db000 rc=0 errno=0 (none)
write[0]=0x1111222233334444 readback=0x1111222233334444
map target=3 gfn=0xfeff0 va=0x7f2923bbd000 rc=0 errno=0 (none)
read[0]=0x1111222233334444 read[1]=0x0000000000000000
[ 1370.521698] M501_MEM: address=0xfeff0000 before0=0x13572468deadbeef before1=0x00000000000000
[ 1392.978885] M501_MEM: address=0xfeff0000 wrote=0xfeedfacecafebeef readback=0xfeedfacecafebeef
(The last two lines are sys-usb reading the marker 0x13572468deadbeef placed in sys-net's memory and writing a new value, confirmed from dom0 on sys-net.)
Not tested: an attack starting from a guest that first compromises QEMU; real hardware.
Do not mention: the lab-assisted dom0 step in the trace, our closed PRs, our patch file.
Disclosure sentence facts: the AI found the bug, ran the live test on the nested system and wrote this text; a person did not re-run it by hand.

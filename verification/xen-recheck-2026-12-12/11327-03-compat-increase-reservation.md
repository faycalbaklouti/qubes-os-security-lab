# Xen compat XENMEM_increase_reservation BUG_ON: fixed upstream as XSA-550

Status: fixed. Nothing to send.

Xen fixed this on 11 December 2026 as XSA-550 / CVE-2026-142567, commit
`5bbc5247c3fb` ("compat/memory: Skip copy-out for translated guests in
XENMEM_increase_reservation"). Backports: 4.17 `ea997a87b3`, 4.18
`3afa18c911`, 4.19 `272fc1e923`, 4.20 `6d953b3425`, 4.21 `e757463b75`, 4.22
`ef846c1186`.

It is the same defect as our `11327-03` patch (published here on 3 December
2026): a 32-bit HVM or PVH guest could make `compat_memory_op()` read stale
data from the argument translation area and hit a `BUG_ON()`.

Credit: the advisory credits an automated scan run by AMD, later reported by
Anthropic's OSS-Scanner service. This audit found the bug independently but
never reported it to the Xen security team, and does not claim the XSA.

Users: update to a Xen build that contains the backport for your branch.

Untrusted software controlling only its qube's traffic can bypass the firewall qube's enforcement of the user's rules after suspend. The firewall qube still forwards traffic allowed only by a temporary rule that `qvm-firewall list` in dom0 already shows as expired. A temporary rule has an end time (`expire=`), as Qube Settings sets for "Allow full access for N min"; it must be active at suspend, with default settings otherwise. On Qubes OS 4.3.2 with the signed `qubes-core-dom0` 4.3.53-1 I showed that the rule stayed in the firewall qube's QubesDB 157.8 s after the wake-up, and that 655 UDP packets and 132 TCP SYNs that only this rule allowed reached the qube upstream of the firewall qube after the rule's end. With this change the rule left QubesDB 1.1 s after the wake-up. Priority is low because the qube gets only the remaining network time the user granted, but after resume.

`Firewall.save()` schedules expiry with `loop.call_later()`, whose clock stops during suspend. After resume the rule lasts for the sleep duration or its remaining lifetime, whichever is shorter.

In its existing resume loop, `internal.SuspendPost` now saves the firewall of every qube with a temporary rule. Saving drops expired rules, updates the net qube's QubesDB for running qubes and reschedules expiry for valid rules. All saves finish before any resume task starts. Reusing `Firewall.save()` adds no expiry logic. This change and QubesOS/qubes-core-admin#999 can merge in either order.

Packets allowed only by the expired rule still passed until the firewall qube applied the update, 29.1 s after resume in this test. dom0 can't shorten this delay because the firewall qube must run to apply the update.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

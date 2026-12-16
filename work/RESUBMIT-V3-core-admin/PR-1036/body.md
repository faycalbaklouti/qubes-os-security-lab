Untrusted software controlling only its qube's traffic can bypass the firewall qube's enforcement of the user's rules after suspend. The firewall qube still forwards traffic allowed only by a temporary rule that `qvm-firewall list` in dom0 already shows as expired. A temporary rule has an end time (`expire=`), as Qube Settings sets for "Allow full access for N min"; it must be active at suspend, with default settings otherwise. On Qubes OS 4.3.2 with the signed `qubes-core-dom0` 4.3.53-1 I showed that the rule stayed in the firewall qube's QubesDB 157.8 s after the wake-up, and that 655 UDP packets and 132 TCP SYNs that only this rule allowed reached the qube upstream of the firewall qube after the rule's end. Priority is low because the qube gets only the remaining network time the user granted, but after resume.

`Firewall.save()` schedules expiry with `loop.call_later()`, whose clock stops during suspend. So after a resume the rule stays past its end for as long as the system slept, at most the time it had left.

In its existing resume loop, `internal.SuspendPost` now saves the firewall of every qube with a temporary rule. Saving drops expired rules, updates the net qube's QubesDB for running qubes and reschedules expiry for valid rules. All saves finish before any resume task starts. This change and QubesOS/qubes-core-admin#999 can merge in either order.

Packets allowed only by the expired rule still passed until the firewall qube applied the update, 29.1 s after resume in this test. dom0 can't shorten this delay because the firewall qube must run to apply the update.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a nested Qubes OS 4.3.2 test system, in three runs: the signed `qubes-core-dom0` 4.3.53-1, a package built from v4.3.53 plus these commits, then the signed package again, each with about three minutes of S3 sleep. The temporary rule left the firewall qube's QubesDB 157.8 s, 1.1 s and 131.0 s after the wake-up, and 787, 31 and 289 packets that only it allowed reached the upstream qube after its end. With the fix a temporary rule still valid at the wake-up kept working and ended on time, permanent rules kept working, every test qube was running after the wake-up, a halted qube with a broken `firewall.xml` only logged a warning, and a temporary rule without any suspend ended on time. The new unit test fails before the fix and passes after it; CI commands match `main`'s results on every commit. I didn't test real hardware, or a wall-clock step while a temporary rule is active; full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-admin__1036-r3/README.md

</details>

<details><summary>Decisive lines</summary>

Signed 4.3.53-1, the S3 run (`summary.txt`, computed by the test's analysis script from the raw logs):

```
system sleep booked by dom0: last tick before sleep 1797391226.7, resumed 1797391433.9, slept 205.5 s
rule A removed:
  dom0 stops listing it (qvm-firewall list)    1797391438.3 = end +52.3 s, resume +4.3 s
  firewall qube QubesDB entry removed          1797391591.7 = end +205.7 s, resume +157.8 s
  firewall qube nftables rule removed          1797391605.1 = end +219.1 s, resume +171.2 s
```

With this change, the same run:

```
system sleep booked by dom0: last tick before sleep 1797393776.5, resumed 1797393969.1, slept 192.0 s
rule A removed:
  dom0 stops listing it (qvm-firewall list)    1797393971.5 = end +48.5 s, resume +2.4 s
  firewall qube QubesDB entry removed          1797393970.2 = end +47.2 s, resume +1.1 s
  firewall qube nftables rule removed          1797393998.2 = end +75.2 s, resume +29.1 s
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this text and ran the tests on a nested Qubes OS 4.3.2 system, with no check by hand.

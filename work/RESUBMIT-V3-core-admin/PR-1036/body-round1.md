Untrusted software in a qube that the user restricts with firewall rules controls only that qube's own traffic, but after a suspend it gets past the firewall qube's enforcement of those rules. The firewall qube keeps forwarding traffic that only an ended temporary rule allows, while `qvm-firewall list` in dom0 already shows that rule as ended. A temporary rule is one with an end time (`expire=`), which is what Qube Settings writes for "Allow full access for N min"; it has to be active when the system suspends, with default settings otherwise. On Qubes OS 4.3.2 with the signed `qubes-core-dom0` 4.3.53-1 I showed that the rule stayed in the firewall qube's QubesDB 157.8 s after the wake-up, and that 655 UDP packets and 132 TCP SYNs that only this rule allowed reached the qube upstream of the firewall qube after the rule's end. With this change the rule left QubesDB 1.1 s after the wake-up. The priority is low because the qube gets no more network time than the user granted; it gets the rest of it after the wake-up.

`Firewall.save()` schedules the end of a temporary rule with `loop.call_later()`, and that clock doesn't advance while the system is suspended. So after a resume the rule stays for as long as the system slept, at most the time the rule had left.

Before `internal.SuspendPost` resumes the qubes, it now saves the firewall of every qube that has a rule with an end time, in the loop that already walks the qubes for the resume. Saving drops the expired rules, updates the net qube's QubesDB for a running qube and schedules the timer for the rules still valid. The resume tasks only start after that loop, so every save comes before the first qube runs again. This reuses `Firewall.save()` and adds no expiry logic, and it is independent of QubesOS/qubes-core-admin#999; either can merge first.

One limit stays: packets that only the ended rule allowed still passed until the resumed firewall qube applied the update, 29.1 s after the wake-up in this test. dom0 can't shorten that part, because the firewall qube applies the change only once it runs again.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on a nested Qubes OS 4.3.2 test system, not real hardware, in three runs: the signed `qubes-core-dom0` 4.3.53-1, a package built from v4.3.53 plus these commits, then the signed package again, each with about three minutes of S3 sleep. The temporary rule left the firewall qube's QubesDB 157.8 s, 1.1 s and 131.0 s after the wake-up, and 787, 31 and 289 packets that only it allowed reached the upstream qube after its end. With the fix a temporary rule still valid at the wake-up kept working and ended on time, permanent rules kept working, every test qube was running after the wake-up, a halted qube with a broken `firewall.xml` only logged a warning, and a temporary rule without any suspend ended on time. The new unit test fails without the fix and passes with it, and CI's commands give each commit the same results as `main`. I didn't test real hardware, or a wall-clock step while a temporary rule is active; full logs: PROOF_URL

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

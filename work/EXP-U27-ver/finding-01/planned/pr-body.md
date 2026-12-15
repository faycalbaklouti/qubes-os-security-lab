A temporary firewall rule ("Allow full access for N min" in Qube Settings, or `expire=` with `qvm-firewall`) stays enforced after a suspend, past its end time. The extra time is the time the system slept, at most what the rule had left. Meanwhile `qvm-firewall list` and Qube Settings already show the rule as gone.

Why `[sec:low]`: the documentation says the firewall fully protects against unintentional leaks by non-malicious software ("Data leaks", type 3). For that time it doesn't: whatever runs in the qube reaches destinations the listed rules forbid, while dom0 shows the temporary rule as ended. It takes only a temporary rule and a suspend. The qube gets no more network time than the user granted, only later than the user expects, so the priority is low.

The rule is removed by a `loop.call_later()` timer set in `Firewall.save()`. The event loop clock doesn't advance while the system is suspended, so after a resume the timer still waits for the time that was left before the suspend, and the net qube keeps the `accept` rule until it fires.

With this change `internal.SuspendPost` saves the firewall of every qube that has expiring rules, before the qubes are resumed. `Firewall.save()` already skips expired rules, updates the net qube's QubesDB and sets the timer again for the rules that are still valid.

The hook only calls `save()`, so it doesn't depend on #999 (same timer, lost on a qubesd restart) and works in either merge order; the new test also passes on #999's head. A failure for one qube is only logged, whatever the exception, because nothing here may leave the qubes suspended after a wake-up.

Qubes OS 4.3 is affected (`qubes-core-dom0` 4.3.53); the commit cherry-picks cleanly onto `release4.3`.

### Tested

Qubes OS 4.3.2 nested in KVM, with `qubes-core-dom0` 4.3.53 rebuilt as an RPM from v4.3.53 plus this commit (the hunk is the same as on `main`). A qube behind a firewall qube had `accept udp 203.0.113.10:9999` and `drop`. It then got rule A, `accept expire=+300`, and rule B, `accept dst4=198.51.100.78/32` ending 105 s later. The system was suspended to S3 until 45 s after A's end. A third qube upstream of the firewall qube captured every packet (tcpdump), and dom0 logged each change of the firewall qube's QubesDB entries.

| Arm | Time asleep (S3) | Rule A had left when the system went to sleep | Rule A left the firewall qube's QubesDB (read in dom0) | Rule A left the firewall qube's nftables | Packets only rule A allowed, reaching the upstream qube after A's end | Rule B (ends 60 s after the wake-up) left QubesDB |
|---|---|---|---|---|---|---|
| Baseline: stock 4.3.53-1, lab A | 237.6 s | 192.1 s | 191.4 s after the wake-up | 191.5 s after the wake-up | 1829 UDP, 366 TCP SYN | 132.8 s after its end |
| With the fix: 4.3.53-3.u27v, lab B | 247.9 s | 201.3 s | 0.9 s after the wake-up | 29.6 s after the wake-up | 17 UDP, 4 TCP SYN | 0.0 s after its end |
| Stock 4.3.53-1 again, lab B | 234.0 s | 187.4 s | 187.1 s after the wake-up | 217.0 s after the wake-up | 417 UDP, 83 TCP SYN | 129.1 s after its end |

With the stock package the firewall qube kept rule A for as long as the rule had left when the system went to sleep. With this PR qubesd removed it from the firewall qube's QubesDB 0.9 s after the wake-up; the hook runs before the qubes are resumed.

With this PR 17 UDP packets and 4 SYNs that rule A no longer allowed still arrived, the last one 26 s after the wake-up. That is how long the firewall qube took to apply the update after it was resumed; dom0 had written it 0.9 s after the wake-up. This PR can't shorten that step. The figure says little about real hardware: in this nested lab the qubes come back from a suspend slowly (qubesd logs `qubes.SuspendPost timed out after 60 seconds` for them), and without a suspend the same firewall qube applies an update within 0.1 s.

Not tested: real hardware. Not covered: a wall-clock step while a temporary rule is active (the timer has the same blind spot there).

Also checked with the patched package:

- a temporary rule without any suspend ends on time
- rule B stays valid across the resume and ends on time
- the permanent rules hold afterwards
- a client with 82 firewall rules resumes normally (its QubesDB update is larger than the vchan ring and has to queue while the firewall qube is suspended)
- a qube whose `firewall.xml` can't be parsed only logs a warning and doesn't stop the resume

The first and the fourth check ran with an earlier build of this hook, which selected the qubes differently and made the same two calls.

Raw logs, captures and the scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/README.md

<details><summary>Before: stock qubes-core-dom0 4.3.53-1</summary>

runs/baseline-stock-labA/summary.txt

~~~text
run baseline-stock-labA
  run f1-s3-stock-1  2026-12-14T04:32:29Z  dom0 boot_id edfbd198-d217-4eb9-ade8-1965da2d0ecb  lab u27v: nested Qubes OS 4.3.2 in KVM, KSM on at L0
  qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
  internal.py sha256 397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308

rule A = accept (everything), temporary: stored end 1797223014
rule B = accept 198.51.100.78, temporary: stored end 1797223119
both added at 1797222774.0 (A lasts 240 s, B 345 s)
system sleep booked by dom0: last tick before sleep 1797222821.9, resumed 1797223060.4, slept 237.6 s
suspend requested at 1797222816.7; rule A had 192.1 s left when dom0 stopped; A's end is 46.4 s before the resume; B's end is 58.6 s after the resume

rule A removed:
  dom0 stops listing it (qvm-firewall list)    1797223061.1 = end +47.1 s, resume +0.7 s
  firewall qube QubesDB entry removed          1797223251.8 = end +237.8 s, resume +191.4 s
  firewall qube nftables rule removed          1797223251.9 = end +237.9 s, resume +191.5 s
rule B removed:
  dom0 stops listing it (qvm-firewall list)    1797223119.9 = end +0.9 s, resume +59.5 s
  firewall qube QubesDB entry removed          1797223251.8 = end +132.8 s, resume +191.4 s
  firewall qube nftables rule removed          1797223251.9 = end +132.9 s, resume +191.5 s

packets from the client that reached the upstream qube (tcpdump there: 8199 packets in upstream.pcap):
  before the temporary rules were added: forbidden kinds 0, allowed flow 151
  UDP to 198.51.100.77 (allowed only by rule A)        after its rule's end:  1829, last one end +237.6 s (resume +191.2 s)
                                                         of those, later than 15 s after the resume: 1705; all arrivals after the resume: 1829
  TCP SYN to 198.51.100.77:80 (allowed only by rule A) after its rule's end:   366, last one end +237.4 s (resume +191.0 s)
                                                         of those, later than 15 s after the resume: 341; all arrivals after the resume: 366
  UDP to 198.51.100.78 (allowed by rule A or B)        after its rule's end:  1293, last one end +132.6 s (resume +191.2 s)
                                                         of those, later than 15 s after the resume: 1293; all arrivals after the resume: 1829
  UDP to 198.51.100.78 between the resume and B's end (must pass while B is valid): 536
  allowed flow (UDP 203.0.113.10:9999) after the resume: 2601
  allowed flow (UDP 203.0.113.10:9999) in the whole run: 3199
  forbidden kinds from 5 s after both temporary rules left the firewall qube's nftables to the end of the run (68 s): 0
~~~

runs/baseline-stock-labA/tick.log

~~~text
1797222759.043 start boottime-monotonic=-0.000
1797223060.386 RESUMED slept=237.613 last_tick_before_sleep=1797222821.925 wall_step=238.461
~~~

runs/baseline-stock-labA/fwlistwatch.log

~~~text
1797222759.139 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797222775.406 action=accept expire=1797223014;action=accept dst4=198.51.100.78/32 expire=1797223119;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797223061.065 action=accept dst4=198.51.100.78/32 expire=1797223119;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797223119.861 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
~~~

runs/baseline-stock-labA/qdbwatch.log

~~~text
1797222759.028 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797222774.290 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797222774.506 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797223251.825 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
~~~

</details>

<details><summary>After: qubes-core-dom0 4.3.53-3.u27v (v4.3.53 plus the commit)</summary>

runs/final-patched-labB/summary.txt

~~~text
run final-patched-labB
  run f1-s3-final  2026-12-14T07:50:53Z  dom0 boot_id 8adbd291-5a13-4a35-8df2-e38a7d135e96  lab lab-u27v on e2e1: nested Qubes OS 4.3.2 in KVM, KSM on at L0
  qubes-core-dom0-4.3.53-3.u27v.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
  internal.py sha256 841116f69f8c38634475be65f5e8ab81878e4c934b0d4d683b4a01190214ec71

rule A = accept (everything), temporary: stored end 1797234978
rule B = accept 198.51.100.78, temporary: stored end 1797235082
both added at 1797234677.7 (A lasts 300 s, B 404 s)
system sleep booked by dom0: last tick before sleep 1797234776.7, resumed 1797235025.0, slept 247.9 s
suspend requested at 1797234722.8; rule A had 201.3 s left when dom0 stopped; A's end is 47.0 s before the resume; B's end is 57.0 s after the resume

rule A removed:
  dom0 stops listing it (qvm-firewall list)    1797235029.4 = end +51.4 s, resume +4.4 s
  firewall qube QubesDB entry removed          1797235025.9 = end +47.9 s, resume +0.9 s
  firewall qube nftables rule removed          1797235054.6 = end +76.6 s, resume +29.6 s
rule B removed:
  dom0 stops listing it (qvm-firewall list)    1797235086.2 = end +4.2 s, resume +61.1 s
  firewall qube QubesDB entry removed          1797235082.0 = end +0.0 s, resume +57.0 s
  firewall qube nftables rule removed          1797235085.7 = end +3.7 s, resume +60.7 s

packets from the client that reached the upstream qube (tcpdump there: 3499 packets in upstream.pcap):
  before the temporary rules were added: forbidden kinds 0, allowed flow 149
  UDP to 198.51.100.77 (allowed only by rule A)        after its rule's end:    17, last one end +72.6 s (resume +25.6 s)
                                                         of those, later than 15 s after the resume: 13; all arrivals after the resume: 17
  TCP SYN to 198.51.100.77:80 (allowed only by rule A) after its rule's end:     4, last one end +71.3 s (resume +24.3 s)
                                                         of those, later than 15 s after the resume: 3; all arrivals after the resume: 4
  UDP to 198.51.100.78 (allowed by rule A or B)        after its rule's end:     4, last one end +2.9 s (resume +59.8 s)
                                                         of those, later than 15 s after the resume: 4; all arrivals after the resume: 111
  UDP to 198.51.100.78 between the resume and B's end (must pass while B is valid): 107
  allowed flow (UDP 203.0.113.10:9999) after the resume: 1072
  allowed flow (UDP 203.0.113.10:9999) in the whole run: 1901
  forbidden kinds from 5 s after both temporary rules left the firewall qube's nftables to the end of the run (236 s): 0
~~~

runs/final-patched-labB/tick.log

~~~text
1797234662.854 start boottime-monotonic=-0.000
1797235025.023 RESUMED slept=247.875 last_tick_before_sleep=1797234776.657 wall_step=248.366
~~~

runs/final-patched-labB/fwlistwatch.log

~~~text
1797234662.983 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797234678.340 action=accept expire=1797234978;action=accept dst4=198.51.100.78/32 expire=1797235082;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797235029.390 action=accept dst4=198.51.100.78/32 expire=1797235082;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797235086.170 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
~~~

runs/final-patched-labB/qdbwatch.log

~~~text
1797234662.855 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797234678.024 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797234678.124 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797235025.945 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797235082.033 0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797235225.995 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
~~~

</details>

<details><summary>Reverted: stock 4.3.53-1 installed again</summary>

runs/final-reverted-stock-labB/summary.txt

~~~text
run final-reverted-stock-labB
  run f1-s3-reverted2  2026-12-14T08:11:15Z  dom0 boot_id 325a232c-57b7-4969-a250-57686292a784  lab lab-u27v on e2e1: nested Qubes OS 4.3.2 in KVM, KSM on at L0
  qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
  internal.py sha256 397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308

rule A = accept (everything), temporary: stored end 1797236200
rule B = accept 198.51.100.78, temporary: stored end 1797236305
both added at 1797235899.8 (A lasts 300 s, B 405 s)
system sleep booked by dom0: last tick before sleep 1797236012.6, resumed 1797236247.0, slept 234.0 s
suspend requested at 1797235948.0; rule A had 187.4 s left when dom0 stopped; A's end is 47.0 s before the resume; B's end is 58.0 s after the resume

rule A removed:
  dom0 stops listing it (qvm-firewall list)    1797236247.7 = end +47.7 s, resume +0.6 s
  firewall qube QubesDB entry removed          1797236434.1 = end +234.1 s, resume +187.1 s
  firewall qube nftables rule removed          1797236464.1 = end +264.1 s, resume +217.0 s
rule B removed:
  dom0 stops listing it (qvm-firewall list)    1797236309.6 = end +4.6 s, resume +62.5 s
  firewall qube QubesDB entry removed          1797236434.1 = end +129.1 s, resume +187.1 s
  firewall qube nftables rule removed          1797236464.1 = end +159.1 s, resume +217.0 s

packets from the client that reached the upstream qube (tcpdump there: 4544 packets in upstream.pcap):
  before the temporary rules were added: forbidden kinds 0, allowed flow 148
  UDP to 198.51.100.77 (allowed only by rule A)        after its rule's end:   417, last one end +262.0 s (resume +214.9 s)
                                                         of those, later than 15 s after the resume: 403; all arrivals after the resume: 417
  TCP SYN to 198.51.100.77:80 (allowed only by rule A) after its rule's end:    83, last one end +261.4 s (resume +214.4 s)
                                                         of those, later than 15 s after the resume: 81; all arrivals after the resume: 83
  UDP to 198.51.100.78 (allowed by rule A or B)        after its rule's end:   285, last one end +157.0 s (resume +214.9 s)
                                                         of those, later than 15 s after the resume: 285; all arrivals after the resume: 417
  UDP to 198.51.100.78 between the resume and B's end (must pass while B is valid): 132
  allowed flow (UDP 203.0.113.10:9999) after the resume: 1273
  allowed flow (UDP 203.0.113.10:9999) in the whole run: 2124
  forbidden kinds from 5 s after both temporary rules left the firewall qube's nftables to the end of the run (80 s): 0
~~~

runs/final-reverted-stock-labB/tick.log

~~~text
1797235884.947 start boottime-monotonic=-0.000
1797236247.042 RESUMED slept=233.970 last_tick_before_sleep=1797236012.557 wall_step=234.486
~~~

runs/final-reverted-stock-labB/fwlistwatch.log

~~~text
1797235885.088 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797235900.470 action=accept expire=1797236200;action=accept dst4=198.51.100.78/32 expire=1797236305;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797236247.687 action=accept dst4=198.51.100.78/32 expire=1797236305;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797236309.561 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
~~~

runs/final-reverted-stock-labB/qdbwatch.log

~~~text
1797235884.927 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797235900.099 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797235900.301 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797236434.109 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797236539.071 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
~~~

</details>

<details><summary>Must keep working (first form of the commit): no suspend; a client with 82 rules</summary>

runs/plain-patched-labB/summary.txt

~~~text
run plain-patched-labB
  run f1-plain-patched2  2026-12-14T05:32:23Z  dom0 boot_id 70a4ff7e-f5b3-4a61-88c3-7e6adea9bcc1  lab lab-u27v on e2e1: nested Qubes OS 4.3.2 in KVM, KSM on at L0
  qubes-core-dom0-4.3.53-2.u27v.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
  internal.py sha256 96805d4899938007010d9b914b1da48ac099c5be5ab67c04a054f7226326c4c6

rule A = accept (everything), temporary: stored end 1797226407
rule B = accept 198.51.100.78, temporary: stored end 1797226437
both added at 1797226366.9 (A lasts 40 s, B 70 s)
no system sleep in this run

rule A removed:
  dom0 stops listing it (qvm-firewall list)    1797226408.6 = end +1.6 s
  firewall qube QubesDB entry removed          1797226407.0 = end +0.0 s
  firewall qube nftables rule removed          1797226407.0 = end +0.0 s
rule B removed:
  dom0 stops listing it (qvm-firewall list)    1797226439.8 = end +2.8 s
  firewall qube QubesDB entry removed          1797226437.1 = end +0.1 s
  firewall qube nftables rule removed          1797226437.1 = end +0.1 s

packets from the client that reached the upstream qube (tcpdump there: 2207 packets in upstream.pcap):
  before the temporary rules were added: forbidden kinds 0, allowed flow 138
  UDP to 198.51.100.77 (allowed only by rule A)        after its rule's end:     1, last one end +0.0 s
  TCP SYN to 198.51.100.77:80 (allowed only by rule A) after its rule's end:     0
  UDP to 198.51.100.78 (allowed by rule A or B)        after its rule's end:     0
  allowed flow (UDP 203.0.113.10:9999) in the whole run: 1087
  forbidden kinds from 5 s after both temporary rules left the firewall qube's nftables to the end of the run (21 s): 0
~~~

runs/patched-long-rule-list-labB/big-rules.txt

~~~text
rules saved: 82
QubesDB entries for the client: 83 lines, 5455 bytes of text (each entry also carries a 72-byte header on the vchan)
~~~

runs/patched-long-rule-list-labB/states-after-resume.txt

~~~text
e2e-u27v-bad|Halted
e2e-u27v-c1|Running
e2e-u27v-fw|Running
e2e-u27v-tpl|Halted
e2e-u27v-up|Running
~~~

runs/patched-long-rule-list-labB/summary.txt

~~~text
run patched-long-rule-list-labB
  run f1-s3-patched3  2026-12-14T07:06:33Z  dom0 boot_id e12585a5-564f-426f-9b00-7edbcc99b836  lab lab-u27v on e2e1: nested Qubes OS 4.3.2 in KVM, KSM on at L0
  qubes-core-dom0-4.3.53-2.u27v.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
  internal.py sha256 96805d4899938007010d9b914b1da48ac099c5be5ab67c04a054f7226326c4c6

rule A = accept (everything), temporary: stored end 1797232317
rule B = accept 198.51.100.78, temporary: stored end 1797232422
both added at 1797232017.2 (A lasts 300 s, B 405 s)
system sleep booked by dom0: last tick before sleep 1797232151.7, resumed 1797232364.0, slept 211.7 s
suspend requested at 1797232067.2; rule A had 165.3 s left when dom0 stopped; A's end is 47.0 s before the resume; B's end is 58.0 s after the resume

rule A removed:
  dom0 stops listing it (qvm-firewall list)    1797232365.7 = end +48.7 s, resume +1.6 s
  firewall qube QubesDB entry removed          1797232364.9 = end +47.9 s, resume +0.9 s
  firewall qube nftables rule removed          1797232388.6 = end +71.6 s, resume +24.5 s
rule B removed:
  dom0 stops listing it (qvm-firewall list)    1797232422.7 = end +0.7 s, resume +58.6 s
  firewall qube QubesDB entry removed          1797232422.1 = end +0.1 s, resume +58.0 s
  firewall qube nftables rule removed          1797232435.5 = end +13.5 s, resume +71.4 s

packets from the client that reached the upstream qube (tcpdump there: 4541 packets in upstream.pcap):
  before the temporary rules were added: forbidden kinds 0, allowed flow 147
  UDP to 198.51.100.77 (allowed only by rule A)        after its rule's end:    32, last one end +68.8 s (resume +21.8 s)
                                                         of those, later than 15 s after the resume: 21; all arrivals after the resume: 32
  TCP SYN to 198.51.100.77:80 (allowed only by rule A) after its rule's end:     6, last one end +67.1 s (resume +20.1 s)
                                                         of those, later than 15 s after the resume: 4; all arrivals after the resume: 6
  UDP to 198.51.100.78 (allowed by rule A or B)        after its rule's end:    16, last one end +7.9 s (resume +65.8 s)
                                                         of those, later than 15 s after the resume: 16; all arrivals after the resume: 172
  UDP to 198.51.100.78 between the resume and B's end (must pass while B is valid): 156
  allowed flow (UDP 203.0.113.10:9999) after the resume: 1802
  allowed flow (UDP 203.0.113.10:9999) in the whole run: 2705
  forbidden kinds from 5 s after both temporary rules left the firewall qube's nftables to the end of the run (420 s): 0
~~~

</details>

<details><summary>Unit tests on main, v4.3.53 and #999's head; real-object check; black and pylint</summary>

checks/build.log

~~~text
== 2026-12-14T07:39:26Z <lab-host> boot_id b09c74d7-8e85-44e6-8f77-eae7f8c6831a image localhost/track-c-8481-f41:latest 1a4cf0dcefac
origin/main e4f81ba169bc5cd467c26ab9cf7f2970497a07af; v4.3.53 16d5a7333423497c0dcfd4ced50a69e958b0743b; pr999 cbb0d31331fbda6254abc3334a99444c07b8b0e8
applied all
fix commit on main: d66a54e6d4635a99bb9c6569f887b6e09ff10a4b
faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
api/internal: drop expired firewall rules on resume

 qubes/api/internal.py       | 15 +++++++++++++++
 qubes/tests/api_internal.py | 27 +++++++++++++++++++++++++++
 2 files changed, 42 insertions(+)
applied test
cherry-pick onto v4.3.53: clean, 0174d8b2d4f889baf3488fdbd4ba9faf68658159
cherry-pick onto #999 head: clean, c6242fa12972ab6909938eb8fed0e483c3168d7c
applied test
--- changed lines identical on main and on v4.3.53:
IDENTICAL_HUNK
== unit arm: 1: main + only the new test (must fail)
    return func(*args, **kwds)
  File "/src/qubes/tests/api_internal.py", line 242, in test_002_suspend_post_expire_firewall_rules
    expiring_vm.firewall.save.assert_called_once_with()
    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^
  File "/usr/lib64/python3.13/unittest/mock.py", line 990, in assert_called_once_with
    raise AssertionError(msg)
AssertionError: Expected 'save' to be called once. Called 0 times.

----------------------------------------------------------------------
Ran 5 tests in 0.207s

FAILED (failures=1)
== unit arm: 2: main + fix (must pass)
/src/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
.....
----------------------------------------------------------------------
Ran 5 tests in 0.193s

OK
== unit arm: 2b: main + fix, firewall model tests
/src/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
............x.....x....................................
----------------------------------------------------------------------
Ran 55 tests in 7.587s

OK (expected failures=2)
== unit arm: 3: fix on v4.3.53 (the tree of the lab package)
/src/qubes/tests/__init__.py:512: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
....
----------------------------------------------------------------------
Ran 4 tests in 0.162s

OK
== unit arm: 4: #999 head + only the new test (must fail)
    return func(*args, **kwds)
  File "/src/qubes/tests/api_internal.py", line 242, in test_002_suspend_post_expire_firewall_rules
    expiring_vm.firewall.save.assert_called_once_with()
    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^
  File "/usr/lib64/python3.13/unittest/mock.py", line 990, in assert_called_once_with
    raise AssertionError(msg)
AssertionError: Expected 'save' to be called once. Called 0 times.

----------------------------------------------------------------------
Ran 5 tests in 0.200s

FAILED (failures=1)
== unit arm: 5: #999 head + fix (must pass)
/src/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
.....
----------------------------------------------------------------------
Ran 5 tests in 0.187s

OK
== black/pylint availability in the image
package black is not installed package python3-pylint is not installed 
== rpm build (v4.3.53 + fix)
29:Version:	4.3.53
30:Release:	3.u27v%{dist}
rpmbuild rc=0
+ RPM_EC=0
++ jobs -p
+ exit 0

RPM build warnings:
    %source_date_epoch_from_changelog is set, but %changelog has no entries to take a date from
total 1360
drwxr-xr-x 2 root root    4096 Dec 14 07:39 .
drwxr-xr-x 3 root root    4096 Dec 14 07:39 ..
-rw-r--r-- 1 root root 1383087 Dec 14 07:39 qubes-core-dom0-4.3.53-3.u27v.fc41.noarch.rpm
b5e1a75580419771d285ab755463de67d8cd9a74b4f3d383c6e518c40e2c24ad  /srv/u27v/build/rpmbuild/RPMS/noarch/qubes-core-dom0-4.3.53-3.u27v.fc41.noarch.rpm
== stock package from the Qubes repository (for the revert arm)
a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6  qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
== build end 2026-12-14T07:40:00Z
~~~

checks/real-save-check.log

~~~text
== f1-main (d66a54e6)
rules added:    {'policy': 'drop', '0000': 'action=accept', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'}
after the hook: {'policy': 'drop', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'} ['firewall-changed']
pending timers (seconds from now): [-2, 596]
REAL_OBJECT_CHECK_OK
== f1-rel (0174d8b2)
rules added:    {'policy': 'drop', '0000': 'action=accept', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'}
after the hook: {'policy': 'drop', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'} ['firewall-changed']
pending timers (seconds from now): [-1, 597]
REAL_OBJECT_CHECK_OK
== f1-on-999 (c6242fa1)
rules added:    {'policy': 'drop', '0000': 'action=accept', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'}
after the hook: {'policy': 'drop', '0000': 'action=accept dst4=198.51.100.78/32', '0001': 'action=drop'} ['firewall-changed']
pending timers (seconds from now): [596]
REAL_OBJECT_CHECK_OK
~~~

checks/lint.log

~~~text
== 2026-12-14T07:41:10Z black and pylint on finding-01's commit (parent e4f81ba169bc5cd467c26ab9cf7f2970497a07af)
applied: api/internal: drop expired firewall rules on resume
black, 26.12.0 (compiled: yes)
Python (CPython) 3.12.3
pylint 4.2.0
--- black configuration in the repository:
--- black --check -l 80 on the two files, tree: base
All done! ✨ 🍰 ✨
2 files would be left unchanged.
--- black --check -l 80 on the two files, tree: fix
All done! ✨ 🍰 ✨
2 files would be left unchanged.
--- black --diff -l 80 on the two files of the fixed tree (empty means no change wanted):
pylint exit status, tree base: 0
--- pylint (.pylintrc of the repository, PYTHONPATH=test-packages:qubes-core-qrexec, as in .gitlab-ci.yml) on qubes/api/internal.py and qubes/tests/api_internal.py, tree base: 0 message lines; raw output tail:


------------------------------------
Your code has been rated at 10.00/10

pylint exit status, tree fix: 0
--- pylint (.pylintrc of the repository, PYTHONPATH=test-packages:qubes-core-qrexec, as in .gitlab-ci.yml) on qubes/api/internal.py and qubes/tests/api_internal.py, tree fix: 0 message lines; raw output tail:


------------------------------------
Your code has been rated at 10.00/10

--- messages only in the fixed tree (line numbers removed before comparing):
--- messages only in the parent tree:
--- first messages of the fixed tree, for context:
== done 2026-12-14T07:41:20Z; throwaway clone and venv removed
~~~

</details>

<details><summary>Package swaps (hashes, rpm -K, rpm -V)</summary>

logs/package-swaps.txt

~~~text
arm-final-patched.log:== 2026-12-14T07:46:30Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590: swap to final: qubes-core-dom0-4.3.53-3.u27v.fc41.noarch.rpm sha256 b5e1a75580419771d285ab755463de67d8cd9a74b4f3d383c6e518c40e2c24ad
arm-final-patched.log:before: qubes-core-dom0-4.3.53-1.fc41.noarch 397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308
arm-final-patched.log:/root/u27v/rpm/qubes-core-dom0-4.3.53-3.u27v.fc41.noarch.rpm: digests OK
arm-final-patched.log:after: qubes-core-dom0-4.3.53-3.u27v.fc41.noarch 841116f69f8c38634475be65f5e8ab81878e4c934b0d4d683b4a01190214ec71
arm-final-patched.log:lines of the fix in internal.py: 1 / isinstance form: 1
arm-final-patched.log:rpm -V (without __pycache__ and /var/run/qubes): []
arm-final-reverted.log:== 2026-12-14T08:06:54Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590: swap to stock: qubes-core-dom0-4.3.53-1.fc41.noarch.rpm sha256 a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6
arm-final-reverted.log:before: qubes-core-dom0-4.3.53-3.u27v.fc41.noarch 841116f69f8c38634475be65f5e8ab81878e4c934b0d4d683b4a01190214ec71
arm-final-reverted.log:/root/u27v/rpm/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
arm-final-reverted.log:after: qubes-core-dom0-4.3.53-1.fc41.noarch 397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308
arm-final-reverted.log:lines of the fix in internal.py: 0 / isinstance form: 0
arm-final-reverted.log:rpm -V (without __pycache__ and /var/run/qubes): []
arm-patched-first-run.log:== 2026-12-14T05:05:01Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590: swap to patched: qubes-core-dom0-4.3.53-2.u27v.fc41.noarch.rpm sha256 7431acd5a15b0188ad29de41746006567f4fad25e5de99258c9236d9d68ead71
arm-patched-first-run.log:before: qubes-core-dom0-4.3.53-1.fc41.noarch 397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308
arm-patched-first-run.log:/root/u27v/rpm/qubes-core-dom0-4.3.53-2.u27v.fc41.noarch.rpm: digests OK
arm-patched-first-run.log:after: qubes-core-dom0-4.3.53-2.u27v.fc41.noarch 96805d4899938007010d9b914b1da48ac099c5be5ab67c04a054f7226326c4c6
arm-patched-first-run.log:lines of the fix in internal.py: 1
arm-patched-first-run.log:rpm -V (without __pycache__ and /var/run/qubes): []
arm-reverted.log:== 2026-12-14T05:47:45Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590: swap to stock: qubes-core-dom0-4.3.53-1.fc41.noarch.rpm sha256 a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6
arm-reverted.log:before: qubes-core-dom0-4.3.53-2.u27v.fc41.noarch 96805d4899938007010d9b914b1da48ac099c5be5ab67c04a054f7226326c4c6
arm-reverted.log:/root/u27v/rpm/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
arm-reverted.log:after: qubes-core-dom0-4.3.53-1.fc41.noarch 397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308
arm-reverted.log:lines of the fix in internal.py: 0
arm-reverted.log:rpm -V (without __pycache__ and /var/run/qubes): []
arm-patched-long-rule-list.log:== 2026-12-14T07:02:17Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590: swap to patched: qubes-core-dom0-4.3.53-2.u27v.fc41.noarch.rpm sha256 7431acd5a15b0188ad29de41746006567f4fad25e5de99258c9236d9d68ead71
arm-patched-long-rule-list.log:before: qubes-core-dom0-4.3.53-1.fc41.noarch 397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308
arm-patched-long-rule-list.log:/root/u27v/rpm/qubes-core-dom0-4.3.53-2.u27v.fc41.noarch.rpm: digests OK
arm-patched-long-rule-list.log:after: qubes-core-dom0-4.3.53-2.u27v.fc41.noarch 96805d4899938007010d9b914b1da48ac099c5be5ab67c04a054f7226326c4c6
arm-patched-long-rule-list.log:lines of the fix in internal.py: 1
arm-patched-long-rule-list.log:rpm -V (without __pycache__ and /var/run/qubes): []
~~~

</details>

Written with AI assistance.

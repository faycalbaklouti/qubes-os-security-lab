TITLE: api/internal: drop expired firewall rules on resume [sec:low]

After a suspend, the firewall qube keeps enforcing a temporary rule ("Allow full access for N min" in Qube Settings) past its end, for up to the time it had left, while `qvm-firewall list` already hides it.

Security grounds: software in that qube, which controls only its own traffic, can reach destinations the displayed rules forbid, through the firewall qube, when the system suspends during such a rule (closing the lid suspends). The [documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html) says the firewall fully protects against unintentional leaks. Low priority: the qube gets no more open time than granted, only later.

The expiry timer uses the event loop's monotonic clock, which stops during sleep. On wake-up, before any qube resumes, qubesd now saves the firewall of each qube with temporary rules: `Firewall.save()` already skips expired rules, updates QubesDB and re-arms the timer.

On Qubes OS 4.3.2, with the rule ending during a 4-minute sleep:

| qubes-core-dom0 | Rule left QubesDB after the wake-up | Forbidden packets that passed |
|---|---|---|
| 4.3.53-1 (stock) | 191.4 s | 1829 UDP, 366 TCP SYN |
| v4.3.53 + this commit | 0.9 s | 17 UDP, 4 TCP SYN |

With the fix, those passed before the resumed firewall qube applied the update (29.6 s in this nested setup, whose qubes resumed slowly; real hardware not measured). The new unit test fails on `main` and #999's head, and passes with the fix. [Proof and raw logs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/README.md).

R4.3 is affected; the commit cherry-picks cleanly onto release4.3.

<details><summary>Before: stock qubes-core-dom0 4.3.53-1 keeps the ended rule for 191.4 s after the wake-up</summary>

Commands (rule A is what Qube Settings writes for "Allow full access"):

```
# dom0; client is the firewalled qube, its net qube is the firewall qube
qvm-firewall client reset
qvm-firewall client del accept
qvm-firewall client add accept dst4=203.0.113.10/32 proto=udp dstports=9999
qvm-firewall client add drop
qvm-firewall client add --before 0 accept dst4=198.51.100.78/32 expire=+345   # rule B
qvm-firewall client add --before 0 accept expire=+240                         # rule A
rtcwake -m no -u -t <end of rule A + 45 s>
systemctl suspend
```

The client sends ten rounds per second: UDP to 203.0.113.10:9999 (allowed by a permanent rule), UDP to 198.51.100.77 (allowed only by rule A), UDP to 198.51.100.78 (rule A or B), and every fifth round a TCP SYN to 198.51.100.77:80. The qube upstream of the firewall qube records every packet. dom0 logs what `qvm-firewall --raw client list` shows (`fwlistwatch.log`) and the client's entries in the firewall qube's QubesDB (`qdbwatch.log`); `tick.log` records the sleep. This run's capture file couldn't be copied out; `arrivals.log` holds the same 8199 decoded packets.

`summary.txt`:

```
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
```

`tick.log`, `fwlistwatch.log`, `qdbwatch.log`:

```
1797222759.043 start boottime-monotonic=-0.000
1797223060.386 RESUMED slept=237.613 last_tick_before_sleep=1797222821.925 wall_step=238.461

1797222759.139 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797222775.406 action=accept expire=1797223014;action=accept dst4=198.51.100.78/32 expire=1797223119;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797223061.065 action=accept dst4=198.51.100.78/32 expire=1797223119;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797223119.861 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;

1797222759.028 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797222774.290 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797222774.506 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797223251.825 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
```

Raw logs: [runs/baseline-stock-labA](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/baseline-stock-labA)

</details>

<details><summary>After: v4.3.53 plus this commit removes the ended rule 0.9 s after the wake-up; a rule still valid ends on time</summary>

Same commands with `expire=+300` (rule A) and `expire=+405` (rule B). Rule B was still valid at the wake-up: it kept passing traffic and left QubesDB at its end. A halted qube with a truncated `firewall.xml` only logged a warning, and the resume went on.

`summary.txt`:

```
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
```

`tick.log`, `fwlistwatch.log`, `qdbwatch.log`:

```
1797234662.854 start boottime-monotonic=-0.000
1797235025.023 RESUMED slept=247.875 last_tick_before_sleep=1797234776.657 wall_step=248.366

1797234662.983 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797234678.340 action=accept expire=1797234978;action=accept dst4=198.51.100.78/32 expire=1797235082;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797235029.390 action=accept dst4=198.51.100.78/32 expire=1797235082;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797235086.170 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;

1797234662.855 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797234678.024 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797234678.124 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797235025.945 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797235082.033 0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797235225.995 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
```

qubesd journal:

```
Dec 14 07:57:05.852297 dom0 qubesd[2094]: WARNING: vm.<halted qube>: Failed to expire firewall rules: Premature end of data in tag rule line 1, line 1, column 36 (firewall.xml, line 1)
```

Raw logs: [runs/final-patched-labB](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/final-patched-labB)

</details>

<details><summary>Stock 4.3.53-1 installed again (rpm -K signatures OK, rpm -V clean): the rule stays 187.1 s after the wake-up</summary>

Same commands as the run with the fix.

`summary.txt`:

```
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
```

`tick.log`, `fwlistwatch.log`, `qdbwatch.log`:

```
1797235884.947 start boottime-monotonic=-0.000
1797236247.042 RESUMED slept=233.970 last_tick_before_sleep=1797236012.557 wall_step=234.486

1797235885.088 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797235900.470 action=accept expire=1797236200;action=accept dst4=198.51.100.78/32 expire=1797236305;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797236247.687 action=accept dst4=198.51.100.78/32 expire=1797236305;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797236309.561 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;

1797235884.927 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797235900.099 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797235900.301 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797236434.109 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797236539.071 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
```

Raw logs: [runs/final-reverted-stock-labB](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/final-reverted-stock-labB)

</details>

<details><summary>Unit tests: the new test fails on main and #999's head, and passes with the fix on main, v4.3.53 and #999's head; black and pylint clean</summary>

`python3 -m unittest qubes.tests.api_internal` (run 2b: `qubes.tests.firewall`):

```
== run 1: main + only the new test (must fail)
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
== run 2: main + fix (must pass)
/src/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
.....
----------------------------------------------------------------------
Ran 5 tests in 0.193s

OK
== run 2b: main + fix, firewall model tests
/src/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
............x.....x....................................
----------------------------------------------------------------------
Ran 55 tests in 7.587s

OK (expected failures=2)
== run 3: fix on v4.3.53 (the tree of the lab package)
/src/qubes/tests/__init__.py:512: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
....
----------------------------------------------------------------------
Ran 4 tests in 0.162s

OK
== run 4: #999 head + only the new test (must fail)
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
== run 5: #999 head + fix (must pass)
/src/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
.....
----------------------------------------------------------------------
Ran 5 tests in 0.187s

OK
```

The hook's two calls against a real `Firewall` object (expired rule `0000` gone, valid rule re-armed):

```
== main + fix (d66a54e6)
rules added:    {'policy': 'drop', '0000': 'action=accept', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'}
after the hook: {'policy': 'drop', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'} ['firewall-changed']
pending timers (seconds from now): [-2, 596]
REAL_OBJECT_CHECK_OK
== v4.3.53 + fix (0174d8b2)
rules added:    {'policy': 'drop', '0000': 'action=accept', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'}
after the hook: {'policy': 'drop', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'} ['firewall-changed']
pending timers (seconds from now): [-1, 597]
REAL_OBJECT_CHECK_OK
== #999's head + fix (c6242fa1)
rules added:    {'policy': 'drop', '0000': 'action=accept', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'}
after the hook: {'policy': 'drop', '0000': 'action=accept dst4=198.51.100.78/32', '0001': 'action=drop'} ['firewall-changed']
pending timers (seconds from now): [596]
REAL_OBJECT_CHECK_OK
```

```
black, 26.12.0 (compiled: yes)
pylint 4.2.0
--- black --check -l 80 on the two files, tree: fix
2 files would be left unchanged.
pylint exit status, tree fix: 0
Your code has been rated at 10.00/10
```

Raw logs: [checks/](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/checks)

</details>

Written with AI assistance.

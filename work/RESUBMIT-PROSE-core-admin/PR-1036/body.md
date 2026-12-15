The net qube can keep allowing traffic after a temporary firewall rule ends, if the system suspends while the rule is active. After the wake-up, `qvm-firewall list` in dom0 no longer shows the rule.

Security grounds: after the rule ends, a compromised qube can send traffic through its net qube to destinations that its firewall rules block. This needs such a rule to be active when the system suspends. Qube Settings adds one for "Allow full access for N min", and no other setting needs to change. I reproduced the problem on Qubes OS 4.3.2 with the unmodified `qubes-core-dom0` 4.3.53-1. After about four minutes of sleep, packets that only the ended rule allowed kept reaching the upstream qube for over three minutes after the wake-up.

qubesd ends temporary rules with an event-loop timer, and the clock of that timer stops during suspend. Before resuming the qubes, qubesd now saves the firewall of each local qube with expiring rules, except dom0. Saving drops the expired rules, updates the QubesDB of the net qube and schedules the next expiry.

I tested three suspends of about four minutes on Qubes OS 4.3.2 under KVM, with KSM on in the host, so the timing is what this test system showed. For the runs with this change and with the package installed again, I requested the same rule lengths on the same test system. The first run used a second instance of that system and a shorter rule.

| `qubes-core-dom0` | Rule gone from the net qube's QubesDB, after the wake-up | Rule gone from its nftables, after the wake-up | Packets that only the rule allowed, after its end |
|---|---|---|---|
| 4.3.53-1, unmodified | 191.4 s | 191.5 s | 1829 UDP, 366 TCP SYN |
| v4.3.53 plus this change | 0.9 s | 29.6 s | 17 UDP, 4 TCP SYN |
| 4.3.53-1, installed again | 187.1 s | 217.0 s | 417 UDP, 83 TCP SYN |

With this change some packets still passed, because the net qube applied the update only 29.6 s after the wake-up. qubesd doesn't wait for the net qube to apply the update. I didn't measure this delay on real hardware.

The new unit test fails without the change and passes with it. Qubes OS 4.3 is affected, and the commit cherry-picks onto `release4.3` without conflict. The [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/README.md) has the scripts, the logs and the available packet captures, and [the record of the checks](PROOF_URL) has the complete output of the unit test and the container run.

<details>
<summary>Unmodified 4.3.53-1: the rule stays in the QubesDB of the net qube for 191.4 s after the wake-up</summary>

I ran `bash f1-run.sh f1-s3-stock-1 240 345 40 45 260 0` ([script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/tools/f1-run.sh)) on the host of the test system. It drives dom0, which recorded the logs in [this run folder](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/baseline-stock-labA/), and [analyze-f1.py](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/tools/analyze-f1.py) wrote the summary from the capture. Rule A is what Qube Settings writes for "Allow full access for N min": `accept` with an end time. Rule B is `accept dst4=198.51.100.78/32` with a later end time. Both sit on top of the permanent rules `accept udp 203.0.113.10:9999` and `drop` of the client. Ten times per second the client sends one UDP packet each to the allowed address, to 198.51.100.77 (allowed only by rule A) and to 198.51.100.78 (allowed by A or B), and every fifth round a TCP SYN to 198.51.100.77:80. The upstream qube captures them. dom0 records every change of its rule list (`fwlistwatch.log`), of the entries in the QubesDB of the net qube (`qdbwatch.log`) and of the nftables chain in the net qube (`nftwatch.log`). `tick.log` has the sleep that the dom0 kernel recorded. The first three lines of each summary name the run and the test system and list the packages, with internal names of the test setup, so they are left out here. Each summary is linked whole. This run lost its capture file. [pcap-check.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/baseline-stock-labA/pcap-check.txt) compares the packet count of tcpdump with the decoded log of the upstream qube.

```
events.log:
1797222758.997 04:32:39.018 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797222775.033 04:32:55.037 temporary rules added: A = accept (everything) until 1797223014, B = accept 198.51.100.78 until 1797223119; planned wake-up at 1797223059
1797222816.662 04:33:36.666 suspend requested (systemctl suspend), RTC alarm set for 1797223059
1797223061.556 04:37:41.560 dom0 reachable after resume
1797223324.640 04:42:04.735 observation end
1797223759.558 04:49:20.374 collected

tick.log:
1797222759.043 start boottime-monotonic=-0.000
1797223060.386 RESUMED slept=237.613 last_tick_before_sleep=1797222821.925 wall_step=238.461

fwlistwatch.log:
1797222759.139 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797222775.406 action=accept expire=1797223014;action=accept dst4=198.51.100.78/32 expire=1797223119;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797223061.065 action=accept dst4=198.51.100.78/32 expire=1797223119;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797223119.861 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;

qdbwatch.log:
1797222759.028 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797222774.290 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797222774.506 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797223251.825 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;

nftwatch.log:
1797222759.553 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797222774.337 ip daddr 198.51.100.78 accept|ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797222774.704 accept|ip daddr 198.51.100.78 accept|ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797223251.903 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
```

[summary.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/baseline-stock-labA/summary.txt) from its fourth line:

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

</details>

<details>
<summary>With this change: the rule leaves the QubesDB of the net qube 0.9 s after the wake-up</summary>

I ran `bash f1-run3.sh f1-s3-final 300 405 40 45 300 0` ([script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/tools/final-run/f1-run3.sh)) after the package swap in [package-swaps.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/logs/package-swaps.txt). The logs are in [this run folder](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/final-patched-labB/). The package is v4.3.53 plus this change to `qubes/api/internal.py`, as the [patch on v4.3.53](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/patch/on-v4.3.53-0001-api-internal-drop-expired-firewall-rules-on-resume.patch) and the [build log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/checks/build.log) show. On `main` the change gives that file the blob 2035df8d, in the [patch](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/patch/0001-api-internal-drop-expired-firewall-rules-on-resume.patch) of the test record and in this commit. Rule B remained usable until its end, 57 s after the wake-up. Its QubesDB entry disappeared on time, and nftables removed it 3.7 s later. The permanent rules held after the resume, as the summary shows. In the same run a halted qube with a truncated `firewall.xml` made qubesd log `Failed to expire firewall rules: Premature end of data in tag rule` ([journal line](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/final-patched-labB/journal-qubesd-firewall.txt)), and the resume went on ([states after the resume](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/final-patched-labB/states-after-resume.txt)).

```
events.log:
1797234662.827 07:51:02.837 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797234678.527 07:51:18.530 temporary rules added: A = accept (everything) until 1797234978, B = accept 198.51.100.78 until 1797235082; planned wake-up at 1797235023
1797234722.847 07:52:02.850 suspend requested (systemctl suspend), RTC alarm set for 1797235023
1797235025.962 07:57:05.966 dom0 reachable after resume
1797235326.922 08:02:06.924 observation end
1797235612.923 08:06:52.928 collected

tick.log:
1797234662.854 start boottime-monotonic=-0.000
1797235025.023 RESUMED slept=247.875 last_tick_before_sleep=1797234776.657 wall_step=248.366

fwlistwatch.log:
1797234662.983 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797234678.340 action=accept expire=1797234978;action=accept dst4=198.51.100.78/32 expire=1797235082;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797235029.390 action=accept dst4=198.51.100.78/32 expire=1797235082;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797235086.170 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;

qdbwatch.log:
1797234662.855 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797234678.024 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797234678.124 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797235025.945 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797235082.033 0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797235225.995 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;

nftwatch.log:
1797234663.677 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797234678.018 ip daddr 198.51.100.78 accept|handle 29 ip daddr 203.0.113.10 udp dport 9999 accept|handle 30 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797234678.137 accept|handle 33 ip daddr 198.51.100.78 accept|handle 34 ip daddr 203.0.113.10 udp dport 9999 accept|handle 35 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235054.629 ip daddr 198.51.100.78 accept|handle 38 ip daddr 203.0.113.10 udp dport 9999 accept|handle 39 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235085.690 ip daddr 203.0.113.10 udp dport 9999 accept|handle 42 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235235.626 ip daddr 203.0.113.10 udp dport 9999 accept|handle 45 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235344.518 ip daddr 203.0.113.10 udp dport 9999 accept|handle 48 reject with icmp admin-prohibited|reject with icmp admin-prohibited
```

[summary.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/final-patched-labB/summary.txt) from its fourth line:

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

</details>

<details>
<summary>Unmodified 4.3.53-1 installed again: the rule leaves QubesDB 187.1 s and nftables 217.0 s after the wake-up</summary>

I ran `bash f1-run3.sh f1-s3-reverted2 300 405 40 45 300 0` after the signed package was installed again, as [package-swaps.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/logs/package-swaps.txt) shows (`rpm -K` digests and signatures OK, `rpm -V` clean). The logs are in [this run folder](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/final-reverted-stock-labB/). Here the net qube applied the removal 30 s after the QubesDB change, so packets passed until 214.9 s after the wake-up.

```
events.log:
1797235884.911 08:11:24.920 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797235900.665 08:11:40.669 temporary rules added: A = accept (everything) until 1797236200, B = accept 198.51.100.78 until 1797236305; planned wake-up at 1797236245
1797235947.971 08:12:27.975 suspend requested (systemctl suspend), RTC alarm set for 1797236245
1797236247.888 08:17:27.892 dom0 reachable after resume
1797236548.761 08:22:28.764 observation end
1797237006.653 08:30:06.658 collected

tick.log:
1797235884.947 start boottime-monotonic=-0.000
1797236247.042 RESUMED slept=233.970 last_tick_before_sleep=1797236012.557 wall_step=234.486

fwlistwatch.log:
1797235885.088 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797235900.470 action=accept expire=1797236200;action=accept dst4=198.51.100.78/32 expire=1797236305;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797236247.687 action=accept dst4=198.51.100.78/32 expire=1797236305;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797236309.561 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;

qdbwatch.log:
1797235884.927 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797235900.099 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797235900.301 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797236434.109 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797236539.071 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;

nftwatch.log:
1797235885.713 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235900.093 ip daddr 198.51.100.78 accept|handle 29 ip daddr 203.0.113.10 udp dport 9999 accept|handle 30 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235900.268 accept|handle 33 ip daddr 198.51.100.78 accept|handle 34 ip daddr 203.0.113.10 udp dport 9999 accept|handle 35 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797236464.064 ip daddr 203.0.113.10 udp dport 9999 accept|handle 38 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797236558.518 ip daddr 203.0.113.10 udp dport 9999 accept|handle 41 reject with icmp admin-prohibited|reject with icmp admin-prohibited
```

[summary.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/final-reverted-stock-labB/summary.txt) from its fourth line:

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

</details>

<details>
<summary>Earlier run with a first form of the commit: rules of 40 s and 70 s end on time without a suspend</summary>

I ran `bash f1-plain.sh f1-plain-patched2 40 70` ([script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/tools/f1-plain.sh)). The logs are in [this run folder](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/plain-patched-labB/). The first form of the commit selected the qubes with a `getattr` test instead of the two `isinstance` lines. Its check for rules with an end time and its call to `vm.firewall.save()` were the same.

```
events.log:
1797226351.962 05:32:31.967 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797226367.618 05:32:47.621 temporary rules added: A = accept (everything) until 1797226407, B = accept 198.51.100.78 until 1797226437; planned wake-up at 1797226407
1797226462.653 05:34:22.657 observation end
1797226466.760 05:34:26.764 collected

tick.log:
1797226351.985 start boottime-monotonic=-0.000

fwlistwatch.log:
1797226352.133 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797226367.596 action=accept expire=1797226407;action=accept dst4=198.51.100.78/32 expire=1797226437;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797226408.588 action=accept dst4=198.51.100.78/32 expire=1797226437;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797226439.750 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;

qdbwatch.log:
1797226351.972 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797226367.160 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797226367.260 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797226407.039 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797226437.083 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;

nftwatch.log:
1797226353.502 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226367.154 ip daddr 198.51.100.78 accept|handle 29 ip daddr 203.0.113.10 udp dport 9999 accept|handle 30 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226367.307 accept|handle 33 ip daddr 198.51.100.78 accept|handle 34 ip daddr 203.0.113.10 udp dport 9999 accept|handle 35 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226407.045 ip daddr 198.51.100.78 accept|handle 38 ip daddr 203.0.113.10 udp dport 9999 accept|handle 39 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226437.066 ip daddr 203.0.113.10 udp dport 9999 accept|handle 42 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226437.121 ip daddr 203.0.113.10 udp dport 9999 accept|handle 45 reject with icmp admin-prohibited|reject with icmp admin-prohibited
```

[summary.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/plain-patched-labB/summary.txt) from its fourth line:

```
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
```

</details>

<details>
<summary>Earlier run with the unmodified package: the same rules without a suspend, for comparison</summary>

I ran `bash f1-plain.sh f1-plain-reverted 40 70`. The logs are in [this run folder](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/plain-stock-labB/).

```
events.log:
1797227579.096 05:52:59.102 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797227594.776 05:53:14.779 temporary rules added: A = accept (everything) until 1797227634, B = accept 198.51.100.78 until 1797227664; planned wake-up at 1797227634
1797227689.811 05:54:49.815 observation end
1797227693.785 05:54:53.788 collected

tick.log:
1797227579.112 start boottime-monotonic=-0.000

fwlistwatch.log:
1797227579.267 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797227594.636 action=accept expire=1797227634;action=accept dst4=198.51.100.78/32 expire=1797227664;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797227635.571 action=accept dst4=198.51.100.78/32 expire=1797227664;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797227666.427 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;

qdbwatch.log:
1797227579.116 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797227594.287 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797227594.388 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797227634.078 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797227664.054 0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797227664.157 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;

nftwatch.log:
1797227580.178 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797227594.311 ip daddr 198.51.100.78 accept|handle 29 ip daddr 203.0.113.10 udp dport 9999 accept|handle 30 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797227594.434 accept|handle 33 ip daddr 198.51.100.78 accept|handle 34 ip daddr 203.0.113.10 udp dport 9999 accept|handle 35 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797227634.046 ip daddr 198.51.100.78 accept|handle 38 ip daddr 203.0.113.10 udp dport 9999 accept|handle 39 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797227664.093 ip daddr 203.0.113.10 udp dport 9999 accept|handle 42 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797227664.143 ip daddr 203.0.113.10 udp dport 9999 accept|handle 45 reject with icmp admin-prohibited|reject with icmp admin-prohibited
```

[summary.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/plain-stock-labB/summary.txt) from its fourth line:

```
  internal.py sha256 397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308

rule A = accept (everything), temporary: stored end 1797227634
rule B = accept 198.51.100.78, temporary: stored end 1797227664
both added at 1797227594.0 (A lasts 40 s, B 70 s)
no system sleep in this run

rule A removed:
  dom0 stops listing it (qvm-firewall list)    1797227635.6 = end +1.6 s
  firewall qube QubesDB entry removed          1797227634.1 = end +0.1 s
  firewall qube nftables rule removed          1797227634.0 = end +0.0 s
rule B removed:
  dom0 stops listing it (qvm-firewall list)    1797227666.4 = end +2.4 s
  firewall qube QubesDB entry removed          1797227664.1 = end +0.1 s
  firewall qube nftables rule removed          1797227664.1 = end +0.1 s

packets from the client that reached the upstream qube (tcpdump there: 2223 packets in upstream.pcap):
  before the temporary rules were added: forbidden kinds 0, allowed flow 149
  UDP to 198.51.100.77 (allowed only by rule A)        after its rule's end:     0
  TCP SYN to 198.51.100.77:80 (allowed only by rule A) after its rule's end:     0
  UDP to 198.51.100.78 (allowed by rule A or B)        after its rule's end:     1, last one end +0.1 s
  allowed flow (UDP 203.0.113.10:9999) in the whole run: 1102
  forbidden kinds from 5 s after both temporary rules left the firewall qube's nftables to the end of the run (21 s): 0
```

</details>

<details>
<summary>Earlier run with a first form of the commit: a client with 82 rules</summary>

I ran `bash f1-run2.sh f1-s3-patched3 300 405 40 45 300 0` ([script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/tools/extra-run/f1-run2.sh)). The logs are in [this run folder](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/patched-long-rule-list-labB/). It used the same first form of the commit as the run without a suspend above. The update of this client for the still-suspended net qube is larger than the QubesDB ring, so it has to queue in dom0. Its three watcher logs list all 82 rules on every line, about 90 KB together, so they are linked and not pasted: [fwlistwatch.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/patched-long-rule-list-labB/fwlistwatch.log), [qdbwatch.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/patched-long-rule-list-labB/qdbwatch.log) and [nftwatch.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/patched-long-rule-list-labB/nftwatch.log).

```
events.log:
1797232002.356 07:06:42.364 baseline: permanent rules only (accept udp 203.0.113.10:9999, 80 more accept rules, then drop)
1797232018.103 07:06:58.105 temporary rules added: A = accept (everything) until 1797232317, B = accept 198.51.100.78 until 1797232422; planned wake-up at 1797232362
1797232067.181 07:07:47.184 suspend requested (systemctl suspend), RTC alarm set for 1797232362
1797232365.006 07:12:45.010 dom0 reachable after resume
1797232860.415 07:21:00.418 observation end
1797232866.340 07:21:06.344 collected

tick.log:
1797232002.383 start boottime-monotonic=-0.000
1797232364.050 RESUMED slept=211.742 last_tick_before_sleep=1797232151.676 wall_step=212.374
```

[summary.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/patched-long-rule-list-labB/summary.txt) from its fourth line:

```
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
```

</details>

<details>
<summary>Unit test</summary>

I ran the tests of the changed modules three times in a Fedora 41 container with [arms.sh](PROOF_BASE/scripts/arms.sh). `arm1` is the parent with only the new test added, `arm2` is this commit, and `arm3` is this commit with `qubes/api/internal.py` reverted. The output of the script, [arms.txt](PROOF_BASE/unit-arms/arms.txt), is below. [The record of these checks](PROOF_URL) has the complete log of each run.

```
base e4f81ba169bc5cd467c26ab9cf7f2970497a07af
head e5cb6ef3e45a7e2154f4f895efb78b4f13152a20 tree dbab1ff64554b1127b77c81dad792e62ac75a9d6
test files: qubes/tests/api_internal.py
non-test files: qubes/api/internal.py
arm1 tree 5a9738f413ec3a39a2eff6b895c93535407f0e4e
arm3 tree 5a9738f413ec3a39a2eff6b895c93535407f0e4e
== arm1 (4928b858e4e46e9c1d73c904ff50107e8acdaf75): ./run-tests qubes/tests/api_internal.py -q -p no:cacheprovider
TESTS exit=1
podman exit=0
1 failed, 4 passed, 1 warning in 0.31s
failed-or-error ids: 1
FAILED qubes/tests/api_internal.py::TC_00_API_Misc::test_002_suspend_post_expire_firewall_rules
1 failed, 4 passed, 1 warning in 0.31s
== arm2 (e5cb6ef3e45a7e2154f4f895efb78b4f13152a20): ./run-tests qubes/tests/api_internal.py -q -p no:cacheprovider
TESTS exit=0
podman exit=0
5 passed, 1 warning in 0.26s
failed-or-error ids: 0
5 passed, 1 warning in 0.26s
== arm3 (9d5ac9bfb80213687efc9c160de970743f13ee12): ./run-tests qubes/tests/api_internal.py -q -p no:cacheprovider
TESTS exit=1
podman exit=0
1 failed, 4 passed, 1 warning in 0.31s
failed-or-error ids: 1
FAILED qubes/tests/api_internal.py::TC_00_API_Misc::test_002_suspend_post_expire_firewall_rules
1 failed, 4 passed, 1 warning in 0.31s
```

The [test record of the live runs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/checks/build.log) also has earlier unit checks with the first form of the commit. There the test fails without the change on `main` e4f81ba1 and on the head of QubesOS/qubes-core-admin#999 (cbb0d313), and passes with it on both.

</details>

<details>
<summary>Tests and lint in a Fedora 41 container, on this commit and on its parent</summary>

I ran the commands of the CI jobs of the repository on this commit and on its parent `e4f81ba1`, an earlier commit of `main`, with [ci-run.sh](PROOF_BASE/scripts/ci-run.sh). [The record of these checks](PROOF_URL) has the complete logs, the versions and the environment of both runs.

```
QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec ./run-tests -q -p no:cacheprovider
PYTHONPATH=test-packages:/opt/qubes-core-qrexec python3 -m pylint qubes
mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
black -l80 --diff --check --extend-exclude artifacts/ qubes
```

Exit codes and last lines on this commit, from [exit-codes.txt](PROOF_BASE/tests-and-lint/this-commit/exit-codes.txt) and the logs of [the test suite](PROOF_BASE/tests-and-lint/this-commit/tests.log), [pylint](PROOF_BASE/tests-and-lint/this-commit/pylint.log), [mypy](PROOF_BASE/tests-and-lint/this-commit/mypy.log) and [black](PROOF_BASE/tests-and-lint/this-commit/black.log):

```
TESTS exit=1
PYLINT exit=0
MYPY exit=0
BLACK exit=0
podman exit=0
19 failed, 1068 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 193.10s (0:03:13)
------------------------------------
Your code has been rated at 10.00/10

Success: no issues found in 63 source files
All done! ✨ 🍰 ✨
134 files would be left unchanged.
```

On the parent, from [exit-codes.txt](PROOF_BASE/tests-and-lint/parent/exit-codes.txt) and [the log of the test suite](PROOF_BASE/tests-and-lint/parent/tests.log):

```
TESTS exit=1
PYLINT exit=0
MYPY exit=0
BLACK exit=0
podman exit=0
19 failed, 1067 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 187.41s (0:03:07)
```

The same 55 tests fail or error on both trees. Their ids are the same, byte for byte, in [the list for this commit](PROOF_BASE/tests-and-lint/this-commit/failed-ids.txt) and [the list for the parent](PROOF_BASE/tests-and-lint/parent/failed-ids.txt). Most of them are storage and pool tests that the container can't run. The four `rpc_import` tests and `test_264_kernelopts_common_gpu` passed in an earlier run of the same container image on another host. That run's [list of failing tests](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d3629c55bd653d86beedbf42004622d2e7b9cccd/proofs/QubesOS__qubes-core-admin__1000-r2/checks/ci-main/failed-ids.txt) doesn't have them, so their result depends on the host.

```
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_210_eq_files_by_attrs
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_210_eq_files_by_attrs
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_210_eq_files_by_attrs
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_100_varlibqubes_btrfs_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_101_varlibqubes_btrfs_inaccessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_102_varlibqubes_ext4_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_103_varlibqubes_ext4_inaccessible
FAILED qubes/tests/rpc_import.py::TestRpcImport::test_00_import
FAILED qubes/tests/rpc_import.py::TestRpcImport::test_01_import_with_size
FAILED qubes/tests/rpc_import.py::TestRpcImport::test_02_import_not_enough_data
FAILED qubes/tests/rpc_import.py::TestRpcImport::test_03_import_too_much_data
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_001_snapshot_volume
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_005_appvm_volumes
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_006_template_volumes
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_007_resize_running
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_012_import_data_empty
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_100_remove_stale_precache_ok
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_101_remove_stale_precache_orphan
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_110_remove_stale_precache_stale
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_111_remove_stale_precache_stale_orphan
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_120_private_snapshots_disabled
FAILED qubes/tests/vm/qubesvm.py::TC_90_QubesVM::test_264_kernelopts_common_gpu
```

</details>

<details>
<summary>Other effects and limits</summary>

This change handles only resume. It doesn't handle a clock correction while a rule is active. `SuspendPost` now loads the `firewall.xml` of halted qubes too, so qubesd logs a warning on each resume if a halted qube has a broken firewall file. The timer set before the suspend isn't cancelled: it saves the same rules once more when it fires, as every expiry already does.

</details>


Models used: finding by Claude Opus 5.5, verification by Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.

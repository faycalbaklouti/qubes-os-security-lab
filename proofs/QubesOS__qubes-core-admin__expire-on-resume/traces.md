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

runs/baseline-stock-labA/L0.log

~~~text
== 2026-12-14T04:32:29.265Z L0 <lab-host> boot_id b09c74d7-8e85-44e6-8f77-eae7f8c6831a KSM run=1 (nested lab, KSM on at L0) test=f1-s3-stock-1 TA=240 TB=345 PRE=40 GAP=45 POST=260 WA=0 load 9.05 11.97 25.20
clock: dom0 - L0 = -0.612 s; dom0 boot_id edfbd198-d217-4eb9-ade8-1965da2d0ecb
tcpdump-running
probe-running
1797222758.997 04:32:39.018 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797222775.033 04:32:55.037 temporary rules added: A = accept (everything) until 1797223014, B = accept 198.51.100.78 until 1797223119; planned wake-up at 1797223059
1797223014 1797223119 1797223059 
planned wake-up: dom0 clock 1797223059 = L0 clock 1797223059.612
1797222816.662 04:33:36.666 suspend requested (systemctl suspend), RTC alarm set for 1797223059
suspend-requested
2026-12-14T04:33:44.579Z L0: QEMU status suspended=1, 7 s after the request: {"return": {"status": "suspended", "singlestep": false, "running": false}}
2026-12-14T04:37:40.904Z L0: lab no longer suspended, 236.3 s after entering S3: {"return": {"status": "running", "singlestep": false, "running": true}}
2026-12-14T04:37:40.918Z L0: wake-up (self) seen at L0 1797223060.917 = dom0 clock 1797223060.305; suspended for 236.3 s by the L0 clock
2026-12-14T04:37:41.971Z L0: dom0 reachable again
1797223061.556 04:37:41.560 dom0 reachable after resume
1797223324.640 04:42:04.735 observation end
2026-12-14 04:44:58.049 qrexec-client[24468]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-14 04:44:58.049 qrexec-client[24468]: qrexec-client.c:408:main: qrexec connection timeout
2026-12-14 04:45:23.828 qrexec-client[24494]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-14 04:45:23.829 qrexec-client[24494]: qrexec-client.c:408:main: qrexec connection timeout
1797223759.558 04:49:20.374 collected
2026-12-14T04:50:04.468Z L0: DONE f1-s3-stock-1; files: 39
~~~

runs/baseline-stock-labA/events.log

~~~text
1797222758.997 04:32:39.018 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797222775.033 04:32:55.037 temporary rules added: A = accept (everything) until 1797223014, B = accept 198.51.100.78 until 1797223119; planned wake-up at 1797223059
1797222816.662 04:33:36.666 suspend requested (systemctl suspend), RTC alarm set for 1797223059
1797223061.556 04:37:41.560 dom0 reachable after resume
1797223324.640 04:42:04.735 observation end
1797223759.558 04:49:20.374 collected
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

runs/baseline-stock-labA/nftwatch.log

~~~text
1797222759.553 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797222774.337 ip daddr 198.51.100.78 accept|ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797222774.704 accept|ip daddr 198.51.100.78 accept|ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797223251.903 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
~~~

runs/baseline-stock-labA/pcap-check.txt

~~~text
baseline-stock-labA: the capture file could not be copied out of the upstream qube before this lab was removed (the copy made after the resume was empty). tcpdump in the qube counted 8199 packets; arrivals.log has 8199 decoded packets.
~~~

</details>

<details><summary>After: qubes-core-dom0 4.3.53-2.u27v (v4.3.53 plus the commit)</summary>

runs/patched-labB/summary.txt

~~~text
run patched-labB
  run f1-s3-patched2  2026-12-14T05:34:27Z  dom0 boot_id 70a4ff7e-f5b3-4a61-88c3-7e6adea9bcc1  lab lab-u27v on lab host: nested Qubes OS 4.3.2 in KVM, KSM on at L0
  qubes-core-dom0-4.3.53-2.u27v.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
  internal.py sha256 96805d4899938007010d9b914b1da48ac099c5be5ab67c04a054f7226326c4c6

rule A = accept (everything), temporary: stored end 1797226789
rule B = accept 198.51.100.78, temporary: stored end 1797226894
both added at 1797226489.3 (A lasts 300 s, B 405 s)
system sleep booked by dom0: last tick before sleep 1797226621.5, resumed 1797226836.1, slept 214.1 s
suspend requested at 1797226531.9; rule A had 167.5 s left when dom0 stopped; A's end is 47.1 s before the resume; B's end is 57.9 s after the resume

rule A removed:
  dom0 stops listing it (qvm-firewall list)    1797226838.1 = end +49.1 s, resume +2.0 s
  firewall qube QubesDB entry removed          1797226837.1 = end +48.1 s, resume +1.0 s
  firewall qube nftables rule removed          1797226866.7 = end +77.7 s, resume +30.6 s
rule B removed:
  dom0 stops listing it (qvm-firewall list)    1797226894.7 = end +0.7 s, resume +58.6 s
  firewall qube QubesDB entry removed          1797226894.1 = end +0.1 s, resume +58.0 s
  firewall qube nftables rule removed          1797226896.1 = end +2.1 s, resume +60.0 s

packets from the client that reached the upstream qube (tcpdump there:  packets in upstream.pcap):
  before the temporary rules were added: forbidden kinds 0, allowed flow 149
  UDP to 198.51.100.77 (allowed only by rule A)        after its rule's end:    47, last one end +74.3 s (resume +27.2 s)
                                                         of those, later than 15 s after the resume: 33; all arrivals after the resume: 47
  TCP SYN to 198.51.100.77:80 (allowed only by rule A) after its rule's end:     9, last one end +73.1 s (resume +26.0 s)
                                                         of those, later than 15 s after the resume: 6; all arrivals after the resume: 9
  UDP to 198.51.100.78 (allowed by rule A or B)        after its rule's end:     3, last one end +1.9 s (resume +59.8 s)
                                                         of those, later than 15 s after the resume: 3; all arrivals after the resume: 118
  UDP to 198.51.100.78 between the resume and B's end (must pass while B is valid): 115
  allowed flow (UDP 203.0.113.10:9999) after the resume: 931
  allowed flow (UDP 203.0.113.10:9999) in the whole run: 1782
  forbidden kinds from 5 s after both temporary rules left the firewall qube's nftables to the end of the run (237 s): 0
~~~

runs/patched-labB/L0.log

~~~text
== 2026-12-14T05:34:27.566Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590 KSM run=1 (nested lab, KSM on at L0) test=f1-s3-patched2 TA=300 TB=405 PRE=40 GAP=45 POST=300 WA=0 load 2.87 4.05 4.37
clock: dom0 - L0 = -0.199 s; dom0 boot_id 70a4ff7e-f5b3-4a61-88c3-7e6adea9bcc1
tcpdump-running
probe-running
1797226474.451 05:34:34.461 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797226490.301 05:34:50.304 temporary rules added: A = accept (everything) until 1797226789, B = accept 198.51.100.78 until 1797226894; planned wake-up at 1797226834
1797226789 1797226894 1797226834 
planned wake-up: dom0 clock 1797226834 = L0 clock 1797226834.199
1797226531.868 05:35:31.872 suspend requested (systemctl suspend), RTC alarm set for 1797226834
suspend-requested
2026-12-14T05:37:03.997Z L0: QEMU status suspended=1, 91 s after the request: {"return": {"status": "suspended", "singlestep": false, "running": false}}
2026-12-14T05:40:35.912Z L0: lab no longer suspended, 211.9 s after entering S3: {"return": {"status": "running", "singlestep": false, "running": true}}
2026-12-14T05:40:35.930Z L0: wake-up (self) seen at L0 1797226835.929 = dom0 clock 1797226835.730; suspended for 211.9 s by the L0 clock
2026-12-14T05:40:36.255Z L0: dom0 reachable again
1797226837.093 05:40:37.098 dom0 reachable after resume
1797227138.137 05:45:38.140 observation end
2026-12-14 05:45:49.661 qrexec-client[5961]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-14 05:45:49.662 qrexec-client[5961]: qrexec-client.c:408:main: qrexec connection timeout
2026-12-14 05:45:59.843 qrexec-client[5969]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-14 05:45:59.843 qrexec-client[5969]: qrexec-client.c:408:main: qrexec connection timeout
1797227262.835 05:47:42.840 collected
2026-12-14T05:47:42.801Z L0: DONE f1-s3-patched2; files: 45
~~~

runs/patched-labB/events.log

~~~text
1797226474.451 05:34:34.461 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797226490.301 05:34:50.304 temporary rules added: A = accept (everything) until 1797226789, B = accept 198.51.100.78 until 1797226894; planned wake-up at 1797226834
1797226531.868 05:35:31.872 suspend requested (systemctl suspend), RTC alarm set for 1797226834
1797226837.093 05:40:37.098 dom0 reachable after resume
1797227138.137 05:45:38.140 observation end
1797227262.835 05:47:42.840 collected
~~~

runs/patched-labB/tick.log

~~~text
1797226474.477 start boottime-monotonic=-0.000
1797226836.101 RESUMED slept=214.055 last_tick_before_sleep=1797226621.515 wall_step=214.586
~~~

runs/patched-labB/fwlistwatch.log

~~~text
1797226474.605 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797226489.996 action=accept expire=1797226789;action=accept dst4=198.51.100.78/32 expire=1797226894;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797226838.082 action=accept dst4=198.51.100.78/32 expire=1797226894;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797226894.697 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
~~~

runs/patched-labB/qdbwatch.log

~~~text
1797226474.479 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797226489.644 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797226489.845 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797226837.071 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797226894.059 0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797227003.092 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
~~~

runs/patched-labB/nftwatch.log

~~~text
1797226475.198 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226490.239 ip daddr 198.51.100.78 accept|handle 56 ip daddr 203.0.113.10 udp dport 9999 accept|handle 57 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226491.079 accept|handle 60 ip daddr 198.51.100.78 accept|handle 61 ip daddr 203.0.113.10 udp dport 9999 accept|handle 62 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226866.728 ip daddr 198.51.100.78 accept|handle 65 ip daddr 203.0.113.10 udp dport 9999 accept|handle 66 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226896.145 ip daddr 203.0.113.10 udp dport 9999 accept|handle 69 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797227019.157 ip daddr 203.0.113.10 udp dport 9999 accept|handle 72 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797227123.573 ip daddr 203.0.113.10 udp dport 9999 accept|handle 75 reject with icmp admin-prohibited|reject with icmp admin-prohibited
~~~

runs/patched-labB/pcap-check.txt

~~~text
patched-labB: upstream.pcap 275564 bytes, link type 276, 3485 packets (3485 probe packets, 0 others), sha256 d76e1ba2a52a877656668cd431ec9d97a7ae9c0e184c6e79a071b43562c85905; arrivals.log 3485 probe packets. In both records: 3485; only in the pcap: 0; only in the log: 0 (0 of them at or after the pcap's last round, sequence 1782, i.e. captured after the pcap was copied). RECORDS AGREE
~~~

</details>

<details><summary>Reverted: stock 4.3.53-1 installed again</summary>

runs/reverted-stock-labB/summary.txt

~~~text
run reverted-stock-labB
  run f1-s3-reverted  2026-12-14T05:54:54Z  dom0 boot_id 689dcd06-283b-474a-9377-59a1b5ce6134  lab lab-u27v on lab host: nested Qubes OS 4.3.2 in KVM, KSM on at L0
  qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
  internal.py sha256 397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308

rule A = accept (everything), temporary: stored end 1797228016
rule B = accept 198.51.100.78, temporary: stored end 1797228121
both added at 1797227716.2 (A lasts 300 s, B 405 s)
system sleep booked by dom0: last tick before sleep 1797227834.5, resumed 1797228062.1, slept 227.1 s
suspend requested at 1797227758.4; rule A had 181.5 s left when dom0 stopped; A's end is 46.1 s before the resume; B's end is 58.9 s after the resume
workaround (qvm-firewall --reload) at 1797228163.7 = resume +101.6 s

rule A removed:
  dom0 stops listing it (qvm-firewall list)    1797228062.5 = end +46.5 s, resume +0.4 s
  firewall qube QubesDB entry removed          1797228163.9 = end +147.9 s, resume +101.8 s
  firewall qube nftables rule removed          1797228179.1 = end +163.1 s, resume +117.0 s
rule B removed:
  dom0 stops listing it (qvm-firewall list)    1797228124.3 = end +3.3 s, resume +62.2 s
  firewall qube QubesDB entry removed          1797228163.9 = end +42.9 s, resume +101.8 s
  firewall qube nftables rule removed          1797228179.1 = end +58.1 s, resume +117.0 s

packets from the client that reached the upstream qube (tcpdump there: 3739 packets in upstream.pcap):
  before the temporary rules were added: forbidden kinds 0, allowed flow 152
  UDP to 198.51.100.77 (allowed only by rule A)        after its rule's end:   245, last one end +161.1 s (resume +115.0 s)
                                                         of those, later than 15 s after the resume: 212; all arrivals after the resume: 245
  TCP SYN to 198.51.100.77:80 (allowed only by rule A) after its rule's end:    48, last one end +159.6 s (resume +113.5 s)
                                                         of those, later than 15 s after the resume: 42; all arrivals after the resume: 48
  UDP to 198.51.100.78 (allowed by rule A or B)        after its rule's end:   122, last one end +56.7 s (resume +115.6 s)
                                                         of those, later than 15 s after the resume: 122; all arrivals after the resume: 245
  UDP to 198.51.100.78 between the resume and B's end (must pass while B is valid): 123
  allowed flow (UDP 203.0.113.10:9999) after the resume: 980
  allowed flow (UDP 203.0.113.10:9999) in the whole run: 1806
  forbidden kinds from 5 s after both temporary rules left the firewall qube's nftables to the end of the run (183 s): 0
~~~

runs/reverted-stock-labB/L0.log

~~~text
== 2026-12-14T05:54:54.945Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590 KSM run=1 (nested lab, KSM on at L0) test=f1-s3-reverted TA=300 TB=405 PRE=40 GAP=45 POST=300 WA=100 load 2.31 3.69 4.27
clock: dom0 - L0 = -0.599 s; dom0 boot_id 689dcd06-283b-474a-9377-59a1b5ce6134
tcpdump-running
probe-running
1797227701.369 05:55:01.382 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797227717.113 05:55:17.117 temporary rules added: A = accept (everything) until 1797228016, B = accept 198.51.100.78 until 1797228121; planned wake-up at 1797228061
1797228016 1797228121 1797228061 
planned wake-up: dom0 clock 1797228061 = L0 clock 1797228061.599
1797227758.413 05:55:58.416 suspend requested (systemctl suspend), RTC alarm set for 1797228061
suspend-requested
2026-12-14T05:57:16.513Z L0: QEMU status suspended=1, 77 s after the request: {"return": {"status": "suspended", "singlestep": false, "running": false}}
2026-12-14T06:01:02.688Z L0: lab no longer suspended, 226.2 s after entering S3: {"return": {"status": "running", "singlestep": false, "running": true}}
2026-12-14T06:01:02.705Z L0: wake-up (self) seen at L0 1797228062.704 = dom0 clock 1797228062.105; suspended for 226.2 s by the L0 clock
2026-12-14T06:01:03.180Z L0: dom0 reachable again
1797228062.911 06:01:02.914 dom0 reachable after resume
1797228163.703 06:02:43.706 workaround: qvm-firewall --reload e2e-u27v-c1
1797228367.278 06:06:07.281 observation end
1797228507.313 06:08:27.319 collected
2026-12-14T06:08:28.280Z L0: DONE f1-s3-reverted; files: 50
~~~

runs/reverted-stock-labB/events.log

~~~text
1797227701.369 05:55:01.382 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797227717.113 05:55:17.117 temporary rules added: A = accept (everything) until 1797228016, B = accept 198.51.100.78 until 1797228121; planned wake-up at 1797228061
1797227758.413 05:55:58.416 suspend requested (systemctl suspend), RTC alarm set for 1797228061
1797228062.911 06:01:02.914 dom0 reachable after resume
1797228163.703 06:02:43.706 workaround: qvm-firewall --reload e2e-u27v-c1
1797228367.278 06:06:07.281 observation end
1797228507.313 06:08:27.319 collected
~~~

runs/reverted-stock-labB/tick.log

~~~text
1797227701.386 start boottime-monotonic=-0.000
1797228062.090 RESUMED slept=227.058 last_tick_before_sleep=1797227834.539 wall_step=227.551
~~~

runs/reverted-stock-labB/fwlistwatch.log

~~~text
1797227701.514 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797227716.895 action=accept expire=1797228016;action=accept dst4=198.51.100.78/32 expire=1797228121;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797228062.537 action=accept dst4=198.51.100.78/32 expire=1797228121;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797228124.319 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
~~~

runs/reverted-stock-labB/qdbwatch.log

~~~text
1797227701.386 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797227716.549 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797227716.751 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797228163.930 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797228348.143 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
~~~

runs/reverted-stock-labB/nftwatch.log

~~~text
1797227701.925 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797227716.599 ip daddr 198.51.100.78 accept|handle 56 ip daddr 203.0.113.10 udp dport 9999 accept|handle 57 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797227716.842 accept|handle 60 ip daddr 198.51.100.78 accept|handle 61 ip daddr 203.0.113.10 udp dport 9999 accept|handle 62 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797228179.086 ip daddr 203.0.113.10 udp dport 9999 accept|handle 65 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797228253.820 ip daddr 203.0.113.10 udp dport 9999 accept|handle 68 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797228386.629 ip daddr 203.0.113.10 udp dport 9999 accept|handle 71 reject with icmp admin-prohibited|reject with icmp admin-prohibited
~~~

runs/reverted-stock-labB/pcap-check.txt

~~~text
reverted-stock-labB: upstream.pcap 287309 bytes, link type 276, 3628 packets (3628 probe packets, 0 others), sha256 9fad367c51a006e455324947ce3c916cc10cbab9aa1a627bc1e959c5e93c9864; arrivals.log 3817 probe packets. In both records: 3628; only in the pcap: 0; only in the log: 189 (189 of them at or after the pcap's last round, sequence 1617, i.e. captured after the pcap was copied). RECORDS AGREE
~~~

</details>

<details><summary>No suspend, patched package: temporary rules end on time</summary>

runs/plain-patched-labB/summary.txt

~~~text
run plain-patched-labB
  run f1-plain-patched2  2026-12-14T05:32:23Z  dom0 boot_id 70a4ff7e-f5b3-4a61-88c3-7e6adea9bcc1  lab lab-u27v on lab host: nested Qubes OS 4.3.2 in KVM, KSM on at L0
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

runs/plain-patched-labB/qdbwatch.log

~~~text
1797226351.972 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797226367.160 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797226367.260 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797226407.039 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797226437.083 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
~~~

</details>

<details><summary>Unit tests, real-object check and package comparison</summary>

build/build.log

~~~text
== 2026-12-14T04:50:47Z <lab-host> boot_id b09c74d7-8e85-44e6-8f77-eae7f8c6831a image localhost/track-c-8481-f41:latest 1a4cf0dcefac
origin/main e4f81ba169bc5cd467c26ab9cf7f2970497a07af; v4.3.53 16d5a7333423497c0dcfd4ced50a69e958b0743b; pr999 cbb0d31331fbda6254abc3334a99444c07b8b0e8
applied all
fix commit on main: 0160c2c9cda40ce4dba151ac37875928119976b4
faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
api/internal: drop expired firewall rules on resume

 qubes/api/internal.py       | 14 ++++++++++++++
 qubes/tests/api_internal.py | 28 ++++++++++++++++++++++++++++
 2 files changed, 42 insertions(+)
applied test
cherry-pick onto v4.3.53: clean, a168b8ccaeead997e2a1de9a06dd1adbf6ecc9c4
cherry-pick onto #999 head: clean, c2272d2b7963f96fe3a0d6b53a86611f075e90ce
applied test
--- changed lines identical on main and on v4.3.53:
IDENTICAL_HUNK
== unit arm: 1: main + only the new test (must fail)
    return func(*args, **kwds)
  File "/src/qubes/tests/api_internal.py", line 243, in test_002_suspend_post_expire_firewall_rules
    expiring_vm.firewall.save.assert_called_once_with()
    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^
  File "/usr/lib64/python3.13/unittest/mock.py", line 990, in assert_called_once_with
    raise AssertionError(msg)
AssertionError: Expected 'save' to be called once. Called 0 times.

----------------------------------------------------------------------
Ran 5 tests in 0.214s

FAILED (failures=1)
== unit arm: 2: main + fix (must pass)
/src/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
.....
----------------------------------------------------------------------
Ran 5 tests in 0.210s

OK
== unit arm: 2b: main + fix, firewall model tests
/src/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
............x.....x....................................
----------------------------------------------------------------------
Ran 55 tests in 8.874s

OK (expected failures=2)
== unit arm: 3: fix on v4.3.53 (the tree of the lab package)
/src/qubes/tests/__init__.py:512: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
....
----------------------------------------------------------------------
Ran 4 tests in 0.195s

OK
== unit arm: 4: #999 head + only the new test (must fail)
    return func(*args, **kwds)
  File "/src/qubes/tests/api_internal.py", line 243, in test_002_suspend_post_expire_firewall_rules
    expiring_vm.firewall.save.assert_called_once_with()
    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^
  File "/usr/lib64/python3.13/unittest/mock.py", line 990, in assert_called_once_with
    raise AssertionError(msg)
AssertionError: Expected 'save' to be called once. Called 0 times.

----------------------------------------------------------------------
Ran 5 tests in 0.176s

FAILED (failures=1)
== unit arm: 5: #999 head + fix (must pass)
/src/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
.....
----------------------------------------------------------------------
Ran 5 tests in 0.182s

OK
== black/pylint availability in the image
package black is not installed package python3-pylint is not installed 
== rpm build (v4.3.53 + fix)
29:Version:	4.3.53
30:Release:	2.u27v%{dist}
rpmbuild rc=0
+ RPM_EC=0
++ jobs -p
+ exit 0

RPM build warnings:
    %source_date_epoch_from_changelog is set, but %changelog has no entries to take a date from
total 1360
drwxr-xr-x 2 root root    4096 Dec 14 04:51 .
drwxr-xr-x 3 root root    4096 Dec 14 04:51 ..
-rw-r--r-- 1 root root 1383029 Dec 14 04:51 qubes-core-dom0-4.3.53-2.u27v.fc41.noarch.rpm
7431acd5a15b0188ad29de41746006567f4fad25e5de99258c9236d9d68ead71  /srv/qubes-lab/runs/EXP-U27-ver/build/rpmbuild/RPMS/noarch/qubes-core-dom0-4.3.53-2.u27v.fc41.noarch.rpm
== stock package from the Qubes repository (for the revert arm)
a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6  qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
== build end 2026-12-14T04:51:32Z
~~~

build/real-save-check.log

~~~text
== f1-main (0160c2c9)
rules added:    {'policy': 'drop', '0000': 'action=accept', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'}
after the hook: {'policy': 'drop', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'} ['firewall-changed']
pending timers (seconds from now): [-2, 596]
REAL_OBJECT_CHECK_OK
== f1-rel (a168b8cc)
rules added:    {'policy': 'drop', '0000': 'action=accept', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'}
after the hook: {'policy': 'drop', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'} ['firewall-changed']
pending timers (seconds from now): [-1, 597]
REAL_OBJECT_CHECK_OK
== f1-on-999 (c2272d2b)
rules added:    {'policy': 'drop', '0000': 'action=accept', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'}
after the hook: {'policy': 'drop', '0000': 'action=accept dst4=198.51.100.78/32', '0001': 'action=drop'} ['firewall-changed']
pending timers (seconds from now): [597]
REAL_OBJECT_CHECK_OK
~~~

build/cmp-rpm.txt

~~~text
files: stock 441, built 441
--- differing files (without .pyc):
Files qubes-core-dom0-4.3.53-1.fc41/usr/lib/python3.13/site-packages/qubes/api/internal.py and qubes-core-dom0-4.3.53-2.u27v.fc41/usr/lib/python3.13/site-packages/qubes/api/internal.py differ
Files qubes-core-dom0-4.3.53-1.fc41/usr/lib/python3.13/site-packages/qubes/tests/api_internal.py and qubes-core-dom0-4.3.53-2.u27v.fc41/usr/lib/python3.13/site-packages/qubes/tests/api_internal.py differ
Files qubes-core-dom0-4.3.53-1.fc41/usr/share/man/man1/qubesd-query.1.gz and qubes-core-dom0-4.3.53-2.u27v.fc41/usr/share/man/man1/qubesd-query.1.gz differ
--- .pyc files that differ: 250
--- diff of qubes/api/internal.py:
--- qubes-core-dom0-4.3.53-1.fc41/usr/lib/python3.13/site-packages/qubes/api/internal.py	2026-10-17 00:00:00.000000000 +0000
+++ qubes-core-dom0-4.3.53-2.u27v.fc41/usr/lib/python3.13/site-packages/qubes/api/internal.py	2026-12-14 04:50:50.000000000 +0000
@@ -364,6 +364,20 @@
         except OSError:
             previously_paused = []
 
+        # Timers that end temporary (expire=) firewall rules count only the
+        # time the system was awake. Before any qube runs again, drop the
+        # rules that expired meanwhile; saving also re-arms the timer for
+        # those still valid.
+        for vm in self.app.domains:
+            try:
+                firewall = getattr(vm, "firewall", None)
+                if firewall is not None and any(
+                    rule.expire for rule in firewall.rules
+                ):
+                    firewall.save()
+            except Exception as e:  # pylint: disable=broad-except
+                vm.log.warning("Failed to expire firewall rules: %s", str(e))
+
         coros = []
         # first resume/unpause VMs
         for vm in self.app.domains:
397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308  qubes-core-dom0-4.3.53-1.fc41/usr/lib/python3.13/site-packages/qubes/api/internal.py
96805d4899938007010d9b914b1da48ac099c5be5ab67c04a054f7226326c4c6  qubes-core-dom0-4.3.53-2.u27v.fc41/usr/lib/python3.13/site-packages/qubes/api/internal.py
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  qubes-core-dom0-4.3.53-1.fc41/usr/lib/python3.13/site-packages/qubes/firewall.py
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  qubes-core-dom0-4.3.53-2.u27v.fc41/usr/lib/python3.13/site-packages/qubes/firewall.py
SCRIPTLETS_IDENTICAL
REQUIRES_IDENTICAL
~~~

</details>

<details><summary>Package swaps (hashes, rpm -K, rpm -V)</summary>

logs/package-swaps.txt

~~~text
arm-patched-first-run.log:== 2026-12-14T05:05:01Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590: swap to patched: qubes-core-dom0-4.3.53-2.u27v.fc41.noarch.rpm sha256 7431acd5a15b0188ad29de41746006567f4fad25e5de99258c9236d9d68ead71
arm-patched-first-run.log:before: qubes-core-dom0-4.3.53-1.fc41.noarch 397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308
arm-patched-first-run.log:/root/completion-20261212/EXP-U27-ver/rpm/qubes-core-dom0-4.3.53-2.u27v.fc41.noarch.rpm: digests OK
arm-patched-first-run.log:after: qubes-core-dom0-4.3.53-2.u27v.fc41.noarch 96805d4899938007010d9b914b1da48ac099c5be5ab67c04a054f7226326c4c6
arm-patched-first-run.log:lines of the fix in internal.py: 1
arm-patched-first-run.log:rpm -V (without __pycache__ and /var/run/qubes): []
arm-reverted.log:== 2026-12-14T05:47:45Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590: swap to stock: qubes-core-dom0-4.3.53-1.fc41.noarch.rpm sha256 a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6
arm-reverted.log:before: qubes-core-dom0-4.3.53-2.u27v.fc41.noarch 96805d4899938007010d9b914b1da48ac099c5be5ab67c04a054f7226326c4c6
arm-reverted.log:/root/completion-20261212/EXP-U27-ver/rpm/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
arm-reverted.log:after: qubes-core-dom0-4.3.53-1.fc41.noarch 397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308
arm-reverted.log:lines of the fix in internal.py: 0
arm-reverted.log:rpm -V (without __pycache__ and /var/run/qubes): []
~~~

</details>


<details><summary>baseline-stock-labA</summary>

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

<details><summary>final-patched-labB</summary>

runs/final-patched-labB/summary.txt

~~~text
run final-patched-labB
  run f1-s3-final  2026-12-14T07:50:53Z  dom0 boot_id 8adbd291-5a13-4a35-8df2-e38a7d135e96  lab lab-u27v on lab host: nested Qubes OS 4.3.2 in KVM, KSM on at L0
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

runs/final-patched-labB/L0.log

~~~text
== 2026-12-14T07:50:52.905Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590 KSM run=1 (nested lab, KSM on at L0) test=f1-s3-final TA=300 TB=405 PRE=40 GAP=45 POST=300 WA=0 load 3.24 3.18 3.38
clock: dom0 - L0 = -0.100 s; dom0 boot_id 8adbd291-5a13-4a35-8df2-e38a7d135e96
Running as unit: u27v-prep-f1-s3-final.service; invocation ID: adf20a9f2ded434295898bbd8768f6c7
Finished with result: success
Main processes terminated with: code=exited, status=0/SUCCESS
Service runtime: 25.239s
CPU time consumed: 3.910s
Memory peak: 101.1M (swap: 0B)
sampler-started-in-e2e-u27v-up
sampler-started-in-e2e-u27v-fw
sampler-started-in-e2e-u27v-c1
Running as unit: u27v-snap-f1-s3-final.service; invocation ID: 4562c75ba1d64fafa4593936c78e658d
planned wake-up: dom0 clock 1797235023 = L0 clock 1797235023.100
1797234722.847 07:52:02.850 suspend requested (systemctl suspend), RTC alarm set for 1797235023
suspend-requested
2026-12-14T07:52:58.894Z L0: QEMU status suspended=1, 55 s after the request: {"return": {"status": "suspended", "singlestep": false, "running": false}}
2026-12-14T07:57:03.547Z L0: lab no longer suspended, 244.6 s after entering S3: {"return": {"status": "running", "singlestep": false, "running": true}}
2026-12-14T07:57:03.561Z L0: wake-up (self) seen at L0 1797235023.560 = dom0 clock 1797235023.460; suspended for 244.7 s by the L0 clock
2026-12-14T07:57:05.238Z L0: dom0 reachable again
1797235025.962 07:57:05.966 dom0 reachable after resume
1797235326.922 08:02:06.924 observation end
  429 /root/completion-20261212/EXP-U27-ver/runs/f1-s3-final/top-e2e-u27v-c1.log
  625 /root/completion-20261212/EXP-U27-ver/runs/f1-s3-final/top-e2e-u27v-fw.log
    0 /root/completion-20261212/EXP-U27-ver/runs/f1-s3-final/top-e2e-u27v-up.log
   80 /root/completion-20261212/EXP-U27-ver/runs/f1-s3-final/vcpu-snap.log
 1134 total
1797235612.923 08:06:52.928 collected
2026-12-14T08:06:52.972Z L0: DONE f1-s3-final; files: 50
~~~

runs/final-patched-labB/events.log

~~~text
1797234662.827 07:51:02.837 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797234678.527 07:51:18.530 temporary rules added: A = accept (everything) until 1797234978, B = accept 198.51.100.78 until 1797235082; planned wake-up at 1797235023
1797234722.847 07:52:02.850 suspend requested (systemctl suspend), RTC alarm set for 1797235023
1797235025.962 07:57:05.966 dom0 reachable after resume
1797235326.922 08:02:06.924 observation end
1797235612.923 08:06:52.928 collected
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

runs/final-patched-labB/nftwatch.log

~~~text
1797234663.677 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797234678.018 ip daddr 198.51.100.78 accept|handle 29 ip daddr 203.0.113.10 udp dport 9999 accept|handle 30 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797234678.137 accept|handle 33 ip daddr 198.51.100.78 accept|handle 34 ip daddr 203.0.113.10 udp dport 9999 accept|handle 35 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235054.629 ip daddr 198.51.100.78 accept|handle 38 ip daddr 203.0.113.10 udp dport 9999 accept|handle 39 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235085.690 ip daddr 203.0.113.10 udp dport 9999 accept|handle 42 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235235.626 ip daddr 203.0.113.10 udp dport 9999 accept|handle 45 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235344.518 ip daddr 203.0.113.10 udp dport 9999 accept|handle 48 reject with icmp admin-prohibited|reject with icmp admin-prohibited
~~~

runs/final-patched-labB/pcap-check.txt

~~~text
final-patched-labB: upstream.pcap 275167 bytes, link type 276, 3481 packets (3481 probe packets, 0 others), sha256 8ea67ee2711d03c644b4762913f18dc558439fdcd54aaa08ea138f7e431b5269; arrivals.log 3521 probe packets. In both records: 3481; only in the pcap: 0; only in the log: 40 (40 of them at or after the pcap's last round, sequence 1861, i.e. captured after the pcap was copied). RECORDS AGREE
~~~

runs/final-patched-labB/cgroups.txt

~~~text
cgroup of each dom0 process of this test, 07:51:21:
  4950 /system.slice/u27v-prep-f1-s3-final.service sh -c qvm-run -p -u root e2e-u27v-up 'exec python3 -u /home/user/u27v/sniff.py' 2>> /root/
  4953 /system.slice/u27v-prep-f1-s3-final.service /usr/bin/python3 /usr/bin/qvm-run -p -u root e2e-u27v-up exec python3 -u /home/user/u27v/s
  4954 /system.slice/u27v-prep-f1-s3-final.service python3 -u /root/completion-20261212/EXP-U27-ver/tools/stamp.py 
  4956 /system.slice/u27v-prep-f1-s3-final.service /usr/lib/qubes/qrexec-client -d e2e-u27v-up -p exec python3 -u /home/user/u27v/sniff.py; e
 DEFAULT:QUBESRPC qubes.VMRootShell+ dom0 
  4967 /system.slice/u27v-prep-f1-s3-final.service python3 -u /root/completion-20261212/EXP-U27-ver/tools/qdbwatch.py e2e-u27v-fw 10.137.0.26
  4969 /system.slice/u27v-prep-f1-s3-final.service bash /root/completion-20261212/EXP-U27-ver/tools/fwlistwatch.sh e2e-u27v-c1 /root/completi
  4973 /system.slice/u27v-prep-f1-s3-final.service python3 -u /root/completion-20261212/EXP-U27-ver/tools/tick.py /root/completion-20261212/E
  4976 /system.slice/u27v-prep-f1-s3-final.service sh -c qvm-run -p -u root e2e-u27v-fw 'exec python3 -u /home/user/u27v/nftwatch.py qbs-10-1
  4984 /system.slice/u27v-prep-f1-s3-final.service /usr/bin/python3 /usr/bin/qvm-run -p -u root e2e-u27v-fw exec python3 -u /home/user/u27v/n
  4985 /system.slice/u27v-prep-f1-s3-final.service python3 -u /root/completion-20261212/EXP-U27-ver/tools/stamp.py 
  4987 /system.slice/u27v-prep-f1-s3-final.service /usr/lib/qubes/qrexec-client -d e2e-u27v-fw -p exec python3 -u /home/user/u27v/nftwatch.py
 DEFAULT:QUBESRPC qubes.VMRootShell+ dom0 
~~~

</details>

<details><summary>final-reverted-stock-labB</summary>

runs/final-reverted-stock-labB/summary.txt

~~~text
run final-reverted-stock-labB
  run f1-s3-reverted2  2026-12-14T08:11:15Z  dom0 boot_id 325a232c-57b7-4969-a250-57686292a784  lab lab-u27v on lab host: nested Qubes OS 4.3.2 in KVM, KSM on at L0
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

runs/final-reverted-stock-labB/L0.log

~~~text
== 2026-12-14T08:11:15.080Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590 KSM run=1 (nested lab, KSM on at L0) test=f1-s3-reverted2 TA=300 TB=405 PRE=40 GAP=45 POST=300 WA=0 load 3.12 4.80 4.68
clock: dom0 - L0 = 0.058 s; dom0 boot_id 325a232c-57b7-4969-a250-57686292a784
Running as unit: u27v-prep-f1-s3-reverted2.service; invocation ID: ac4ba15474564307a404e0b847cfd06d
Finished with result: success
Main processes terminated with: code=exited, status=0/SUCCESS
Service runtime: 25.083s
CPU time consumed: 3.905s
Memory peak: 101.8M (swap: 0B)
sampler-started-in-e2e-u27v-up
sampler-started-in-e2e-u27v-fw
sampler-started-in-e2e-u27v-c1
Running as unit: u27v-snap-f1-s3-reverted2.service; invocation ID: c90db09a1cc047ad8b0ca4191616606d
planned wake-up: dom0 clock 1797236245 = L0 clock 1797236244.942
1797235947.971 08:12:27.975 suspend requested (systemctl suspend), RTC alarm set for 1797236245
suspend-requested
2026-12-14T08:13:34.121Z L0: QEMU status suspended=1, 66 s after the request: {"return": {"status": "suspended", "singlestep": false, "running": false}}
2026-12-14T08:17:26.458Z L0: lab no longer suspended, 232.3 s after entering S3: {"return": {"status": "running", "singlestep": false, "running": true}}
2026-12-14T08:17:26.474Z L0: wake-up (self) seen at L0 1797236246.473 = dom0 clock 1797236246.531; suspended for 232.4 s by the L0 clock
2026-12-14T08:17:27.203Z L0: dom0 reachable again
1797236247.888 08:17:27.892 dom0 reachable after resume
1797236548.761 08:22:28.764 observation end
    0 /root/completion-20261212/EXP-U27-ver/runs/f1-s3-reverted2/top-e2e-u27v-c1.log
    0 /root/completion-20261212/EXP-U27-ver/runs/f1-s3-reverted2/top-e2e-u27v-fw.log
    0 /root/completion-20261212/EXP-U27-ver/runs/f1-s3-reverted2/top-e2e-u27v-up.log
   82 /root/completion-20261212/EXP-U27-ver/runs/f1-s3-reverted2/vcpu-snap.log
   82 total
1797237006.653 08:30:06.658 collected
2026-12-14T08:30:06.679Z L0: DONE f1-s3-reverted2; files: 50
~~~

runs/final-reverted-stock-labB/events.log

~~~text
1797235884.911 08:11:24.920 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797235900.665 08:11:40.669 temporary rules added: A = accept (everything) until 1797236200, B = accept 198.51.100.78 until 1797236305; planned wake-up at 1797236245
1797235947.971 08:12:27.975 suspend requested (systemctl suspend), RTC alarm set for 1797236245
1797236247.888 08:17:27.892 dom0 reachable after resume
1797236548.761 08:22:28.764 observation end
1797237006.653 08:30:06.658 collected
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

runs/final-reverted-stock-labB/nftwatch.log

~~~text
1797235885.713 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235900.093 ip daddr 198.51.100.78 accept|handle 29 ip daddr 203.0.113.10 udp dport 9999 accept|handle 30 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235900.268 accept|handle 33 ip daddr 198.51.100.78 accept|handle 34 ip daddr 203.0.113.10 udp dport 9999 accept|handle 35 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797236464.064 ip daddr 203.0.113.10 udp dport 9999 accept|handle 38 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797236558.518 ip daddr 203.0.113.10 udp dport 9999 accept|handle 41 reject with icmp admin-prohibited|reject with icmp admin-prohibited
~~~

runs/final-reverted-stock-labB/pcap-check.txt

~~~text
final-reverted-stock-labB: upstream.pcap 353249 bytes, link type 276, 4453 packets (4453 probe packets, 0 others), sha256 c2c46abf301b327c99ce8ba2975ec7e92a412cdbd7bcdd82addc14f1d37baa99; arrivals.log 4582 probe packets. In both records: 4453; only in the pcap: 0; only in the log: 129 (129 of them at or after the pcap's last round, sequence 1995, i.e. captured after the pcap was copied). RECORDS A
~~~

runs/final-reverted-stock-labB/cgroups.txt

~~~text
cgroup of each dom0 process of this test, 08:11:46:
  4866 /system.slice/u27v-prep-f1-s3-reverted2.service sh -c qvm-run -p -u root e2e-u27v-up 'exec python3 -u /home/user/u27v/sniff.py' 2>> /root/
  4869 /system.slice/u27v-prep-f1-s3-reverted2.service /usr/bin/python3 /usr/bin/qvm-run -p -u root e2e-u27v-up exec python3 -u /home/user/u27v/s
  4870 /system.slice/u27v-prep-f1-s3-reverted2.service python3 -u /root/completion-20261212/EXP-U27-ver/tools/stamp.py 
  4872 /system.slice/u27v-prep-f1-s3-reverted2.service /usr/lib/qubes/qrexec-client -d e2e-u27v-up -p exec python3 -u /home/user/u27v/sniff.py; e
 DEFAULT:QUBESRPC qubes.VMRootShell+ dom0 
  4886 /system.slice/u27v-prep-f1-s3-reverted2.service python3 -u /root/completion-20261212/EXP-U27-ver/tools/qdbwatch.py e2e-u27v-fw 10.137.0.26
  4888 /system.slice/u27v-prep-f1-s3-reverted2.service bash /root/completion-20261212/EXP-U27-ver/tools/fwlistwatch.sh e2e-u27v-c1 /root/completi
  4890 /system.slice/u27v-prep-f1-s3-reverted2.service python3 -u /root/completion-20261212/EXP-U27-ver/tools/tick.py /root/completion-20261212/E
  4892 /system.slice/u27v-prep-f1-s3-reverted2.service sh -c qvm-run -p -u root e2e-u27v-fw 'exec python3 -u /home/user/u27v/nftwatch.py qbs-10-1
  4900 /system.slice/u27v-prep-f1-s3-reverted2.service /usr/bin/python3 /usr/bin/qvm-run -p -u root e2e-u27v-fw exec python3 -u /home/user/u27v/n
  4901 /system.slice/u27v-prep-f1-s3-reverted2.service python3 -u /root/completion-20261212/EXP-U27-ver/tools/stamp.py 
  4903 /system.slice/u27v-prep-f1-s3-reverted2.service /usr/lib/qubes/qrexec-client -d e2e-u27v-fw -p exec python3 -u /home/user/u27v/nftwatch.py
 DEFAULT:QUBESRPC qubes.VMRootShell+ dom0 
~~~

</details>

<details><summary>patched-first-run-labB</summary>

runs/patched-first-run-labB/summary.txt

~~~text
run patched-first-run-labB
  run f1-s3-patched  2026-12-14T05:11:53Z  dom0 boot_id eac90a10-29d9-4b02-acf3-114871acd482  lab lab-u27v on lab host: nested Qubes OS 4.3.2 in KVM, KSM on at L0
  qubes-core-dom0-4.3.53-2.u27v.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
  internal.py sha256 96805d4899938007010d9b914b1da48ac099c5be5ab67c04a054f7226326c4c6

rule A = accept (everything), temporary: stored end 1797225382
rule B = accept 198.51.100.78, temporary: stored end 1797225487
both added at 1797225142.2 (A lasts 240 s, B 345 s)
system sleep booked by dom0: last tick before sleep 1797225296.2, resumed 1797225429.2, slept 132.5 s
suspend requested at 1797225185.7; rule A had 85.8 s left when dom0 stopped; A's end is 47.2 s before the resume; B's end is 57.8 s after the resume

rule A removed:
  dom0 stops listing it (qvm-firewall list)    1797225429.8 = end +47.8 s, resume +0.5 s
  firewall qube QubesDB entry removed          1797225430.0 = end +48.0 s, resume +0.8 s
  firewall qube nftables rule removed          1797225468.5 = end +86.5 s, resume +39.3 s
rule B removed:
  dom0 stops listing it (qvm-firewall list)    1797225488.0 = end +1.0 s, resume +58.7 s
  firewall qube QubesDB entry removed          1797225487.2 = end +0.2 s, resume +58.0 s
  firewall qube nftables rule removed          1797225507.2 = end +20.2 s, resume +77.9 s

packets from the client that reached the upstream qube (tcpdump there: tcpdump: listening on any, link-type LINUX_SLL2 (Linux cooked v2), snapshot length 262144 bytes packets in upstream.pcap):
  before the temporary rules were added: forbidden kinds 0, allowed flow 97
  UDP to 198.51.100.77 (allowed only by rule A)        after its rule's end:    52, last one end +78.1 s (resume +30.9 s)
                                                         of those, later than 15 s after the resume: 27; all arrivals after the resume: 52
  TCP SYN to 198.51.100.77:80 (allowed only by rule A) after its rule's end:    11, last one end +77.9 s (resume +30.7 s)
                                                         of those, later than 15 s after the resume: 6; all arrivals after the resume: 11
  UDP to 198.51.100.78 (allowed by rule A or B)        after its rule's end:    26, last one end +12.0 s (resume +69.8 s)
                                                         of those, later than 15 s after the resume: 26; all arrivals after the resume: 125
  UDP to 198.51.100.78 between the resume and B's end (must pass while B is valid): 99
  allowed flow (UDP 203.0.113.10:9999) after the resume: 1026
  allowed flow (UDP 203.0.113.10:9999) in the whole run: 1650
  forbidden kinds from 5 s after both temporary rules left the firewall qube's nftables to the end of the run (179 s): 0
~~~

runs/patched-first-run-labB/L0.log

~~~text
== 2026-12-14T05:11:53.203Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590 KSM run=1 (nested lab, KSM on at L0) test=f1-s3-patched TA=240 TB=345 PRE=40 GAP=45 POST=260 WA=0 load 5.22 4.11 2.94
clock: dom0 - L0 = -0.648 s; dom0 boot_id eac90a10-29d9-4b02-acf3-114871acd482
tcpdump-running
probe-running
1797225127.122 05:12:07.128 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797225143.857 05:12:23.862 temporary rules added: A = accept (everything) until 1797225382, B = accept 198.51.100.78 until 1797225487; planned wake-up at 1797225427
1797225382 1797225487 1797225427 
planned wake-up: dom0 clock 1797225427 = L0 clock 1797225427.648
1797225185.720 05:13:05.724 suspend requested (systemctl suspend), RTC alarm set for 1797225427
suspend-requested
2026-12-14T05:14:59.134Z L0: QEMU status suspended=1, 113 s after the request: {"return": {"status": "suspended", "singlestep": false, "running": false}}
2026-12-14T05:17:09.563Z L0: lab no longer suspended, 130.4 s after entering S3: {"return": {"status": "running", "singlestep": false, "running": true}}
2026-12-14T05:17:09.582Z L0: wake-up (self) seen at L0 1797225429.580 = dom0 clock 1797225428.932; suspended for 130.4 s by the L0 clock
2026-12-14T05:17:10.226Z L0: dom0 reachable again
1797225430.134 05:17:10.139 dom0 reachable after resume
1797225691.330 05:21:31.332 observation end
2026-12-14 05:26:10.622 qrexec-client[17118]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-14 05:26:10.622 qrexec-client[17118]: qrexec-client.c:408:main: qrexec connection timeout
2026-12-14 05:26:20.804 qrexec-client[17121]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-14 05:26:20.804 qrexec-client[17121]: qrexec-client.c:408:main: qrexec connection timeout
2026-12-14 05:27:00.984 qrexec-client[17169]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-14 05:27:00.984 qrexec-client[17169]: qrexec-client.c:408:main: qrexec connection timeout
1797226021.039 05:27:01.043 collected
2026-12-14T05:27:01.880Z L0: DONE f1-s3-patched; files: 45
~~~

runs/patched-first-run-labB/events.log

~~~text
1797225127.122 05:12:07.128 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797225143.857 05:12:23.862 temporary rules added: A = accept (everything) until 1797225382, B = accept 198.51.100.78 until 1797225487; planned wake-up at 1797225427
1797225185.720 05:13:05.724 suspend requested (systemctl suspend), RTC alarm set for 1797225427
1797225430.134 05:17:10.139 dom0 reachable after resume
1797225691.330 05:21:31.332 observation end
1797226021.039 05:27:01.043 collected
~~~

runs/patched-first-run-labB/tick.log

~~~text
1797225127.141 start boottime-monotonic=-0.000
1797225429.221 RESUMED slept=132.549 last_tick_before_sleep=1797225296.226 wall_step=132.995
~~~

runs/patched-first-run-labB/fwlistwatch.log

~~~text
1797225127.311 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797225143.286 action=accept expire=1797225382;action=accept dst4=198.51.100.78/32 expire=1797225487;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797225429.771 action=accept dst4=198.51.100.78/32 expire=1797225487;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797225487.960 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
~~~

runs/patched-first-run-labB/qdbwatch.log

~~~text
1797225127.131 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797225142.534 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797225142.823 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797225430.012 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797225487.225 0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797225514.643 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
~~~

runs/patched-first-run-labB/nftwatch.log

~~~text
1797225135.158 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797225149.056 ip daddr 198.51.100.78 accept|ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797225150.893 accept|ip daddr 198.51.100.78 accept|ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797225468.540 ip daddr 198.51.100.78 accept|ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797225507.155 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
~~~

runs/patched-first-run-labB/pcap-check.txt

~~~text
patched-first-run-labB: upstream.pcap 234871 bytes, link type 276, 3009 packets (2965 probe packets, 44 others), sha256 bd1800acd91da61dc8232c8bae66b51cdf1a1ce26d9ea3d5835fe4d81148c0e7; arrivals.log 2965 probe packets. In both records: 2965; only in the pcap: 0; only in the log: 0 (0 of them at or after the pcap's last round, sequence 1650, i.e. captured after the pcap was copied). RECORDS AGREE
~~~

</details>

<details><summary>patched-labB</summary>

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

<details><summary>patched-long-rule-list-labB</summary>

runs/patched-long-rule-list-labB/summary.txt

~~~text
run patched-long-rule-list-labB
  run f1-s3-patched3  2026-12-14T07:06:33Z  dom0 boot_id e12585a5-564f-426f-9b00-7edbcc99b836  lab lab-u27v on lab host: nested Qubes OS 4.3.2 in KVM, KSM on at L0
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

runs/patched-long-rule-list-labB/L0.log

~~~text
== 2026-12-14T07:06:32.767Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590 KSM run=1 (nested lab, KSM on at L0) test=f1-s3-patched3 TA=300 TB=405 PRE=40 GAP=45 POST=300 WA=0 load 3.08 3.08 3.48
clock: dom0 - L0 = -0.156 s; dom0 boot_id e12585a5-564f-426f-9b00-7edbcc99b836
tcpdump-running
probe-running
1797232002.356 07:06:42.364 baseline: permanent rules only (accept udp 203.0.113.10:9999, 80 more accept rules, then drop)
1797232018.103 07:06:58.105 temporary rules added: A = accept (everything) until 1797232317, B = accept 198.51.100.78 until 1797232422; planned wake-up at 1797232362
1797232317 1797232422 1797232362 
planned wake-up: dom0 clock 1797232362 = L0 clock 1797232362.156
1797232067.181 07:07:47.184 suspend requested (systemctl suspend), RTC alarm set for 1797232362
suspend-requested
2026-12-14T07:09:13.476Z L0: QEMU status suspended=1, 86 s after the request: {"return": {"status": "suspended", "singlestep": false, "running": false}}
2026-12-14T07:12:43.396Z L0: lab no longer suspended, 209.9 s after entering S3: {"return": {"status": "running", "singlestep": false, "running": true}}
2026-12-14T07:12:43.414Z L0: wake-up (self) seen at L0 1797232363.413 = dom0 clock 1797232363.257; suspended for 209.9 s by the L0 clock
2026-12-14T07:12:44.300Z L0: dom0 reachable again
1797232365.006 07:12:45.010 dom0 reachable after resume
1797232860.415 07:21:00.418 observation end
1797232866.340 07:21:06.344 collected
2026-12-14T07:21:06.355Z L0: DONE f1-s3-patched3; files: 50
~~~

runs/patched-long-rule-list-labB/events.log

~~~text
1797232002.356 07:06:42.364 baseline: permanent rules only (accept udp 203.0.113.10:9999, 80 more accept rules, then drop)
1797232018.103 07:06:58.105 temporary rules added: A = accept (everything) until 1797232317, B = accept 198.51.100.78 until 1797232422; planned wake-up at 1797232362
1797232067.181 07:07:47.184 suspend requested (systemctl suspend), RTC alarm set for 1797232362
1797232365.006 07:12:45.010 dom0 reachable after resume
1797232860.415 07:21:00.418 observation end
1797232866.340 07:21:06.344 collected
~~~

runs/patched-long-rule-list-labB/tick.log

~~~text
1797232002.383 start boottime-monotonic=-0.000
1797232364.050 RESUMED slept=211.742 last_tick_before_sleep=1797232151.676 wall_step=212.374
~~~

runs/patched-long-rule-list-labB/fwlistwatch.log

~~~text
1797232002.536 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=accept proto=tcp dst4=192.0.2.1/32 dstports=443-443;action=accept proto=tcp dst4=192.0.2.2/32 dstports=443-443;action=accept proto=tcp dst4=192.0.2.3/32 dstports=443-443;action=accept proto=tcp dst4=192.0.2.4/32 dstports=443-443;action=accept proto=tcp dst4=192.0.2.5/32 dstports=443-443;action=accept proto=tcp ds
1797232017.928 action=accept expire=1797232317;action=accept dst4=198.51.100.78/32 expire=1797232422;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=accept proto=tcp dst4=192.0.2.1/32 dstports=443-443;action=accept proto=tcp dst4=192.0.2.2/32 dstports=443-443;action=accept proto=tcp dst4=192.0.2.3/32 dstports=443-443;action=accept proto=tcp dst4=192.0.2.4/32 dstports=443-443
1797232365.692 action=accept dst4=198.51.100.78/32 expire=1797232422;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=accept proto=tcp dst4=192.0.2.1/32 dstports=443-443;action=accept proto=tcp dst4=192.0.2.2/32 dstports=443-443;action=accept proto=tcp dst4=192.0.2.3/32 dstports=443-443;action=accept proto=tcp dst4=192.0.2.4/32 dstports=443-443;action=accept proto=tcp dst4=19
1797232422.657 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=accept proto=tcp dst4=192.0.2.1/32 dstports=443-443;action=accept proto=tcp dst4=192.0.2.2/32 dstports=443-443;action=accept proto=tcp dst4=192.0.2.3/32 dstports=443-443;action=accept proto=tcp dst4=192.0.2.4/32 dstports=443-443;action=accept proto=tcp dst4=192.0.2.5/32 dstports=443-443;action=accept proto=tcp ds
~~~

runs/patched-long-rule-list-labB/qdbwatch.log

~~~text
1797232002.388 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=accept dst4=192.0.2.1/32 proto=tcp dstports=443-443;0002 = action=accept dst4=192.0.2.2/32 proto=tcp dstports=443-443;0003 = action=accept dst4=192.0.2.3/32 proto=tcp dstports=443-443;0004 = action=accept dst4=192.0.2.4/32 proto=tcp dstports=443-443;0005 = action=accept dst4=192.0.2.5/32 proto=tcp d
1797232017.532 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=accept dst4=192.0.2.1/32 proto=tcp dstports=443-443;0003 = action=accept dst4=192.0.2.2/32 proto=tcp dstports=443-443;0004 = action=accept dst4=192.0.2.3/32 proto=tcp dstports=443-443;0005 = action=accept dst4=192.0.2.4/32 proto=tcp dstports=443-443;0006 = 
1797232017.734 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=accept dst4=192.0.2.1/32 proto=tcp dstports=443-443;0004 = action=accept dst4=192.0.2.2/32 proto=tcp dstports=443-443;0005 = action=accept dst4=192.0.2.3/32 proto=tcp dstports=443-443;0006 = action=accept dst4=192.0.2.4/32 proto=tcp dst
1797232364.936 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=accept dst4=192.0.2.1/32 proto=tcp dstports=443-443;0004 = action=accept dst4=192.0.2.2/32 proto=tcp dstports=443-443;0005 = action=accept dst4=192.0.2.3/32 proto=tcp dstports=443-443;0006 = action=accept dst4=192.0.2.4/32 proto=tcp dstports=443-443;0007 = 
1797232422.081 0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=accept dst4=192.0.2.1/32 proto=tcp dstports=443-443;0003 = action=accept dst4=192.0.2.2/32 proto=tcp dstports=443-443;0004 = action=accept dst4=192.0.2.3/32 proto=tcp dstports=443-443;0005 = action=accept dst4=192.0.2.4/32 proto=tcp dstports=443-443;0006 = action=accept dst4=192.0.2.5/32 proto=tcp d
1797232528.875 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=accept dst4=192.0.2.1/32 proto=tcp dstports=443-443;0002 = action=accept dst4=192.0.2.2/32 proto=tcp dstports=443-443;0003 = action=accept dst4=192.0.2.3/32 proto=tcp dstports=443-443;0004 = action=accept dst4=192.0.2.4/32 proto=tcp dstports=443-443;0005 = action=accept dst4=192.0.2.5/32 proto=tcp d
1797232633.840 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=accept dst4=192.0.2.1/32 proto=tcp dstports=443-443;0002 = action=accept dst4=192.0.2.2/32 proto=tcp dstports=443-443;0003 = action=accept dst4=192.0.2.3/32 proto=tcp dstports=443-443;0004 = action=accept dst4=192.0.2.4/32 proto=tcp dstports=443-443;0005 = action=accept dst4=192.0.2.5/32 proto=tcp d
1797232633.942 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=accept dst4=192.0.2.1/32 proto=tcp dstports=443-443;0002 = action=accept dst4=192.0.2.2/32 proto=tcp dstports=443-443;0003 = action=accept dst4=192.0.2.3/32 proto=tcp dstports=443-443;0004 = action=accept dst4=192.0.2.4/32 proto=tcp dstports=443-443;0005 = action=accept dst4=192.0.2.5/32 proto=tcp d
~~~

runs/patched-long-rule-list-labB/nftwatch.log

~~~text
1797232003.503 ip daddr 203.0.113.10 udp dport 9999 accept|ip daddr 192.0.2.1 tcp dport 443 accept|ip daddr 192.0.2.2 tcp dport 443 accept|ip daddr 192.0.2.3 tcp dport 443 accept|ip daddr 192.0.2.4 tcp dport 443 accept|ip daddr 192.0.2.5 tcp dport 443 accept|ip daddr 192.0.2.6 tcp dport 443 accept|ip daddr 192.0.2.7 tcp dport 443 accept|ip daddr 192.0.2.8 tcp dport 443 accept|ip daddr 192.0.2.9 tc
1797232018.267 accept|handle 104 ip daddr 198.51.100.78 accept|handle 105 ip daddr 203.0.113.10 udp dport 9999 accept|handle 106 ip daddr 192.0.2.1 tcp dport 443 accept|handle 107 ip daddr 192.0.2.2 tcp dport 443 accept|handle 108 ip daddr 192.0.2.3 tcp dport 443 accept|handle 109 ip daddr 192.0.2.4 tcp dport 443 accept|handle 110 ip daddr 192.0.2.5 tcp dport 443 accept|handle 111 ip daddr 192.0.2
1797232018.307 accept|handle 189 ip daddr 198.51.100.78 accept|handle 190 ip daddr 203.0.113.10 udp dport 9999 accept|handle 191 ip daddr 192.0.2.1 tcp dport 443 accept|handle 192 ip daddr 192.0.2.2 tcp dport 443 accept|handle 193 ip daddr 192.0.2.3 tcp dport 443 accept|handle 194 ip daddr 192.0.2.4 tcp dport 443 accept|handle 195 ip daddr 192.0.2.5 tcp dport 443 accept|handle 196 ip daddr 192.0.2
1797232388.554 ip daddr 198.51.100.78 accept|handle 274 ip daddr 203.0.113.10 udp dport 9999 accept|handle 275 ip daddr 192.0.2.1 tcp dport 443 accept|handle 276 ip daddr 192.0.2.2 tcp dport 443 accept|handle 277 ip daddr 192.0.2.3 tcp dport 443 accept|handle 278 ip daddr 192.0.2.4 tcp dport 443 accept|handle 279 ip daddr 192.0.2.5 tcp dport 443 accept|handle 280 ip daddr 192.0.2.6 tcp dport 443 a
1797232435.495 ip daddr 203.0.113.10 udp dport 9999 accept|handle 358 ip daddr 192.0.2.1 tcp dport 443 accept|handle 359 ip daddr 192.0.2.2 tcp dport 443 accept|handle 360 ip daddr 192.0.2.3 tcp dport 443 accept|handle 361 ip daddr 192.0.2.4 tcp dport 443 accept|handle 362 ip daddr 192.0.2.5 tcp dport 443 accept|handle 363 ip daddr 192.0.2.6 tcp dport 443 accept|handle 364 ip daddr 192.0.2.7 tcp d
1797232537.279 ip daddr 203.0.113.10 udp dport 9999 accept|handle 441 ip daddr 192.0.2.1 tcp dport 443 accept|handle 442 ip daddr 192.0.2.2 tcp dport 443 accept|handle 443 ip daddr 192.0.2.3 tcp dport 443 accept|handle 444 ip daddr 192.0.2.4 tcp dport 443 accept|handle 445 ip daddr 192.0.2.5 tcp dport 443 accept|handle 446 ip daddr 192.0.2.6 tcp dport 443 accept|handle 447 ip daddr 192.0.2.7 tcp d
1797232656.360 ip daddr 203.0.113.10 udp dport 9999 accept|handle 524 ip daddr 192.0.2.1 tcp dport 443 accept|handle 525 ip daddr 192.0.2.2 tcp dport 443 accept|handle 526 ip daddr 192.0.2.3 tcp dport 443 accept|handle 527 ip daddr 192.0.2.4 tcp dport 443 accept|handle 528 ip daddr 192.0.2.5 tcp dport 443 accept|handle 529 ip daddr 192.0.2.6 tcp dport 443 accept|handle 530 ip daddr 192.0.2.7 tcp d
~~~

runs/patched-long-rule-list-labB/pcap-check.txt

~~~text
patched-long-rule-list-labB: upstream.pcap 358495 bytes, link type 276, 4533 packets (4533 probe packets, 0 others), sha256 480878521f51e2219d9744a529e796014a178bb4f9afd16c4fd321131fd3570c; arrivals.log 4560 probe packets. In both records: 4533; only in the pcap: 0; only in the log: 27 (27 of them at or after the pcap's last round, sequence 2678, i.e. captured after the pcap was copied). RECORDS A
~~~

runs/patched-long-rule-list-labB/big-rules.txt

~~~text
rules saved: 82
QubesDB entries for the client: 83 lines, 5455 bytes of text (each entry also carries a 72-byte header on the vchan)
~~~

runs/patched-long-rule-list-labB/diag-before-suspend.txt

~~~text
--- 1797232018.131 07:06:58.134 before-suspend
dom0 cpus online: 0-3; xl info: nr_cpus : 4;cores_per_socket : 4;threads_per_core : 1;free_memory : 5658;
dom0 clocksource: tsc; load 0.40 0.20 0.08
Name                                ID  VCPU   CPU State   Time(s) Affinity (Hard / Soft)
Domain-0                             0     0    0   -b-      62.4  all / all
Domain-0                             0     1    3   -b-      17.2  all / all
Domain-0                             0     2    3   r--      18.5  all / all
Domain-0                             0     3    1   -b-      18.4  all / all
e2e-u27v-up                          1     0    0   -b-      42.2  all / all
e2e-u27v-up                          1     1    3   -b-      23.9  all / all
e2e-u27v-fw                          2     0    3   r--      38.5  all / all
e2e-u27v-fw                          2     1    1   r--      20.6  all / all
e2e-u27v-c1                          3     0    1   -b-      39.4  all / all
e2e-u27v-c1                          3     1    0   -b-      20.3  all / all
dom0: 20 x sleep(0.1) took 2.00 s; busy loop took 0.04 s
e2e-u27v-c1: tsc 0-1 0.65 0.25 0.09 20 x sleep(0.1) took 2.02 s; busy loop took 0.08 s 
e2e-u27v-fw: tsc 0-1 0.40 0.24 0.09 20 x sleep(0.1) took 2.03 s; busy loop took 0.04 s 
(XEN) HVM d3v0 save: CPU_MSR
(XEN) HVM d3v1 save: CPU_MSR
(XEN) HVM restore d3: MTRR 0
(XEN) HVM restore d3: MTRR 1
(XEN) HVM restore d3: CPU 0
(XEN) d3v0: upcall vector f3
~~~

runs/patched-long-rule-list-labB/diag-after-resume.txt

~~~text
--- 1797232365.879 07:12:45.885 after-resume
dom0 cpus online: 0-3; xl info: nr_cpus : 4;cores_per_socket : 4;threads_per_core : 1;free_memory : 5658;
dom0 clocksource: tsc; load 0.50 0.22 0.10
Name                                ID  VCPU   CPU State   Time(s) Affinity (Hard / Soft)
Domain-0                             0     0    0   rb-      70.3  all / all
Domain-0                             0     1    0   ---      24.6  all / all
Domain-0                             0     2    3   -b-      25.9  all / all
Domain-0                             0     3    3   r--      26.1  all / all
e2e-u27v-up                          1     0    2   ---     100.7  all / all
e2e-u27v-up                          1     1    1   ---      81.1  all / all
e2e-u27v-fw                          2     0    3   ---      92.8  all / all
e2e-u27v-fw                          2     1    0   r--      73.3  all / all
e2e-u27v-c1                          3     0    1   ---      98.3  all / all
e2e-u27v-c1                          3     1    2   ---      77.9  all / all
dom0: 20 x sleep(0.1) took 2.01 s; busy loop took 0.05 s
e2e-u27v-c1: 2026-12-14 07:12:58.184 qrexec-client[5293]: vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout 2026-12-14 07:12:58.185 qrexec-client[5293]: qrexec-client.c:408:main: qrexec connection timeout 
e2e-u27v-fw: 
(XEN) Disabling non-boot CPUs ...
(XEN) Broke affinity for IRQ1, new: {0-3}
(XEN) Broke affinity for IRQ12, new: {0-3}
(XEN) Entering ACPI S3 state.
(XEN) Finishing wakeup from ACPI S3 state.
(XEN) Enabling non-boot CPUs  ...
~~~

runs/patched-long-rule-list-labB/diag-resume-plus-100.txt

~~~text
--- 1797232538.261 07:15:38.265 resume-plus-100
dom0 cpus online: 0-3; xl info: nr_cpus : 4;cores_per_socket : 4;threads_per_core : 1;free_memory : 5658;
dom0 clocksource: tsc; load 0.12 0.21 0.11
Name                                ID  VCPU   CPU State   Time(s) Affinity (Hard / Soft)
Domain-0                             0     0    1   ---      76.6  all / all
Domain-0                             0     1    0   ---      31.6  all / all
Domain-0                             0     2    1   ---      32.1  all / all
Domain-0                             0     3    0   r--      32.6  all / all
e2e-u27v-up                          1     0    3   r--     211.5  all / all
e2e-u27v-up                          1     1    1   ---     192.0  all / all
e2e-u27v-fw                          2     0    1   r--     203.0  all / all
e2e-u27v-fw                          2     1    3   ---     183.4  all / all
e2e-u27v-c1                          3     0    0   r--     208.8  all / all
e2e-u27v-c1                          3     1    2   ---     188.2  all / all
dom0: 20 x sleep(0.1) took 2.01 s; busy loop took 0.04 s
e2e-u27v-c1: 
e2e-u27v-fw: 
(XEN) Disabling non-boot CPUs ...
(XEN) Broke affinity for IRQ1, new: {0-3}
(XEN) Broke affinity for IRQ12, new: {0-3}
(XEN) Entering ACPI S3 state.
(XEN) Finishing wakeup from ACPI S3 state.
(XEN) Enabling non-boot CPUs  ...
~~~

</details>

<details><summary>plain-patched-labB</summary>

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

runs/plain-patched-labB/L0.log

~~~text
== 2026-12-14T05:32:23.754Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590 KSM run=1 (nested lab, KSM on at L0) test=f1-plain-patched2 (no suspend) TA=40 TB=70
tcpdump-running
probe-running
1797226351.962 05:32:31.967 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797226367.618 05:32:47.621 temporary rules added: A = accept (everything) until 1797226407, B = accept 198.51.100.78 until 1797226437; planned wake-up at 1797226407
1797226407 1797226437 1797226407 
1797226462.653 05:34:22.657 observation end
1797226466.760 05:34:26.764 collected
2026-12-14T05:34:27.538Z L0: DONE f1-plain-patched2; files: 31
~~~

runs/plain-patched-labB/events.log

~~~text
1797226351.962 05:32:31.967 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797226367.618 05:32:47.621 temporary rules added: A = accept (everything) until 1797226407, B = accept 198.51.100.78 until 1797226437; planned wake-up at 1797226407
1797226462.653 05:34:22.657 observation end
1797226466.760 05:34:26.764 collected
~~~

runs/plain-patched-labB/tick.log

~~~text
1797226351.985 start boottime-monotonic=-0.000
~~~

runs/plain-patched-labB/fwlistwatch.log

~~~text
1797226352.133 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797226367.596 action=accept expire=1797226407;action=accept dst4=198.51.100.78/32 expire=1797226437;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797226408.588 action=accept dst4=198.51.100.78/32 expire=1797226437;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797226439.750 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
~~~

runs/plain-patched-labB/qdbwatch.log

~~~text
1797226351.972 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797226367.160 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797226367.260 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797226407.039 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797226437.083 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
~~~

runs/plain-patched-labB/nftwatch.log

~~~text
1797226353.502 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226367.154 ip daddr 198.51.100.78 accept|handle 29 ip daddr 203.0.113.10 udp dport 9999 accept|handle 30 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226367.307 accept|handle 33 ip daddr 198.51.100.78 accept|handle 34 ip daddr 203.0.113.10 udp dport 9999 accept|handle 35 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226407.045 ip daddr 198.51.100.78 accept|handle 38 ip daddr 203.0.113.10 udp dport 9999 accept|handle 39 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226437.066 ip daddr 203.0.113.10 udp dport 9999 accept|handle 42 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226437.121 ip daddr 203.0.113.10 udp dport 9999 accept|handle 45 reject with icmp admin-prohibited|reject with icmp admin-prohibited
~~~

runs/plain-patched-labB/pcap-check.txt

~~~text
plain-patched-labB: upstream.pcap 173252 bytes, link type 276, 2198 packets (2198 probe packets, 0 others), sha256 0736b5d9cb4b9f94018e7f6aa2626c2c47b468008c763fdd9ce21be1667b1935; arrivals.log 2223 probe packets. In both records: 2198; only in the pcap: 0; only in the log: 25 (25 of them at or after the pcap's last round, sequence 1062, i.e. captured after the pcap was copied). RECORDS AGREE
~~~

</details>

<details><summary>plain-stock-labB</summary>

runs/plain-stock-labB/summary.txt

~~~text
run plain-stock-labB
  run f1-plain-reverted  2026-12-14T05:52:49Z  dom0 boot_id 689dcd06-283b-474a-9377-59a1b5ce6134  lab lab-u27v on lab host: nested Qubes OS 4.3.2 in KVM, KSM on at L0
  qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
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
~~~

runs/plain-stock-labB/L0.log

~~~text
== 2026-12-14T05:52:50.426Z L0 <lab-host> boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590 KSM run=1 (nested lab, KSM on at L0) test=f1-plain-reverted (no suspend) TA=40 TB=70
tcpdump-running
probe-running
1797227579.096 05:52:59.102 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797227594.776 05:53:14.779 temporary rules added: A = accept (everything) until 1797227634, B = accept 198.51.100.78 until 1797227664; planned wake-up at 1797227634
1797227634 1797227664 1797227634 
1797227689.811 05:54:49.815 observation end
1797227693.785 05:54:53.788 collected
2026-12-14T05:54:54.916Z L0: DONE f1-plain-reverted; files: 31
~~~

runs/plain-stock-labB/events.log

~~~text
1797227579.096 05:52:59.102 baseline: permanent rules only (accept udp 203.0.113.10:9999, then drop)
1797227594.776 05:53:14.779 temporary rules added: A = accept (everything) until 1797227634, B = accept 198.51.100.78 until 1797227664; planned wake-up at 1797227634
1797227689.811 05:54:49.815 observation end
1797227693.785 05:54:53.788 collected
~~~

runs/plain-stock-labB/tick.log

~~~text
1797227579.112 start boottime-monotonic=-0.000
~~~

runs/plain-stock-labB/fwlistwatch.log

~~~text
1797227579.267 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797227594.636 action=accept expire=1797227634;action=accept dst4=198.51.100.78/32 expire=1797227664;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797227635.571 action=accept dst4=198.51.100.78/32 expire=1797227664;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797227666.427 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
~~~

runs/plain-stock-labB/qdbwatch.log

~~~text
1797227579.116 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797227594.287 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797227594.388 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797227634.078 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797227664.054 0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797227664.157 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
~~~

runs/plain-stock-labB/nftwatch.log

~~~text
1797227580.178 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797227594.311 ip daddr 198.51.100.78 accept|handle 29 ip daddr 203.0.113.10 udp dport 9999 accept|handle 30 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797227594.434 accept|handle 33 ip daddr 198.51.100.78 accept|handle 34 ip daddr 203.0.113.10 udp dport 9999 accept|handle 35 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797227634.046 ip daddr 198.51.100.78 accept|handle 38 ip daddr 203.0.113.10 udp dport 9999 accept|handle 39 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797227664.093 ip daddr 203.0.113.10 udp dport 9999 accept|handle 42 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797227664.143 ip daddr 203.0.113.10 udp dport 9999 accept|handle 45 reject with icmp admin-prohibited|reject with icmp admin-prohibited
~~~

runs/plain-stock-labB/pcap-check.txt

~~~text
plain-stock-labB: upstream.pcap 174516 bytes, link type 276, 2214 packets (2214 probe packets, 0 others), sha256 673187cc7dc9a8ef629c018f65ecfedfb510bf445636173cda380a3e53c728bc; arrivals.log 2238 probe packets. In both records: 2214; only in the pcap: 0; only in the log: 24 (24 of them at or after the pcap's last round, sequence 1078, i.e. captured after the pcap was copied). RECORDS AGREE
~~~

</details>

<details><summary>reverted-stock-labB</summary>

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

runs/reverted-stock-labB/workaround.txt

~~~text
NO  ACTION  HOST             PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  203.0.113.10/32  udp       9999     -               -          -       -
1   drop    -                -         -        -               -          -       -
rc=0
~~~

</details>

<details><summary>Unit tests, real-object check, lint, package comparison</summary>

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
b5e1a75580419771d285ab755463de67d8cd9a74b4f3d383c6e518c40e2c24ad  /srv/qubes-lab/runs/EXP-U27-ver/build/rpmbuild/RPMS/noarch/qubes-core-dom0-4.3.53-3.u27v.fc41.noarch.rpm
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

checks/cmp-rpm.txt

~~~text
files: stock 441, built 441
--- differing files (without .pyc):
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.Events: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.Events: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.backup.Cancel: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.backup.Cancel: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.backup.Execute: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.backup.Execute: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.backup.Info: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.backup.Info: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.deviceclass.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.deviceclass.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.label.Create: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.label.Create: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.label.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.label.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.label.Index: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.label.Index: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.label.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.label.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.label.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.label.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.Add: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.Add: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.Info: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.Info: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.ListDrivers: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.ListDrivers: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.Set.ephemeral_volatile: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.Set.ephemeral_volatile: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.Set.revisions_to_keep: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.Set.revisions_to_keep: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.UsageDetails: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.UsageDetails: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.volume.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.volume.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.GetAll: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.GetAll: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.GetDefault: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.GetDefault: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.Help: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.Help: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.HelpRst: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.HelpRst: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.Reset: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.Reset: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Create.AppVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Create.AppVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Create.DispVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Create.DispVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Create.StandaloneVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Create.StandaloneVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Create.TemplateVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Create.TemplateVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.CreateDisposable: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.CreateDisposable: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.CreateInPool.AppVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.CreateInPool.AppVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.CreateInPool.DispVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.CreateInPool.DispVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.CreateInPool.StandaloneVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.CreateInPool.StandaloneVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.CreateInPool.TemplateVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.CreateInPool.TemplateVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.CurrentState: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.CurrentState: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Kill: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Kill: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Pause: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Pause: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Shutdown: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Shutdown: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Start: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Start: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Stats: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Stats: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Unpause: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Unpause: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.denied.Add: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.denied.Add: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.denied.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.denied.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.denied.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.denied.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithAdminVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithAdminVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithNetvm: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithNetvm: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithTemplate: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithTemplate: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithTemplateAndAdminVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithTemplateAndAdminVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.firewall.Flush: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.firewall.Flush: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.firewall.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.firewall.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.firewall.GetPolicy: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.firewall.GetPolicy: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.firewall.Reload: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.firewall.Reload: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.firewall.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.firewall.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.firewall.SetPolicy: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.firewall.SetPolicy: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.notes.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.notes.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.notes.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.notes.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.GetAll: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.GetAll: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.GetDefault: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.GetDefault: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.Help: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.Help: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.HelpRst: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.HelpRst: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.Reset: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.Reset: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.tag.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.tag.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.tag.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.tag.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.tag.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.tag.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.tag.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.tag.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.Clear: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.Clear: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.CloneFrom: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.CloneFrom: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.CloneTo: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.CloneTo: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.Info: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.Info: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.ListSnapshots: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.ListSnapshots: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.Resize: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.Resize: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.Revert: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.Revert: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.Set.ephemeral: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.Set.ephemeral: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.Set.revisions_to_keep: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.Set.revisions_to_keep: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.Set.rw: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.Set.rw: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vmclass.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vmclass.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.0: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.0: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.1: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.1: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.2: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.2: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.3: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.3: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.4: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.4: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:02:00.0: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:02:00.0: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:02:00.2: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:02:00.2: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:c1:00.0: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:c1:00.0: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:c6:00.0: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:c6:00.0: No such file or directory
Files qubes-core-dom0-4.3.53-1.fc41/usr/lib/python3.13/site-packages/qubes/api/internal.py and qubes-core-dom0-4.3.53-3.u27v.fc41/usr/lib/python3.13/site-packages/qubes/api/internal.py differ
Files qubes-core-dom0-4.3.53-1.fc41/usr/lib/python3.13/site-packages/qubes/tests/api_internal.py and qubes-core-dom0-4.3.53-3.u27v.fc41/usr/lib/python3.13/site-packages/qubes/tests/api_internal.py differ
Files qubes-core-dom0-4.3.53-1.fc41/usr/share/man/man1/qubesd-query.1.gz and qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/man/man1/qubesd-query.1.gz differ
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.Events: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.Events: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.backup.Cancel: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.backup.Cancel: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.backup.Execute: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.backup.Execute: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.backup.Info: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.backup.Info: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.deviceclass.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.deviceclass.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.label.Create: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.label.Create: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.label.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.label.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.label.Index: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.label.Index: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.label.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.label.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.label.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.label.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.Add: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.Add: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.Info: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.Info: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.ListDrivers: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.ListDrivers: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.Set.ephemeral_volatile: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.Set.ephemeral_volatile: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.Set.revisions_to_keep: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.Set.revisions_to_keep: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.UsageDetails: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.UsageDetails: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.pool.volume.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.pool.volume.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.GetAll: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.GetAll: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.GetDefault: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.GetDefault: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.Help: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.Help: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.HelpRst: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.HelpRst: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.Reset: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.Reset: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.property.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.property.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Create.AppVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Create.AppVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Create.DispVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Create.DispVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Create.StandaloneVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Create.StandaloneVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Create.TemplateVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Create.TemplateVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.CreateDisposable: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.CreateDisposable: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.CreateInPool.AppVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.CreateInPool.AppVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.CreateInPool.DispVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.CreateInPool.DispVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.CreateInPool.StandaloneVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.CreateInPool.StandaloneVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.CreateInPool.TemplateVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.CreateInPool.TemplateVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.CurrentState: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.CurrentState: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Kill: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Kill: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Pause: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Pause: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Shutdown: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Shutdown: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Start: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Start: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Stats: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Stats: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.Unpause: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.Unpause: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.block.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.block.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.denied.Add: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.denied.Add: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.denied.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.denied.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.denied.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.denied.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.mic.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.mic.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.pci.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.pci.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Assign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Assigned: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Attach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Attached: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Available: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Detach: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Set.assignment: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.device.usb.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.device.usb.Unassign: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithAdminVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithAdminVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithNetvm: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithNetvm: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithTemplate: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithTemplate: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithTemplateAndAdminVM: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.CheckWithTemplateAndAdminVM: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.feature.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.feature.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.firewall.Flush: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.firewall.Flush: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.firewall.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.firewall.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.firewall.GetPolicy: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.firewall.GetPolicy: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.firewall.Reload: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.firewall.Reload: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.firewall.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.firewall.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.firewall.SetPolicy: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.firewall.SetPolicy: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.notes.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.notes.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.notes.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.notes.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.GetAll: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.GetAll: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.GetDefault: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.GetDefault: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.Help: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.Help: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.HelpRst: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.HelpRst: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.Reset: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.Reset: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.property.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.property.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.tag.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.tag.Get: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.tag.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.tag.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.tag.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.tag.Remove: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.tag.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.tag.Set: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.Clear: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.Clear: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.CloneFrom: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.CloneFrom: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.CloneTo: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.CloneTo: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.Info: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.Info: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.ListSnapshots: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.ListSnapshots: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.Resize: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.Resize: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.Revert: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.Revert: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.Set.ephemeral: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.Set.ephemeral: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.Set.revisions_to_keep: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.Set.revisions_to_keep: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vm.volume.Set.rw: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vm.volume.Set.rw: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/etc/qubes-rpc/admin.vmclass.List: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/etc/qubes-rpc/admin.vmclass.List: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.0: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.0: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.1: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.1: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.2: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.2: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.3: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.3: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.4: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:00:18.4: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:02:00.0: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:02:00.0: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:02:00.2: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:02:00.2: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:c1:00.0: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:c1:00.0: No such file or directory
diff: qubes-core-dom0-4.3.53-1.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:c6:00.0: No such file or directory
diff: qubes-core-dom0-4.3.53-3.u27v.fc41/usr/share/qubes/tests-data/sysfs/sys/bus/pci/devices/0000:c6:00.0: No such file or directory
--- .pyc files that differ: 250
--- diff of qubes/api/internal.py:
--- qubes-core-dom0-4.3.53-1.fc41/usr/lib/python3.13/site-packages/qubes/api/internal.py	2026-10-17 00:00:00.000000000 +0000
+++ qubes-core-dom0-4.3.53-3.u27v.fc41/usr/lib/python3.13/site-packages/qubes/api/internal.py	2026-12-14 07:39:27.000000000 +0000
@@ -364,6 +364,21 @@
         except OSError:
             previously_paused = []
 
+        # Timers that end temporary (expire=) firewall rules count only the
+        # time the system was awake. Before any qube runs again, drop the
+        # rules that expired meanwhile; saving also re-arms the timer for
+        # those still valid.
+        for vm in self.app.domains:
+            if isinstance(vm, qubes.vm.adminvm.AdminVM):
+                continue
+            if not isinstance(vm, qubes.vm.LocalVM):
+                continue
+            try:
+                if any(rule.expire for rule in vm.firewall.rules):
+                    vm.firewall.save()
+            except Exception as e:  # pylint: disable=broad-except
+                vm.log.warning("Failed to expire firewall rules: %s", str(e))
+
         coros = []
         # first resume/unpause VMs
         for vm in self.app.domains:
397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308  qubes-core-dom0-4.3.53-1.fc41/usr/lib/python3.13/site-packages/qubes/api/internal.py
841116f69f8c38634475be65f5e8ab81878e4c934b0d4d683b4a01190214ec71  qubes-core-dom0-4.3.53-3.u27v.fc41/usr/lib/python3.13/site-packages/qubes/api/internal.py
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  qubes-core-dom0-4.3.53-1.fc41/usr/lib/python3.13/site-packages/qubes/firewall.py
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  qubes-core-dom0-4.3.53-3.u27v.fc41/usr/lib/python3.13/site-packages/qubes/firewall.py
SCRIPTLETS_IDENTICAL
REQUIRES_IDENTICAL
~~~

</details>


TITLE: firewall: temporary rules stay enforced past their end after suspend [sec:low]

After a suspend, the firewall qube keeps enforcing a temporary firewall rule ("Allow full access for N min" in Qube Settings) past its end. The rule stays for as long as it had left at suspend, while `qvm-firewall list` shows it as gone.

Security grounds: software in a firewalled qube, controlling only its own traffic, can get traffic that its rules forbid past the firewall qube. Precondition: a suspend while that qube holds a temporary rule. Shown on Qubes OS 4.3.2: such packets passed for 191 s after wake-up.

qubesd ends these rules with an event-loop timer, whose clock stops during sleep. On wake-up, before any qube is resumed, it now saves the firewall of each qube with expiring rules, which drops the expired ones, updates the firewall qube and reschedules the timer. QubesOS/qubes-core-admin#999 covers a qubesd restart, not suspend.

Tested on Qubes OS 4.3.2 (nested in KVM) with the rebuilt RPM:

| qubes-core-dom0 | Rule left the firewall qube's QubesDB, after wake-up | Packets only it allowed, after its end |
|---|---|---|
| stock 4.3.53-1 | 191.4 s | 1829 UDP, 366 SYN |
| with this commit | 0.9 s | 17 UDP, 4 SYN |
| stock again | 187.1 s | 417 UDP, 83 SYN |

The remaining packets passed before the resumed firewall qube applied the update (29.6 s here; real hardware not measured). The new unit test fails on `main` without the change. [Record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/README.md)

R4.3 is affected, and the commit cherry-picks cleanly onto release4.3.

<details><summary>Before (stock qubes-core-dom0 4.3.53-1): dom0 stops listing the rule at wake-up, the firewall qube keeps it for 191 s</summary>

Every run uses three qubes: `client` (firewalled) behind `fw` (the firewall qube) behind `upstream` (net qube of `fw`). `client` sends ten probe rounds a second and tcpdump runs in `upstream`. Rule A (number 0 in the listings) is what "Allow full access for N min" writes, and the RTC alarm wakes the system 45 s after its end. Rule B is a second temporary rule that ends about a minute after the wake-up. The qubes are shown by role and the test package's release tag as `.test`; the test machine's host name and paths are removed. This run used a first instance of the test system, the next two runs a second one. Raw logs: [runs/baseline-stock](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/baseline-stock-labA)

```text
[dom0]$ rpm -q qubes-core-dom0 qubes-core-dom0-linux xen-runtime systemd | tr '\n' ' '; echo; uname -r
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
6.18.64-1.qubes.fc41.x86_64
[dom0]$ sha256sum /usr/lib/python3.13/site-packages/qubes/api/internal.py /usr/lib/python3.13/site-packages/qubes/firewall.py
397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308  /usr/lib/python3.13/site-packages/qubes/api/internal.py
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  /usr/lib/python3.13/site-packages/qubes/firewall.py
[dom0]$ qvm-firewall client reset
[dom0]$ qvm-firewall client del accept
[dom0]$ qvm-firewall client add accept dst4=203.0.113.10/32 proto=udp dstports=9999
[dom0]$ qvm-firewall client add drop
[dom0]$ qvm-firewall client list
NO  ACTION  HOST             PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  203.0.113.10/32  udp       9999     -               -          -       -
1   drop    -                -         -        -               -          -       -
[dom0]$ qvm-firewall client add --before 0 accept dst4=198.51.100.78/32 expire=+345
[dom0]$ qvm-firewall client add --before 0 accept expire=+240
[dom0]$ qvm-firewall client list
NO  ACTION  HOST              PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -                 -         -        -               -          +239s   -
1   accept  198.51.100.78/32  -         -        -               -          +344s   -
2   accept  203.0.113.10/32   udp       9999     -               -          -       -
3   drop    -                 -         -        -               -          -       -
[dom0]$ qvm-firewall --raw client list
action=accept expire=1797223014
action=accept dst4=198.51.100.78/32 expire=1797223119
action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999
action=drop
[dom0]$ qubesdb-multiread -d fw /qubes-firewall/10.137.0.26/
0000 = action=accept
0001 = action=accept dst4=198.51.100.78/32
0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999
0003 = action=drop
policy = drop
[dom0]$ qvm-firewall client list                 # about 40 s later, before the suspend
NO  ACTION  HOST              PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -                 -         -        -               -          +198s   -
1   accept  198.51.100.78/32  -         -        -               -          +303s   -
2   accept  203.0.113.10/32   udp       9999     -               -          -       -
3   drop    -                 -         -        -               -          -       -
[dom0]$ rtcwake -m no -u -t 1797223059; cat /sys/class/rtc/rtc0/wakealarm     # alarm 45 s after rule A's end
rtcwake: wakeup using /dev/rtc0 at Mon Dec 14 04:37:39 2026
1797223059
[dom0]$ systemctl suspend
[dom0]$ qvm-firewall client list                 # first thing after the wake-up
NO  ACTION  HOST              PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  198.51.100.78/32  -         -        -               -          +57s    -
1   accept  203.0.113.10/32   udp       9999     -               -          -       -
2   drop    -                 -         -        -               -          -       -
[dom0]$ qvm-firewall --raw client list
action=accept dst4=198.51.100.78/32 expire=1797223119
action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999
action=drop
[dom0]$ qubesdb-multiread -d fw /qubes-firewall/10.137.0.26/
0000 = action=accept
0001 = action=accept dst4=198.51.100.78/32
0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999
0003 = action=drop
policy = drop
[dom0]$ journalctl -b -o short-precise --no-pager -u qubes-suspend -u systemd-suspend -t systemd-sleep
Dec 14 04:33:41.904225 dom0 systemd-sleep[18332]: User sessions remain unfrozen on explicit request ($SYSTEMD_SLEEP_FREEZE_USER_SESSIONS=0).
Dec 14 04:33:41.904250 dom0 systemd-sleep[18332]: This is not recommended, and might result in unexpected behavior, particularly
Dec 14 04:33:41.904253 dom0 systemd-sleep[18332]: in suspend-then-hibernate operations or setups with encrypted home directories.
Dec 14 04:33:41.905891 dom0 systemd-sleep[18332]: Performing sleep operation 'suspend'...
Dec 14 04:37:40.417056 dom0 systemd-sleep[18332]: System returned from sleep operation 'suspend'.
```

`tick.log`: the sleep that dom0's kernel booked (CLOCK_BOOTTIME minus CLOCK_MONOTONIC)

```text
1797222759.043 start boottime-monotonic=-0.000
1797223060.386 RESUMED slept=237.613 last_tick_before_sleep=1797222821.925 wall_step=238.461
```

`fwlistwatch.log`: what `qvm-firewall --raw client list` prints, logged when it changes (polled every 5 s)

```text
1797222759.139 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797222775.406 action=accept expire=1797223014;action=accept dst4=198.51.100.78/32 expire=1797223119;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797223061.065 action=accept dst4=198.51.100.78/32 expire=1797223119;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797223119.861 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
```

`qdbwatch.log`: `client`'s entries in `fw`'s QubesDB, read in dom0, logged when they change

```text
1797222759.028 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797222774.290 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797222774.506 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797223251.825 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
```

`nftwatch.log`: `client`'s nftables chain inside `fw`, logged when it changes

```text
1797222759.553 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797222774.337 ip daddr 198.51.100.78 accept|ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797222774.704 accept|ip daddr 198.51.100.78 accept|ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797223251.903 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
```

`summary.txt`: times and packet counts, computed from the logs above and the per-packet log of `upstream`

```text
2026-12-14T04:32:29Z  dom0 boot_id edfbd198-d217-4eb9-ade8-1965da2d0ecb  nested Qubes OS 4.3.2 in KVM, KSM on at the host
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
```

`pcap-check.txt`: the tcpdump capture compared with the per-packet log

```text
the capture file could not be copied out of the upstream qube before this test system was removed (the copy made after the resume was empty). tcpdump in the qube counted 8199 packets; arrivals.log has 8199 decoded packets.
```

</details>

<details><summary>After (v4.3.53 plus this commit, installed as an RPM): the rule leaves the firewall qube's QubesDB 0.9 s after wake-up</summary>

Raw logs: [runs/final-patched](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/final-patched-labB). Installing the package, followed by a dom0 reboot:

```text
[dom0]$ F=/usr/lib/python3.13/site-packages/qubes/api/internal.py; RPM=qubes-core-dom0-4.3.53-3.test.fc41.noarch.rpm
[dom0]$ echo before: $(rpm -q qubes-core-dom0) $(sha256sum < $F | cut -c1-64); sha256sum $RPM; rpm -K $RPM; rpm -Uvh $RPM 2>&1 | tail -n 3; echo after: $(rpm -q qubes-core-dom0) $(sha256sum < $F | cut -c1-64); echo "lines of the fix in internal.py: $(grep -c 'saving also re-arms the timer' $F) / isinstance form: $(grep -c 'if any(rule.expire for rule in vm.firewall.rules)' $F)"; echo "rpm -V (without __pycache__ and /var/run/qubes): [$(rpm -V qubes-core-dom0 | grep -v -e __pycache__ -e /var/run/qubes | tr '\n' ' ')]"; systemctl is-active qubesd
before: qubes-core-dom0-4.3.53-1.fc41.noarch 397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308
b5e1a75580419771d285ab755463de67d8cd9a74b4f3d383c6e518c40e2c24ad  qubes-core-dom0-4.3.53-3.test.fc41.noarch.rpm
qubes-core-dom0-4.3.53-3.test.fc41.noarch.rpm: digests OK
qubes-core-dom0-4.3.53-3.test.fc41    ########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
after: qubes-core-dom0-4.3.53-3.test.fc41.noarch 841116f69f8c38634475be65f5e8ab81878e4c934b0d4d683b4a01190214ec71
lines of the fix in internal.py: 1 / isinstance form: 1
rpm -V (without __pycache__ and /var/run/qubes): []
active
```

The run:

```text
[dom0]$ rpm -q qubes-core-dom0 qubes-core-dom0-linux xen-runtime systemd | tr '\n' ' '; echo; uname -r
qubes-core-dom0-4.3.53-3.test.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
6.18.64-1.qubes.fc41.x86_64
[dom0]$ sha256sum /usr/lib/python3.13/site-packages/qubes/api/internal.py /usr/lib/python3.13/site-packages/qubes/firewall.py
841116f69f8c38634475be65f5e8ab81878e4c934b0d4d683b4a01190214ec71  /usr/lib/python3.13/site-packages/qubes/api/internal.py
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  /usr/lib/python3.13/site-packages/qubes/firewall.py
[dom0]$ qvm-firewall client reset
[dom0]$ qvm-firewall client del accept
[dom0]$ qvm-firewall client add accept dst4=203.0.113.10/32 proto=udp dstports=9999
[dom0]$ qvm-firewall client add drop
[dom0]$ qvm-firewall client list
NO  ACTION  HOST             PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  203.0.113.10/32  udp       9999     -               -          -       -
1   drop    -                -         -        -               -          -       -
[dom0]$ qvm-firewall client add --before 0 accept dst4=198.51.100.78/32 expire=+405
[dom0]$ qvm-firewall client add --before 0 accept expire=+300
[dom0]$ qvm-firewall client list
NO  ACTION  HOST              PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -                 -         -        -               -          +300s   -
1   accept  198.51.100.78/32  -         -        -               -          +404s   -
2   accept  203.0.113.10/32   udp       9999     -               -          -       -
3   drop    -                 -         -        -               -          -       -
[dom0]$ qvm-firewall --raw client list
action=accept expire=1797234978
action=accept dst4=198.51.100.78/32 expire=1797235082
action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999
action=drop
[dom0]$ qubesdb-multiread -d fw /qubes-firewall/10.137.0.26/
0000 = action=accept
0001 = action=accept dst4=198.51.100.78/32
0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999
0003 = action=drop
policy = drop
[dom0]$ qvm-firewall client list                 # about 40 s later, before the suspend
NO  ACTION  HOST              PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -                 -         -        -               -          +255s   -
1   accept  198.51.100.78/32  -         -        -               -          +359s   -
2   accept  203.0.113.10/32   udp       9999     -               -          -       -
3   drop    -                 -         -        -               -          -       -
[dom0]$ rtcwake -m no -u -t 1797235023; cat /sys/class/rtc/rtc0/wakealarm     # alarm 45 s after rule A's end
rtcwake: wakeup using /dev/rtc0 at Mon Dec 14 07:57:03 2026
1797235023
[dom0]$ systemctl suspend
[dom0]$ qvm-firewall client list                 # first thing after the wake-up
NO  ACTION  HOST              PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  198.51.100.78/32  -         -        -               -          +56s    -
1   accept  203.0.113.10/32   udp       9999     -               -          -       -
2   drop    -                 -         -        -               -          -       -
[dom0]$ qvm-firewall --raw client list
action=accept dst4=198.51.100.78/32 expire=1797235082
action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999
action=drop
[dom0]$ qubesdb-multiread -d fw /qubes-firewall/10.137.0.26/
0001 = action=accept dst4=198.51.100.78/32
0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999
0003 = action=drop
policy = drop
[dom0]$ journalctl -b -o short-precise --no-pager -u qubes-suspend -u systemd-suspend -t systemd-sleep
Dec 14 07:52:56.679860 dom0 systemd-sleep[5521]: User sessions remain unfrozen on explicit request ($SYSTEMD_SLEEP_FREEZE_USER_SESSIONS=0).
Dec 14 07:52:56.679878 dom0 systemd-sleep[5521]: This is not recommended, and might result in unexpected behavior, particularly
Dec 14 07:52:56.679881 dom0 systemd-sleep[5521]: in suspend-then-hibernate operations or setups with encrypted home directories.
Dec 14 07:52:56.680746 dom0 systemd-sleep[5521]: Performing sleep operation 'suspend'...
Dec 14 07:57:05.049256 dom0 systemd-sleep[5521]: System returned from sleep operation 'suspend'.
```

`tick.log`: the sleep that dom0's kernel booked (CLOCK_BOOTTIME minus CLOCK_MONOTONIC)

```text
1797234662.854 start boottime-monotonic=-0.000
1797235025.023 RESUMED slept=247.875 last_tick_before_sleep=1797234776.657 wall_step=248.366
```

`fwlistwatch.log`: what `qvm-firewall --raw client list` prints, logged when it changes (polled every 5 s)

```text
1797234662.983 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797234678.340 action=accept expire=1797234978;action=accept dst4=198.51.100.78/32 expire=1797235082;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797235029.390 action=accept dst4=198.51.100.78/32 expire=1797235082;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797235086.170 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
```

`qdbwatch.log`: `client`'s entries in `fw`'s QubesDB, read in dom0, logged when they change

```text
1797234662.855 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797234678.024 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797234678.124 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797235025.945 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797235082.033 0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797235225.995 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
```

`nftwatch.log`: `client`'s nftables chain inside `fw`, logged when it changes

```text
1797234663.677 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797234678.018 ip daddr 198.51.100.78 accept|handle 29 ip daddr 203.0.113.10 udp dport 9999 accept|handle 30 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797234678.137 accept|handle 33 ip daddr 198.51.100.78 accept|handle 34 ip daddr 203.0.113.10 udp dport 9999 accept|handle 35 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235054.629 ip daddr 198.51.100.78 accept|handle 38 ip daddr 203.0.113.10 udp dport 9999 accept|handle 39 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235085.690 ip daddr 203.0.113.10 udp dport 9999 accept|handle 42 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235235.626 ip daddr 203.0.113.10 udp dport 9999 accept|handle 45 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235344.518 ip daddr 203.0.113.10 udp dport 9999 accept|handle 48 reject with icmp admin-prohibited|reject with icmp admin-prohibited
```

`summary.txt`: times and packet counts, computed from the logs above and the per-packet log of `upstream`

```text
2026-12-14T07:50:53Z  dom0 boot_id 8adbd291-5a13-4a35-8df2-e38a7d135e96  nested Qubes OS 4.3.2 in KVM, KSM on at the host
  qubes-core-dom0-4.3.53-3.test.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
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

`pcap-check.txt`: the tcpdump capture compared with the per-packet log

```text
upstream.pcap 275167 bytes, link type 276, 3481 packets (3481 probe packets, 0 others), sha256 8ea67ee2711d03c644b4762913f18dc558439fdcd54aaa08ea138f7e431b5269; arrivals.log 3521 probe packets. In both records: 3481; only in the pcap: 0; only in the log: 40 (40 of them at or after the pcap's last round, sequence 1861, i.e. captured after the pcap was copied). RECORDS AGREE
```

</details>

<details><summary>Stock again (signed 4.3.53-1 reinstalled after the patched run): the firewall qube keeps the rule for 187 s again</summary>

Raw logs: [runs/final-reverted-stock](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/final-reverted-stock-labB). Reinstalling the stock package, followed by a dom0 reboot:

```text
[dom0]$ F=/usr/lib/python3.13/site-packages/qubes/api/internal.py; RPM=qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
[dom0]$ echo before: $(rpm -q qubes-core-dom0) $(sha256sum < $F | cut -c1-64); sha256sum $RPM; rpm -K $RPM; rpm -Uvh --oldpackage $RPM 2>&1 | tail -n 3; echo after: $(rpm -q qubes-core-dom0) $(sha256sum < $F | cut -c1-64); echo "lines of the fix in internal.py: $(grep -c 'saving also re-arms the timer' $F) / isinstance form: $(grep -c 'if any(rule.expire for rule in vm.firewall.rules)' $F)"; echo "rpm -V (without __pycache__ and /var/run/qubes): [$(rpm -V qubes-core-dom0 | grep -v -e __pycache__ -e /var/run/qubes | tr '\n' ' ')]"; systemctl is-active qubesd
before: qubes-core-dom0-4.3.53-3.test.fc41.noarch 841116f69f8c38634475be65f5e8ab81878e4c934b0d4d683b4a01190214ec71
a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6  qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-3.test.fc41    ########################################
after: qubes-core-dom0-4.3.53-1.fc41.noarch 397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308
lines of the fix in internal.py: 0 / isinstance form: 0
rpm -V (without __pycache__ and /var/run/qubes): []
active
```

The run:

```text
[dom0]$ rpm -q qubes-core-dom0 qubes-core-dom0-linux xen-runtime systemd | tr '\n' ' '; echo; uname -r
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
6.18.64-1.qubes.fc41.x86_64
[dom0]$ sha256sum /usr/lib/python3.13/site-packages/qubes/api/internal.py /usr/lib/python3.13/site-packages/qubes/firewall.py
397d61035935f246d58edfdf4d59a9ee305535b33a3fd7fec13e382968879308  /usr/lib/python3.13/site-packages/qubes/api/internal.py
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  /usr/lib/python3.13/site-packages/qubes/firewall.py
[dom0]$ qvm-firewall client reset
[dom0]$ qvm-firewall client del accept
[dom0]$ qvm-firewall client add accept dst4=203.0.113.10/32 proto=udp dstports=9999
[dom0]$ qvm-firewall client add drop
[dom0]$ qvm-firewall client list
NO  ACTION  HOST             PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  203.0.113.10/32  udp       9999     -               -          -       -
1   drop    -                -         -        -               -          -       -
[dom0]$ qvm-firewall client add --before 0 accept dst4=198.51.100.78/32 expire=+405
[dom0]$ qvm-firewall client add --before 0 accept expire=+300
[dom0]$ qvm-firewall client list
NO  ACTION  HOST              PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -                 -         -        -               -          +300s   -
1   accept  198.51.100.78/32  -         -        -               -          +405s   -
2   accept  203.0.113.10/32   udp       9999     -               -          -       -
3   drop    -                 -         -        -               -          -       -
[dom0]$ qvm-firewall --raw client list
action=accept expire=1797236200
action=accept dst4=198.51.100.78/32 expire=1797236305
action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999
action=drop
[dom0]$ qubesdb-multiread -d fw /qubes-firewall/10.137.0.26/
0000 = action=accept
0001 = action=accept dst4=198.51.100.78/32
0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999
0003 = action=drop
policy = drop
[dom0]$ qvm-firewall client list                 # about 40 s later, before the suspend
NO  ACTION  HOST              PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -                 -         -        -               -          +252s   -
1   accept  198.51.100.78/32  -         -        -               -          +357s   -
2   accept  203.0.113.10/32   udp       9999     -               -          -       -
3   drop    -                 -         -        -               -          -       -
[dom0]$ rtcwake -m no -u -t 1797236245; cat /sys/class/rtc/rtc0/wakealarm     # alarm 45 s after rule A's end
rtcwake: wakeup using /dev/rtc0 at Mon Dec 14 08:17:25 2026
1797236245
[dom0]$ systemctl suspend
[dom0]$ qvm-firewall client list                 # first thing after the wake-up
NO  ACTION  HOST              PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  198.51.100.78/32  -         -        -               -          +57s    -
1   accept  203.0.113.10/32   udp       9999     -               -          -       -
2   drop    -                 -         -        -               -          -       -
[dom0]$ qvm-firewall --raw client list
action=accept dst4=198.51.100.78/32 expire=1797236305
action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999
action=drop
[dom0]$ qubesdb-multiread -d fw /qubes-firewall/10.137.0.26/
0000 = action=accept
0001 = action=accept dst4=198.51.100.78/32
0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999
0003 = action=drop
policy = drop
[dom0]$ journalctl -b -o short-precise --no-pager -u qubes-suspend -u systemd-suspend -t systemd-sleep
Dec 14 08:13:32.578043 dom0 systemd-sleep[5476]: User sessions remain unfrozen on explicit request ($SYSTEMD_SLEEP_FREEZE_USER_SESSIONS=0).
Dec 14 08:13:32.578061 dom0 systemd-sleep[5476]: This is not recommended, and might result in unexpected behavior, particularly
Dec 14 08:13:32.578064 dom0 systemd-sleep[5476]: in suspend-then-hibernate operations or setups with encrypted home directories.
Dec 14 08:13:32.578878 dom0 systemd-sleep[5476]: Performing sleep operation 'suspend'...
Dec 14 08:17:27.047694 dom0 systemd-sleep[5476]: System returned from sleep operation 'suspend'.
```

`tick.log`: the sleep that dom0's kernel booked (CLOCK_BOOTTIME minus CLOCK_MONOTONIC)

```text
1797235884.947 start boottime-monotonic=-0.000
1797236247.042 RESUMED slept=233.970 last_tick_before_sleep=1797236012.557 wall_step=234.486
```

`fwlistwatch.log`: what `qvm-firewall --raw client list` prints, logged when it changes (polled every 5 s)

```text
1797235885.088 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797235900.470 action=accept expire=1797236200;action=accept dst4=198.51.100.78/32 expire=1797236305;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797236247.687 action=accept dst4=198.51.100.78/32 expire=1797236305;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
1797236309.561 action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
```

`qdbwatch.log`: `client`'s entries in `fw`'s QubesDB, read in dom0, logged when they change

```text
1797235884.927 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797235900.099 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797235900.301 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797236434.109 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797236539.071 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
```

`nftwatch.log`: `client`'s nftables chain inside `fw`, logged when it changes

```text
1797235885.713 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235900.093 ip daddr 198.51.100.78 accept|handle 29 ip daddr 203.0.113.10 udp dport 9999 accept|handle 30 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797235900.268 accept|handle 33 ip daddr 198.51.100.78 accept|handle 34 ip daddr 203.0.113.10 udp dport 9999 accept|handle 35 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797236464.064 ip daddr 203.0.113.10 udp dport 9999 accept|handle 38 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797236558.518 ip daddr 203.0.113.10 udp dport 9999 accept|handle 41 reject with icmp admin-prohibited|reject with icmp admin-prohibited
```

`summary.txt`: times and packet counts, computed from the logs above and the per-packet log of `upstream`

```text
2026-12-14T08:11:15Z  dom0 boot_id 325a232c-57b7-4969-a250-57686292a784  nested Qubes OS 4.3.2 in KVM, KSM on at the host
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
```

`pcap-check.txt`: the tcpdump capture compared with the per-packet log

```text
upstream.pcap 353249 bytes, link type 276, 4453 packets (4453 probe packets, 0 others), sha256 c2c46abf301b327c99ce8ba2975ec7e92a412cdbd7bcdd82addc14f1d37baa99; arrivals.log 4582 probe packets. In both records: 4453; only in the pcap: 0; only in the log: 129 (129 of them at or after the pcap's last round, sequence 1995, i.e. captured after the pcap was copied). RECORDS AGREE
```

</details>

<details><summary>Regression checks with the change: a still-valid temporary rule, permanent rules, resume with an unparsable firewall.xml, expiry without a suspend, a client with 82 rules</summary>

The first four checks are from the patched run above (v4.3.53 plus this commit).

A temporary rule whose end is still ahead at wake-up keeps working and ends on time (rule B, `accept dst4=198.51.100.78/32`, ends 57 s after the wake-up):

```text
rule B removed:
  dom0 stops listing it (qvm-firewall list)    1797235086.2 = end +4.2 s, resume +61.1 s
  firewall qube QubesDB entry removed          1797235082.0 = end +0.0 s, resume +57.0 s
  firewall qube nftables rule removed          1797235085.7 = end +3.7 s, resume +60.7 s
  UDP to 198.51.100.78 between the resume and B's end (must pass while B is valid): 107
```

The permanent rules hold after the resume:

```text
  allowed flow (UDP 203.0.113.10:9999) after the resume: 1072
  forbidden kinds from 5 s after both temporary rules left the firewall qube's nftables to the end of the run (236 s): 0
```

Suspend and resume complete (`tpl` is the template, `bad-xml` is described next):

```text
[dom0]$ qvm-ls --raw-data --fields NAME,STATE          # after the wake-up
bad-xml|Halted
client|Running
fw|Running
tpl|Halted
upstream|Running
```

A halted qube whose `firewall.xml` cannot be parsed doesn't stop the resume; qubesd logs one warning and leaves the file untouched:

```text
[dom0]$ printf '<firewall version="2"><rules><rule>' > /var/lib/qubes/appvms/bad-xml/firewall.xml      # before the run
[dom0]$ journalctl -b -o short-precise --no-pager -u qubesd | grep -i firewall                           # after the wake-up
Dec 14 07:57:05.852297 dom0 qubesd[2094]: WARNING: vm.bad-xml: Failed to expire firewall rules: Premature end of data in tag rule line 1, line 1, column 36 (firewall.xml, line 1)
```

The next two checks ran with an earlier form of the commit (package 4.3.53-2.test). It selected the qubes with a `getattr` test where the commit now has the two `isinstance` lines, and made the same two calls.

Without any suspend, temporary rules of 40 s and 70 s end on time. Raw logs: [runs/plain-patched](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/plain-patched-labB)

```text
[dom0]$ rpm -q qubes-core-dom0 qubes-core-dom0-linux xen-runtime systemd | tr '\n' ' '
qubes-core-dom0-4.3.53-2.test.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
[dom0]$ qvm-firewall client add --before 0 accept dst4=198.51.100.78/32 expire=+70
[dom0]$ qvm-firewall client add --before 0 accept expire=+40
```

`qdbwatch.log`:

```text
1797226351.972 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
1797226367.160 0000 = action=accept dst4=198.51.100.78/32;0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
1797226367.260 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797226407.039 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
1797226437.083 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
```

`nftwatch.log`:

```text
1797226353.502 ip daddr 203.0.113.10 udp dport 9999 accept|reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226367.154 ip daddr 198.51.100.78 accept|handle 29 ip daddr 203.0.113.10 udp dport 9999 accept|handle 30 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226367.307 accept|handle 33 ip daddr 198.51.100.78 accept|handle 34 ip daddr 203.0.113.10 udp dport 9999 accept|handle 35 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226407.045 ip daddr 198.51.100.78 accept|handle 38 ip daddr 203.0.113.10 udp dport 9999 accept|handle 39 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226437.066 ip daddr 203.0.113.10 udp dport 9999 accept|handle 42 reject with icmp admin-prohibited|reject with icmp admin-prohibited
1797226437.121 ip daddr 203.0.113.10 udp dport 9999 accept|handle 45 reject with icmp admin-prohibited|reject with icmp admin-prohibited
```

`summary.txt`:

```text
2026-12-14T05:32:23Z  dom0 boot_id 70a4ff7e-f5b3-4a61-88c3-7e6adea9bcc1  nested Qubes OS 4.3.2 in KVM, KSM on at the host
  qubes-core-dom0-4.3.53-2.test.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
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

A client with 82 rules: its update for the still-suspended firewall qube is larger than the 4096-byte QubesDB vchan ring and has to queue in dom0; the resume still completes. Raw logs: [runs/patched-long-rule-list](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/runs/patched-long-rule-list-labB)

```text
rules saved: 82
QubesDB entries for the client: 83 lines, 5455 bytes of text (each entry also carries a 72-byte header on the vchan)
[dom0]$ qvm-ls --raw-data --fields NAME,STATE          # after the wake-up
bad-xml|Halted
client|Running
fw|Running
tpl|Halted
upstream|Running
```

`summary.txt`:

```text
2026-12-14T07:06:33Z  dom0 boot_id e12585a5-564f-426f-9b00-7edbcc99b836  nested Qubes OS 4.3.2 in KVM, KSM on at the host
  qubes-core-dom0-4.3.53-2.test.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 xen-runtime-4.19.6-7.fc41.x86_64 systemd-256.17-1.fc41.x86_64 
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

Not covered: real hardware, and a wall-clock step while a temporary rule is active (for example a clock correction). The timer has the same blind spot there, and this change acts only on resume.

</details>

<details><summary>Unit tests, black and pylint: the new test fails on main and on #999's head without the change and passes with it on main, v4.3.53 and #999's head</summary>

Each unit run is `PYTHONPATH=test-packages:. python3 -m unittest <module> 2>&1 | tail -n 12` in a Fedora 41 container: `qubes.tests.api_internal`, and `qubes.tests.firewall` for run 2b. The same log shows the RPM build (`rpmbuild --nodeps` from the repository's spec). Raw logs: [checks/](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/checks)

```text
== 2026-12-14T07:39:26Z <host> boot_id b09c74d7-8e85-44e6-8f77-eae7f8c6831a image <Fedora 41 build image> 1a4cf0dcefac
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
== unit run 1: main + only the new test (must fail)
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
== unit run 2: main + fix (must pass)
/src/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
.....
----------------------------------------------------------------------
Ran 5 tests in 0.193s

OK
== unit run 2b: main + fix, firewall model tests
/src/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
............x.....x....................................
----------------------------------------------------------------------
Ran 55 tests in 7.587s

OK (expected failures=2)
== unit run 3: fix on v4.3.53 (the tree of the test package)
/src/qubes/tests/__init__.py:512: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
....
----------------------------------------------------------------------
Ran 4 tests in 0.162s

OK
== unit run 4: #999 head + only the new test (must fail)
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
== unit run 5: #999 head + fix (must pass)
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
30:Release:	3.test%{dist}
rpmbuild rc=0
+ RPM_EC=0
++ jobs -p
+ exit 0

RPM build warnings:
    %source_date_epoch_from_changelog is set, but %changelog has no entries to take a date from
total 1360
drwxr-xr-x 2 root root    4096 Dec 14 07:39 .
drwxr-xr-x 3 root root    4096 Dec 14 07:39 ..
-rw-r--r-- 1 root root 1383087 Dec 14 07:39 qubes-core-dom0-4.3.53-3.test.fc41.noarch.rpm
b5e1a75580419771d285ab755463de67d8cd9a74b4f3d383c6e518c40e2c24ad  rpmbuild/RPMS/noarch/qubes-core-dom0-4.3.53-3.test.fc41.noarch.rpm
== stock package from the Qubes repository (for the stock-again run)
a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6  qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
== build end 2026-12-14T07:40:00Z
```

The two lines of the hook run against a real `qubes.firewall.Firewall` object ([real-save-check.py](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/checks/real-save-check.py)):

```text
== main + this commit (d66a54e6)
rules added:    {'policy': 'drop', '0000': 'action=accept', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'}
after the hook: {'policy': 'drop', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'} ['firewall-changed']
pending timers (seconds from now): [-2, 596]
REAL_OBJECT_CHECK_OK
== v4.3.53 + this commit (0174d8b2)
rules added:    {'policy': 'drop', '0000': 'action=accept', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'}
after the hook: {'policy': 'drop', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'} ['firewall-changed']
pending timers (seconds from now): [-1, 597]
REAL_OBJECT_CHECK_OK
== #999's head + this commit (c6242fa1)
rules added:    {'policy': 'drop', '0000': 'action=accept', '0001': 'action=accept dst4=198.51.100.78/32', '0002': 'action=drop'}
after the hook: {'policy': 'drop', '0000': 'action=accept dst4=198.51.100.78/32', '0001': 'action=drop'} ['firewall-changed']
pending timers (seconds from now): [596]
REAL_OBJECT_CHECK_OK
```

black and pylint:

```text
== 2026-12-14T07:41:10Z black and pylint on the commit (parent e4f81ba169bc5cd467c26ab9cf7f2970497a07af)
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
```

Cherry-pick onto release4.3:

```text
fix on main: d66a54e6d4635a99bb9c6569f887b6e09ff10a4b (parent e4f81ba169bc5cd467c26ab9cf7f2970497a07af)
origin/release4.3 (d092db8b): cherry-pick clean
d66a54e6d4635a99bb9c6569f887b6e09ff10a4b
faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
api/internal: drop expired firewall rules on resume
```

</details>

Written with AI assistance.

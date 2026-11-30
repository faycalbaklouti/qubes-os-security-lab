> Published copies of the traces named on this page: `traces/xsw06.*` is 09-live-preloaded-disposables-keep-old-firewall (`../../../../traces/09-live-preloaded-disposables-keep-old-firewall.txt`) and `traces/dispfw.*` is 10-live-named-disposable-firewall-after-qubesd-restart (`../../../../traces/10-live-named-disposable-firewall-after-qubesd-restart.txt`).

# lab1 summary: is a disposable's firewall rule enforced as configured? (T1 xsw06, T2 dispfw)

LIVE LAB: Qubes OS 4.3.2 on AWS nested KVM (latest + security-testing).
dom0: qubes-core-dom0-4.3.53-1.fc41, qubes-core-admin-client-4.3.36-1.fc41, xen-hypervisor-4.19.6-6.fc41 (booted Xen 4.19.6), kernel 6.18.64-1.qubes.fc41.
sys-firewall (disposable of default-dvm, template fedora-44-xfce): qubes-core-agent-4.3.48-1.fc44, qubes-core-agent-networking-4.3.48-1.fc44.
Lane dir: /srv/qubes-lab/runs/2026-11-30-hostile2/lab1 (listener on the lab host, 127.0.0.1:18080, reached from the qubes as http://10.0.2.2:18080).

| Test | Observable | BEFORE evidence line | AFTER evidence line | Trace files | Result |
|---|---|---|---|---|---|
| T1 xsw06: preloaded disposables of default-dvm after default-dvm's firewall is changed to the single rule `drop` | Request from a new disposable of default-dvm to http://10.0.2.2:18080/<marker>: curl HTTP code, the request line in listener.log, packets on sys-net eth0 | `RESULT xsw06-req1: answered by disp4710, HTTP=200, listener hit: yes (1), sys-net tcpdump lines: 13`; req2 the same through disp4311 (HTTP=200, hit yes); req3 through disp7143 (made after the change): HTTP=000, hit no | `RESULT xsw06-fix1: answered by disp2951, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0`; fix2 (disp8914) and fix3 (disp2710) the same | traces/xsw06.cast, traces/xsw06.txt | REPRODUCED: the 2 disposables preloaded before the change still had `0 accept` (in dom0 and in sys-firewall's QubesDB) and their requests reached the listener. Published workaround (WORKAROUNDS.md section 8 step 2): no effect (wa1, wa2: HTTP=200, hit yes). Corrected form (dom0 preload-dispvm-max 0, wait, back to 2, wait): 0 of 3 requests got out. |
| T2 dispfw: named disposable k2-named (template k2-dvm with the single rule `drop`) after `systemctl restart qubesd` | Request from k2-named to http://10.0.2.2:18080/<marker>: curl HTTP code, listener.log line, sys-net eth0 packets; `qvm-firewall k2-named list` | `RESULT dispfw-after-restart: answered by k2-named, HTTP=200, listener hit: yes (1), sys-net tcpdump lines: 12` (after the restart `qvm-firewall k2-named list` showed `0 accept`; k2-named had no firewall.xml; before the restart the same request was blocked: `RESULT dispfw-base: answered by k2-named, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0`) | `RESULT dispfw-wa: answered by k2-named, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0` (drop rule saved on k2-named itself, firewall.xml present, still `0 drop` after a second restart) | traces/dispfw.cast, traces/dispfw.txt | REPRODUCED for k2-named: after the restart dom0 listed `0 accept` and the request reached the listener. Preload part NOT REPRODUCED: preload disp2024 also listed `0 accept` after the restart, but sys-firewall's QubesDB still held `0000 = action=drop` and the request was blocked (`RESULT dispfw-preload: answered by disp2024, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0`). |

## Notes

1. Lab precondition for T1. This lab had `clockvm` = None (its default value). In that case dom0's `/etc/qubes-rpc/qubes.GetDate` prints nothing (`if clockvm is None: return`). `qubes-sync-time.service` then fails in every new disposable ("Invalid date length (expected 26 or 36 bytes, got 0), aborting!"), systemd reports "degraded", `qubes.WaitForRunningSystem` exits 1, and qubesd removes every preload ("Error on call to 'qubes.WaitForRunningSystem' during preload startup"). The boot-time `qubes-preload-dispvm.service` had failed this way at 18:29 UTC, and again when re-run at 18:50. After `qubes-prefs clockvm sys-net` (the value a default install uses) the same service preloaded 2 disposables in about 40 s. clockvm was put back to None at the end, so preloading in this lab is broken again, as it was found.
2. How T1 reads "which disposable answered and its firewall": each request ran in the background in dom0, and as soon as the disposable printed its name (`qubesdb-read /name`) dom0 printed `qvm-firewall <name> list` while it was still running. Before each run the script also printed, for every preload, the rules that sys-firewall holds for its IP in QubesDB (`/qubes-firewall/<ip>/`): `0000 = action=accept` for preloads made before the change, `0000 = action=drop` for preloads made after it.
3. T1 sequence. The BEFORE run used up the 2 old preloads. So, before the published-workaround run and before the AFTER run, the starting situation was made again (default-dvm reset to accept, 2 new preloads made, default-dvm set back to drop only). This is shown in the trace.
4. Published workaround, run exactly as written in WORKAROUNDS.md section 8 step 2: `qvm-features default-dvm preload-dispvm-max 0 && sleep 2 && qvm-features -D default-dvm preload-dispvm-max`. 30 s later the preload list was unchanged (`disp2430 disp6208`, both still `0 accept`), dom0's `preload-dispvm-max` was still 2, and requests wa1 and wa2 reached the listener. Step 1 of section 8 (the qubes.StartApp sed in templates) is about a different issue and was not applied. The corrected form that worked was: `qvm-features dom0 preload-dispvm-max 0`, wait until default-dvm's `preload-dispvm` list is empty and no preload qube is left, `qvm-features dom0 preload-dispvm-max 2`, then wait for 2 completed preloads. The new preloads (disp2951, disp8914) showed `0 drop` in dom0 and `0000 = action=drop` in sys-firewall.
5. Packet counts in T1. The lines counted for the T1 control, req1, req2, req3, wa1 and wa2 include 1 or 2 lines of an unrelated older connection: retransmitted FIN/RST packets from 10.0.2.2:18080 to 10.0.2.16 port 47390, left over from the delay period in note 7. Without those lines, each request's own packet lines are: control 10, req1 12, req2 11, req3 0, wa1 12, wa2 12, wa3 0, fix1 0, fix2 0, fix3 0. The T2 counts contain no such lines.
6. Every blocked request ended at once with curl exit status 7 (could not connect) and HTTP=000.
7. Lab network glitch and aborted first run. Between 19:17 and 19:24 UTC, requests from qubes behind sys-firewall reached the listener only about 53 s late, while sys-net's own requests were immediate. From 19:25 UTC on, every probe was immediate, and both recordings start with a passing control request from `personal` (HTTP=200, listener hit). The first T1 recording (started 19:17 UTC) also failed to start its capture: the tcpdump command ended in `&`, which qvm-run turns into `&; exit`, a shell syntax error. It was stopped. Its files are kept in aborted/ and are not used as evidence. During it, preload disp85 answered one request (xsw06-req1, no listener hit).
8. T2 preload detail (fact only): after the qubesd restart, `qvm-firewall disp2024 list` printed `0 accept` while sys-firewall's QubesDB still held `0000 = action=drop` for its IP 10.138.7.246, and its request was blocked.
9. Recording method. asciinema 2.4.0 writes nothing to a pipe, so each test ran as `script -qfec "stty cols 160 rows 48; /srv/qubes-lab/.venv/bin/asciinema rec --overwrite -q -c 'bash <lane dir>/poc/<id>.sh' <lane dir>/traces/<id>.cast" /dev/null 2>&1 | tr -d '\r' | tee <lane dir>/traces/<id>.txt`. The .txt is that same output stream with carriage returns removed; the .cast is the raw recording. dom0 output is shown after poc/clean.py removes the serial console's echo of the command line and terminal colour codes.
10. Lane files: poc/ (lib.sh, xsw06.sh, dispfw.sh, reset-t1-start.sh, revert.sh, receipt.sh, clean.py), changes.log, listener.log, setup-t1-rerun.log, evidence/sysnet-xsw06.tcpdump.txt and evidence/sysnet-dispfw.tcpdump.txt (full sys-net captures), revert.log, receipt.txt, aborted/.
11. Not configuration, left as is: `qubes-preload-dispvm.service` was re-run and is now "active (exited)" (it was "failed" before).

## Revert receipt

All changes listed in changes.log were reverted by poc/revert.sh (output in revert.log). Read-back by poc/receipt.sh (receipt.txt): default-dvm has its original single rule `0 accept` and no firewall.xml; dom0 `preload-dispvm-max` is 2 and default-dvm's `preload-dispvm` list is empty (as found, because clockvm is None again); the only DispVMs are sys-firewall and sys-usb; k2-dvm and k2-named are gone; clockvm is back to its default None and sys-net still has `service.clocksync 1`; sys-firewall still has `0 accept`; no lab1 files in dom0 /tmp; no tcpdump on port 18080 in sys-net and its two capture files are deleted (copies in evidence/); nothing listens on port 18080 on the lab host. The /tmp/vpn-*.pcap.txt files and tcpdump pid 6776 in sys-net belong to the VPN lane.

```
2026-11-30T20:05:00Z
$ qvm-firewall default-dvm list; ls -la /var/lib/qubes/appvms/default-dvm/
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
total 8
drwxr-sr-x  2 root qubes 4096 Nov 30 20:03 .
drwxrws--- 16 root qubes 4096 Nov 30 20:04 ..
$ qvm-features dom0 preload-dispvm-max; qvm-features default-dvm | grep preload
2
preload-dispvm   
$ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep DispVM
sys-firewall|DispVM|Running|default-dvm
sys-usb|DispVM|Running|default-dvm
$ qvm-ls --raw-data --fields NAME | grep -E "^k2-" || echo "no k2-* qubes"
no k2-* qubes
$ qubes-prefs | grep -E "^(clockvm|default_netvm|default_dispvm) "; qvm-features sys-net | grep clocksync
clockvm                   D  None
default_dispvm            -  default-dvm
default_netvm             -  sys-firewall
service.clocksync           1
$ qvm-firewall sys-firewall list; ls /tmp/lab1-* 2>&1
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
ls: cannot access '/tmp/lab1-*': No such file or directory
(exit status 2)
$ qvm-run -p -u root sys-net 'pgrep -af "tcp port 18080" || echo "no tcpdump on port 18080"; ls -la /tmp/*.pcap.txt 2>&1'
no tcpdump on port 18080
-rw-r--r--. 1 root root   253 Nov 30 19:31 /tmp/vpn-a12-after-srvdown.pcap.txt
-rw-r--r--. 1 root root   253 Nov 30 19:32 /tmp/vpn-a12-after-stopped.pcap.txt
-rw-r--r--. 1 root root   253 Nov 30 19:30 /tmp/vpn-a12-after-up.pcap.txt
-rw-r--r--. 1 root root   253 Nov 30 19:26 /tmp/vpn-a12-before-srvdown.pcap.txt
-rw-r--r--. 1 root root 12905 Nov 30 19:27 /tmp/vpn-a12-before-stopped.pcap.txt
-rw-r--r--. 1 root root   253 Nov 30 19:25 /tmp/vpn-a12-before-up.pcap.txt
-rw-r--r--. 1 root root   918 Nov 30 19:57 /tmp/vpn-a2r-after-stopped.pcap.txt
-rw-r--r--. 1 root root   253 Nov 30 19:55 /tmp/vpn-a2r-after-up.pcap.txt
-rw-r--r--. 1 root root  5702 Nov 30 19:51 /tmp/vpn-a2r-before-stopped.pcap.txt
-rw-r--r--. 1 root root  1583 Nov 30 19:50 /tmp/vpn-a2r-before-up.pcap.txt
-rw-r--r--. 1 root root   253 Nov 30 19:44 /tmp/vpn-a3-after-stopped.pcap.txt
-rw-r--r--. 1 root root   253 Nov 30 19:42 /tmp/vpn-a3-after-up.pcap.txt
-rw-r--r--. 1 root root   253 Nov 30 19:37 /tmp/vpn-a3-before-stopped.pcap.txt
-rw-r--r--. 1 root root   253 Nov 30 19:36 /tmp/vpn-a3-before-up.pcap.txt
-rw-r--r--. 1 root root 24889 Nov 30 20:05 /tmp/vpn-b-before-sysnet.pcap.txt
-rw-r--r--. 1 root root   253 Nov 30 20:03 /tmp/vpn-b-before-up.pcap.txt
$ pgrep -af '^python3 -u -m http.server 18080' || echo 'no lab1 listener'; ss -ltn | grep ':18080 ' || echo 'nothing listens on port 18080'
no lab1 listener
nothing listens on port 18080
2026-11-30T20:05:23Z
```

LAB1_COMPLETE

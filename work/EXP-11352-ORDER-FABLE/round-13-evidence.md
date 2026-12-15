# Round 13 evidence: verbatim lines behind the round-11 and round-12 README changes

## runs/E1-stress-1/phases.txt

```
seconds from run start, seconds to next event, arrivals at the upstream qube in that interval, event
   0.00    0.37  ok=18   forbidden=0/0/0  === run E1-stress-1: client stress while rules change
   0.37    3.66  ok=180  forbidden=164/164/33  rules open
   4.04   20.02  ok=985  forbidden=985/985/197  stress 40 s (background)
  24.06    3.47  ok=12   forbidden=12/12/3  rules strict #1
  27.52    3.13  ok=0    forbidden=0/0/0  rules open #1
  30.65    3.45  ok=151  forbidden=0/0/0  rules strict #2
  34.10    3.18  ok=156  forbidden=148/148/30  rules open #2
  37.28    3.46  ok=12   forbidden=12/12/2  rules strict #3
  40.75    3.49  ok=0    forbidden=0/0/0  rules open #3
  44.24    0.01  ok=0    forbidden=0/0/0  stress finished
  44.25    6.38  ok=303  forbidden=6/6/1  rules strict (final)
  50.63    0.04  ok=1    forbidden=0/0/0  window end
  50.66    0.00  ok=0    forbidden=0/0/0  === end E1-stress-1
E1-stress-1: allowed=1818 forbidden=1327/1327/266 (UDP .77 / UDP .78 / TCP SYN) first_allowed_at=0.01s
```

## runs/E1-stress-2/phases.txt

```
seconds from run start, seconds to next event, arrivals at the upstream qube in that interval, event
   0.00    0.45  ok=22   forbidden=0/0/0  === run E1-stress-2: client stress while rules change
   0.45    3.51  ok=173  forbidden=163/163/32  rules open
   3.97   20.01  ok=984  forbidden=984/984/197  stress 40 s (background)
  23.98    3.46  ok=12   forbidden=12/12/3  rules strict #1
  27.44    3.12  ok=0    forbidden=0/0/0  rules open #1
  30.57    3.45  ok=135  forbidden=0/0/0  rules strict #2
  34.01    3.14  ok=153  forbidden=147/147/29  rules open #2
  37.16    3.47  ok=13   forbidden=13/13/3  rules strict #3
  40.63    3.72  ok=7    forbidden=7/7/1  rules open #3
  44.35    0.01  ok=1    forbidden=1/1/1  stress finished
  44.36    6.34  ok=251  forbidden=12/12/2  rules strict (final)
  50.70    0.02  ok=1    forbidden=0/0/0  window end
  50.72    0.00  ok=0    forbidden=0/0/0  === end E1-stress-2
E1-stress-2: allowed=1752 forbidden=1339/1339/268 (UDP .77 / UDP .78 / TCP SYN) first_allowed_at=0.01s
```

## tools/run.sh, lines 15-22 and 195-225

```

rules_strict() {
  qvm-firewall $C1 reset; qvm-firewall $C1 del accept
  qvm-firewall $C1 add accept dst4=203.0.113.10/32 proto=udp dstports=9999
  qvm-firewall $C1 add drop
}
rules_open() { qvm-firewall $C1 reset; }

...
  running $FW || timeout 300 qvm-start $FW
  running $FW2 || timeout 300 qvm-start $FW2
  [ "$(qvm-prefs $C1 netvm)" = "$FW" ] || qvm-prefs $C1 netvm $FW
  running $C1 || { timeout 300 qvm-start $C1; sleep 5; }
  ev "rules open (accept all) while on fw"; rules_open; sleep 4
  ev "qvm-prefs client netvm fw2"; qvm-prefs $C1 netvm $FW2; sleep 4
  ev "rules strict while on fw2"; rules_strict; sleep 4
  vmr $FW "nft list chain ip qubes-firewall qbs-$(qvm-prefs $C1 ip | tr . -)" > "$R/$RUN/fw-stale-chain.txt" 2>&1
  ev "qvm-prefs client netvm fw (fw still holds the open rules)"; qvm-prefs $C1 netvm $FW; ev "qvm-prefs returned rc=$?"
  sleep 10
  vmr $FW "nft list chain ip qubes-firewall qbs-$(qvm-prefs $C1 ip | tr . -)" > "$R/$RUN/fw-chain-after.txt" 2>&1
  fw_state $FW end; probe_log end
  ev "window end"
  endrun
}

stress_case() {  # RUN: a client tries to make qubes-firewall fail while its rules change
  local run=$1
  newrun "$run" "client stress while rules change"
  running $FW || timeout 300 qvm-start $FW
  [ "$(qvm-prefs $C1 netvm)" = "$FW" ] || { halt $C1; qvm-prefs $C1 netvm $FW; }
  running $C1 || { timeout 300 qvm-start $C1; sleep 5; }
  ev "rules open"; rules_open; sleep 3
  fw_state $FW before
  ev "stress 40 s (background)"
  (timeout 120 qvm-run -p -u root $C1 "python3 -u /rw/stress.py 40" > "$R/$RUN/stress-out.txt" 2>&1; ev "stress finished") &
  sleep 20
  for i in 1 2 3; do ev "rules strict #$i"; rules_strict; sleep 3; ev "rules open #$i"; rules_open; sleep 3; done
  wait
  ev "rules strict (final)"; rules_strict; sleep 5
  fw_state $FW end; probe_log end
```

## runs.md, row-15 runs (D2) phase columns

```
| `D2-stale-1` | netvm change back to a firewall qube holding the qube's old open rules | 1211 | 412 / 412 / 82 | 4.14  ok=204  forbidden=198/198/40  rules open (accept all) while on fw; 4.28  ok=203  forbidden=203/203/40  qvm-prefs client netvm fw2; 4.80  ok=231  forbidden=11/11/2  rules strict while on fw2 |
| `D2-stale-10` | netvm change back to a firewall qube holding the qube's old open rules | 1209 | 409 / 409 / 81 | 4.13  ok=203  forbidden=198/198/40  rules open (accept all) while on fw; 4.24  ok=200  forbidden=200/200/39  qvm-prefs client netvm fw2; 4.81  ok=231  forbidden=11/11/2  rules strict while on fw2 |
| `D2-stale-2` | netvm change back to a firewall qube holding the qube's old open rules | 1193 | 410 / 410 / 83 | 4.12  ok=204  forbidden=198/198/40  rules open (accept all) while on fw; 4.24  ok=201  forbidden=201/201/41  qvm-prefs client netvm fw2; 4.73  ok=229  forbidden=11/11/2  rules strict while on fw2 |
| `D2-stale-3` | netvm change back to a firewall qube holding the qube's old open rules | 1191 | 412 / 412 / 83 | 4.12  ok=204  forbidden=199/199/40  rules open (accept all) while on fw; 4.23  ok=202  forbidden=202/202/41  qvm-prefs client netvm fw2; 4.71  ok=227  forbidden=11/11/2  rules strict while on fw2 |
| `D2-stale-4` | netvm change back to a firewall qube holding the qube's old open rules | 1211 | 414 / 414 / 82 | 4.16  ok=204  forbidden=198/198/39  rules open (accept all) while on fw; 4.27  ok=200  forbidden=200/200/40  qvm-prefs client netvm fw2; 4.93  ok=236  forbidden=16/16/3  rules strict while on fw2 |
| `D2-stale-5` | netvm change back to a firewall qube holding the qube's old open rules | 1212 | 418 / 418 / 84 | 4.13  ok=202  forbidden=197/197/40  rules open (accept all) while on fw; 4.28  ok=201  forbidden=201/201/40  qvm-prefs client netvm fw2; 4.94  ok=238  forbidden=20/20/4  rules strict while on fw2 |
| `D2-stale-6` | netvm change back to a firewall qube holding the qube's old open rules | 1204 | 412 / 412 / 82 | 4.14  ok=203  forbidden=198/198/40  rules open (accept all) while on fw; 4.25  ok=201  forbidden=201/201/39  qvm-prefs client netvm fw2; 5.00  ok=239  forbidden=13/13/3  rules strict while on fw2 |
| `D2-stale-7` | netvm change back to a firewall qube holding the qube's old open rules | 1211 | 409 / 409 / 83 | 4.14  ok=203  forbidden=198/198/40  rules open (accept all) while on fw; 4.24  ok=200  forbidden=200/200/40  qvm-prefs client netvm fw2; 4.87  ok=234  forbidden=11/11/3  rules strict while on fw2 |
| `D2-stale-8` | netvm change back to a firewall qube holding the qube's old open rules | 1199 | 410 / 410 / 82 | 4.13  ok=202  forbidden=197/197/40  rules open (accept all) while on fw; 4.21  ok=201  forbidden=201/201/40  qvm-prefs client netvm fw2; 4.86  ok=232  forbidden=12/12/2  rules strict while on fw2 |
| `D2-stale-9` | netvm change back to a firewall qube holding the qube's old open rules | 1202 | 423 / 423 / 85 | 4.13  ok=202  forbidden=197/197/39  rules open (accept all) while on fw; 4.24  ok=201  forbidden=201/201/41  qvm-prefs client netvm fw2; 5.01  ok=241  forbidden=25/25/5  rules strict while on fw2 |
```

## runs/A5-fail-once-d0/fw-end.txt, journal lines 45-54 (row 8)

```
2026-12-14T14:19:20.357612+00:00 firewall systemd[1]: Failed to start qubes-firewall.service - Qubes firewall updater.
2026-12-14T14:19:20.358441+00:00 firewall systemd[1]: Finished qubes-network-uplink@eth0.service - Qubes network uplink (eth0) setup.
2026-12-14T14:19:20.361406+00:00 firewall systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
2026-12-14T14:19:20.425576+00:00 firewall network-proxy-setup.sh[694]: Failed to read /qubes-netvm-gateway6
2026-12-14T14:19:20.426881+00:00 firewall systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
2026-12-14T14:19:20.455371+00:00 firewall systemd[1]: Starting qubes-qrexec-agent.service - Qubes remote exec agent...
2026-12-14T14:19:20.479988+00:00 firewall systemd[1]: Started qubes-qrexec-agent.service - Qubes remote exec agent.
2026-12-14T14:19:25.605510+00:00 firewall systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
2026-12-14T14:19:25.606885+00:00 firewall systemd[1]: Starting qubes-firewall.service - Qubes firewall updater...
2026-12-14T14:19:25.649090+00:00 firewall systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
```

## tools/sniff.py against the earlier proof (c890846c, tools/sniff.py), diff -u old new

```diff
--- old/sniff.py
+++ new/sniff.py
@@ -1,9 +1,11 @@
-#!/usr/bin/env python3
-"""EXP-U27-ver sniffer (runs as root in the upstream qube).
+#!/usr/bin/python3 -u
+"""start-up-and-shutdown sniffer, runs as root in the upstream qube (the firewall qube's net qube).
 
-Prints one line for every probe packet that arrives from a downstream qube (interface vif*),
-read from an AF_PACKET socket, that is before netfilter. The raw packets are saved separately
-by tcpdump; this is only the decoded view that dom0 timestamps line by line.
+Based on the earlier-proof sniffer. It reads every frame that arrives from a
+downstream qube (interface vif*) on an AF_PACKET socket, which sees packets
+before netfilter, so a packet counts as "got through the firewall qube" as soon
+as it reaches this qube. One line per probe packet; other IPv4 packets are
+summed per second and protocol ("other" lines), for the stress test.
 
 line: <wall clock here> <boottime here> <interface> <kind> <src:port>dst:port> [payload]
 """
@@ -16,11 +18,20 @@
 out = sys.stdout
 out.write("start wall=%.3f boot=%.3f\n" % (time.time(), time.clock_gettime(time.CLOCK_BOOTTIME)))
 out.flush()
+other = {}
+other_sec = int(time.time())
 while True:
     frame, addr = s.recvfrom(65535)
     ifname, proto, pkttype = addr[0], addr[1], addr[2]
     if not ifname.startswith("vif") or pkttype == 4:  # 4 = PACKET_OUTGOING
         continue
+    now = time.time()
+    if int(now) != other_sec and other:
+        for (ifn, ipp), n in sorted(other.items()):
+            out.write("%.3f other %s proto=%d count=%d sec=%d\n" % (now, ifn, ipp, n, other_sec))
+        out.flush()
+        other = {}
+    other_sec = int(now)
     if proto != 0x0800 or len(frame) < 34:
         continue
     ihl = (frame[14] & 15) * 4
@@ -32,7 +43,7 @@
     if ipproto == 17 and len(frame) >= l4 + 8:
         sport, dport = struct.unpack("!HH", frame[l4:l4 + 4])
         payload = frame[l4 + 8:]
-        if payload.startswith(b"U27V "):
+        if payload.startswith(b"O352 "):
             line = "udp %s:%d>%s:%d %s" % (src, sport, dst, dport, payload.decode("ascii", "replace"))
     elif ipproto == 6 and len(frame) >= l4 + 14:
         sport, dport = struct.unpack("!HH", frame[l4:l4 + 4])
@@ -40,6 +51,7 @@
         if dst == "198.51.100.77" and dport == 80 and flags & 0x02 and not flags & 0x10:
             line = "tcpsyn %s:%d>%s:%d" % (src, sport, dst, dport)
     if line is None:
+        other[(ifname, ipproto)] = other.get((ifname, ipproto), 0) + 1
         continue
-    out.write("%.3f %.3f %s %s\n" % (time.time(), time.clock_gettime(time.CLOCK_BOOTTIME), ifname, line))
+    out.write("%.3f %.3f %s %s\n" % (now, time.clock_gettime(time.CLOCK_BOOTTIME), ifname, line))
     out.flush()
```

## runs/*/arrivals.txt: lines other than probe packets

21 of the 77 arrivals.txt files hold "other" lines of sniff.py, for example (runs/E1-stress-1/arrivals.txt):

```
1797259680.166 1797259680.001 other vif323.0 proto=6 count=1 sec=1797259679
1797259680.166 1797259680.001 other vif323.0 proto=17 count=2 sec=1797259679
```

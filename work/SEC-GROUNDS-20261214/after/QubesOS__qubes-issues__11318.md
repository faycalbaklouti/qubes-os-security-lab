### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41.noarch`).

### Brief summary

Named disposables created from a firewalled disposable template silently lose their inherited firewall rules (reverting to default `0 accept`) after a `qubesd` restart, host reboot, or backup restore.

The firewall is enforced in sys-firewall, outside the qube, so a user can give a disposable template a `drop` rule to keep its disposables offline or restricted, for example for opening untrusted files. After one of these events, software in such a named disposable has full network access, and nothing warns the user. In the run below (nested 4.3.2 lab), a named disposable whose template's only rule is `drop` showed `0 accept` after a `qubesd` restart and reached a server outside Qubes.

`DispVM.__init__()` clones `template.firewall` in memory before `/var/lib/qubes/appvms/<name>/` exists on disk, and `on_domain_create_on_disk()` never saves `firewall.xml`. Because `firewall.xml` is never written, reloading `qubesd` restores default `0 accept` rules and `qvm-backup` omits the firewall configuration.

### Steps to reproduce

In `dom0`:
```sh
qvm-create --template fedora-44-xfce --label red --property template_for_dispvms=True fw-dvm
qvm-firewall fw-dvm reset
qvm-firewall fw-dvm add drop && qvm-firewall fw-dvm del --rule-no 0
qvm-create --class DispVM --template fw-dvm --label red fw-named

qvm-firewall fw-named list                        # shows '0 drop'
ls -l /var/lib/qubes/appvms/fw-named/firewall.xml # missing on disk
sudo systemctl restart qubesd
qvm-firewall fw-named list                        # reverts to '0 accept'
```

### Expected behavior

Named disposables write their inherited non-default `firewall.xml` on creation so custom rules survive `qubesd` restarts, reboots, and backups.

### Actual behavior

`firewall.xml` is missing on disk and `fw-named` reverts to `0 accept` after `qubesd` restarts.

### Additional information

PR: https://github.com/QubesOS/qubes-core-admin/pull/1000

Observed on Qubes OS 4.3.2 (nested KVM lab, same packages as above). `k2-named` is a named disposable of `k2-dvm`, whose only rule is `drop`. Excerpt of the before run:

```text
$ qvm-firewall k2-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ ls -la /var/lib/qubes/appvms/k2-named/
total 8
drwxr-sr-x  2 root qubes 4096 Nov 30 19:53 .
drwxrws--- 20 root qubes 4096 Nov 30 19:53 ..
$ systemctl restart qubesd
$ qvm-firewall k2-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
$ qvm-run -p k2-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-after-restart'
HTTP=200
```

Before the restart the same request returned `HTTP=000`. After the restart it reached the listener outside Qubes and showed 12 packets on sys-net's uplink. With the fix installed, `firewall.xml` is written when the disposable is created and the `drop` rule is still listed and enforced after `systemctl restart qubesd` (that run used an earlier version of the PR).

Full traces (verbatim; only lab host names removed):

<details><summary>Before: live run on Qubes OS 4.3.2, named disposable after qubesd restart</summary>

```text
LIVE LAB: Qubes OS 4.3.2 on AWS nested KVM (latest + security-testing)
$ rpm -q qubes-core-dom0 qubes-core-admin-client xen-hypervisor kernel
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen-hypervisor-4.19.6-6.fc41.x86_64
kernel-6.18.51-1.qubes.fc41.x86_64
kernel-6.18.63-1.qubes.fc41.x86_64
kernel-6.18.64-1.qubes.fc41.x86_64
$ xl info | grep -E 'xen_version|xen_extra'
xen_extra              : .6
xen_version            : 4.19.6
$ uname -r
6.18.64-1.qubes.fc41.x86_64
$ qvm-run -p sys-firewall 'rpm -q qubes-core-agent qubes-core-agent-networking'
qubes-core-agent-4.3.48-1.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.fc44.noarch

# T2 (dispfw): a disposable gets a copy of its disposable template's firewall rules when it is
# created. Here the template k2-dvm has the single rule 'drop'. Is that rule still enforced for
# the named disposable k2-named after qubesd (the dom0 management daemon) restarts?
# A request got out when curl prints HTTP=200 and the request shows up in listener.log on the
# lab host; tcpdump on sys-net's uplink (eth0) shows its packets.

--- Setup: listener on the lab host, tcpdump on sys-net's uplink, positive control from personal
# lab host (outside Qubes):
$ pgrep -af 'http.server 18080'
469521 python3 -u -m http.server 18080 --bind 127.0.0.1 --directory /srv/qubes-lab/runs/2026-11-30-hostile2/lab1/www
$ qvm-run -p -u root sys-net 'nohup tcpdump -n -l -i eth0 "tcp port 18080" > /tmp/dispfw.pcap.txt 2>&1 < /dev/null & echo "tcpdump started as pid $!"'
tcpdump started as pid 5553
$ qvm-run -p -u root sys-net 'pgrep -a tcpdump; cat /tmp/dispfw.pcap.txt'
3202 tcpdump -n -l -i eth0 tcp port 18080
5553 tcpdump -n -l -i eth0 tcp port 18080
dropped privs to tcpdump
tcpdump: verbose output suppressed, use -v[v]... for full protocol decode
listening on eth0, link-type EN10MB (Ethernet), snapshot length 262144 bytes

--- request dispfw-control from personal
$ qvm-run -p -u root sys-net 'wc -l < /tmp/dispfw.pcap.txt'
3
$ qvm-run -p personal 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-control'
HTTP=200
# lab host (outside Qubes): requests for /dispfw-control that reached the listener
$ grep -aF 'GET /dispfw-control ' /srv/qubes-lab/runs/2026-11-30-hostile2/lab1/listener.log
127.0.0.1 - - [30/Nov/2026 19:52:09] "GET /dispfw-control HTTP/1.1" 200 -
listener hits for /dispfw-control: 1
$ qvm-run -p -u root sys-net 'tail -n +4 /tmp/dispfw.pcap.txt'
19:52:09.265295 IP 10.0.2.16.33430 > 10.0.2.2.18080: Flags [S], seq 1429847905, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
19:52:09.266583 IP 10.0.2.2.18080 > 10.0.2.16.33430: Flags [S.], seq 3814024705, ack 1429847906, win 65535, options [mss 1460], length 0
19:52:09.276253 IP 10.0.2.16.33430 > 10.0.2.2.18080: Flags [.], ack 1, win 64240, length 0
19:52:09.278767 IP 10.0.2.16.33430 > 10.0.2.2.18080: Flags [P.], seq 1:93, ack 1, win 64240, length 92
19:52:09.280121 IP 10.0.2.2.18080 > 10.0.2.16.33430: Flags [.], ack 93, win 65535, length 0
19:52:09.280123 IP 10.0.2.2.18080 > 10.0.2.16.33430: Flags [P.], seq 1:200, ack 93, win 65535, length 199
19:52:09.280123 IP 10.0.2.2.18080 > 10.0.2.16.33430: Flags [P.], seq 200:203, ack 93, win 65535, length 3
19:52:09.280123 IP 10.0.2.2.18080 > 10.0.2.16.33430: Flags [F.], seq 203, ack 93, win 65535, length 0
19:52:09.286724 IP 10.0.2.16.33430 > 10.0.2.2.18080: Flags [.], ack 200, win 64041, length 0
19:52:09.286872 IP 10.0.2.16.33430 > 10.0.2.2.18080: Flags [.], ack 203, win 64038, length 0
19:52:09.288068 IP 10.0.2.16.33430 > 10.0.2.2.18080: Flags [F.], seq 93, ack 204, win 64038, length 0
19:52:09.289263 IP 10.0.2.2.18080 > 10.0.2.16.33430: Flags [.], ack 94, win 65535, length 0
sys-net tcpdump lines for this request: 12
RESULT dispfw-control: answered by personal, HTTP=200, listener hit: yes (1), sys-net tcpdump lines: 12

--- Step 1: disposable template k2-dvm whose only firewall rule is drop, and the named disposable k2-named
$ qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm=sys-firewall --property template_for_dispvms=True k2-dvm
$ qvm-firewall k2-dvm add drop
$ qvm-firewall k2-dvm del --rule-no 0
$ qvm-firewall k2-dvm list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ qvm-create --class DispVM --template k2-dvm --label red k2-named
$ qvm-prefs k2-named template; qvm-prefs k2-named netvm; qvm-prefs k2-named auto_cleanup
k2-dvm
sys-firewall
False
$ qvm-firewall k2-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ ls -la /var/lib/qubes/appvms/k2-dvm/ /var/lib/qubes/appvms/k2-named/
/var/lib/qubes/appvms/k2-dvm/:
total 12
drwxr-sr-x  2 root qubes 4096 Nov 30 19:52 .
drwxrws--- 20 root qubes 4096 Nov 30 19:53 ..
-rw-rw-r--  1 root qubes  166 Nov 30 19:52 firewall.xml

/var/lib/qubes/appvms/k2-named/:
total 8
drwxr-sr-x  2 root qubes 4096 Nov 30 19:53 .
drwxrws--- 20 root qubes 4096 Nov 30 19:53 ..

--- Step 2: baseline before any qubesd restart
$ qvm-start k2-named

--- request dispfw-base from k2-named
$ qvm-run -p -u root sys-net 'wc -l < /tmp/dispfw.pcap.txt'
15
$ qvm-run -p k2-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-base'
HTTP=000
(exit status 7)
# lab host (outside Qubes): requests for /dispfw-base that reached the listener
$ grep -aF 'GET /dispfw-base ' /srv/qubes-lab/runs/2026-11-30-hostile2/lab1/listener.log
listener hits for /dispfw-base: 0
$ qvm-run -p -u root sys-net 'tail -n +16 /tmp/dispfw.pcap.txt'
sys-net tcpdump lines for this request: 0
RESULT dispfw-base: answered by k2-named, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0
$ qvm-shutdown --wait k2-named
# Preloaded disposables of default-dvm (made in T1 after default-dvm got its single drop rule), before the restart:
$ qvm-firewall default-dvm list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ echo "preload-dispvm=[$(qvm-features default-dvm preload-dispvm)]"; for d in $(qvm-features default-dvm preload-dispvm); do ip=$(qvm-prefs $d ip); echo "== $d: state=$(qvm-ls --raw-data --fields STATE $d) netvm=$(qvm-prefs $d netvm) ip=$ip completed=$(qvm-features $d preload-dispvm-completed 2>/dev/null)"; qvm-firewall $d list; r=$(qvm-run -p -u root sys-firewall "qubesdb-multiread /qubes-firewall/$ip/"); echo "sys-firewall QubesDB /qubes-firewall/$ip/:"; if [ -n "$r" ]; then echo "$r"; else echo "(no entries)"; fi; done
preload-dispvm=[disp2024 disp4885]
== disp2024: state=Paused netvm=sys-firewall ip=10.138.7.246 completed=1
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
sys-firewall QubesDB /qubes-firewall/10.138.7.246/:
0000 = action=drop
policy = drop
== disp4885: state=Paused netvm=sys-firewall ip=10.138.19.59 completed=1
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
sys-firewall QubesDB /qubes-firewall/10.138.19.59/:
0000 = action=drop
policy = drop

=== BEFORE: restart qubesd, then start k2-named again and repeat the request
Observable: k2-named's firewall list after the restart, HTTP code, listener hit, sys-net packet lines
$ systemctl restart qubesd
$ s=$SECONDS; for i in $(seq 1 90); do qvm-ls >/dev/null 2>&1 && break; sleep 2; done; echo "qvm-ls works again after $((SECONDS-s)) s"
qvm-ls works again after 0 s
$ qvm-firewall k2-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
$ ls -la /var/lib/qubes/appvms/k2-named/
total 8
drwxr-sr-x  2 root qubes 4096 Nov 30 19:53 .
drwxrws--- 20 root qubes 4096 Nov 30 19:53 ..
$ qvm-start k2-named

--- request dispfw-after-restart from k2-named
$ qvm-run -p -u root sys-net 'wc -l < /tmp/dispfw.pcap.txt'
15
$ qvm-run -p k2-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-after-restart'
HTTP=200
# lab host (outside Qubes): requests for /dispfw-after-restart that reached the listener
$ grep -aF 'GET /dispfw-after-restart ' /srv/qubes-lab/runs/2026-11-30-hostile2/lab1/listener.log
127.0.0.1 - - [30/Nov/2026 19:57:44] "GET /dispfw-after-restart HTTP/1.1" 200 -
listener hits for /dispfw-after-restart: 1
$ qvm-run -p -u root sys-net 'tail -n +16 /tmp/dispfw.pcap.txt'
19:57:44.899663 IP 10.0.2.16.36972 > 10.0.2.2.18080: Flags [S], seq 566939898, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
19:57:44.901950 IP 10.0.2.2.18080 > 10.0.2.16.36972: Flags [S.], seq 3849288705, ack 566939899, win 65535, options [mss 1460], length 0
19:57:44.908034 IP 10.0.2.16.36972 > 10.0.2.2.18080: Flags [.], ack 1, win 64240, length 0
19:57:44.910280 IP 10.0.2.16.36972 > 10.0.2.2.18080: Flags [P.], seq 1:99, ack 1, win 64240, length 98
19:57:44.910854 IP 10.0.2.2.18080 > 10.0.2.16.36972: Flags [.], ack 99, win 65535, length 0
19:57:44.911328 IP 10.0.2.2.18080 > 10.0.2.16.36972: Flags [P.], seq 1:200, ack 99, win 65535, length 199
19:57:44.911329 IP 10.0.2.2.18080 > 10.0.2.16.36972: Flags [P.], seq 200:203, ack 99, win 65535, length 3
19:57:44.911329 IP 10.0.2.2.18080 > 10.0.2.16.36972: Flags [F.], seq 203, ack 99, win 65535, length 0
19:57:44.915066 IP 10.0.2.16.36972 > 10.0.2.2.18080: Flags [.], ack 200, win 64041, length 0
19:57:44.915494 IP 10.0.2.16.36972 > 10.0.2.2.18080: Flags [.], ack 203, win 64038, length 0
19:57:44.919432 IP 10.0.2.16.36972 > 10.0.2.2.18080: Flags [F.], seq 99, ack 204, win 64038, length 0
19:57:44.920138 IP 10.0.2.2.18080 > 10.0.2.16.36972: Flags [.], ack 100, win 65535, length 0
sys-net tcpdump lines for this request: 12
RESULT dispfw-after-restart: answered by k2-named, HTTP=200, listener hit: yes (1), sys-net tcpdump lines: 12

# Preloaded disposables of default-dvm after the restart (default-dvm itself still has only drop):
$ qvm-firewall default-dvm list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ echo "preload-dispvm=[$(qvm-features default-dvm preload-dispvm)]"; for d in $(qvm-features default-dvm preload-dispvm); do ip=$(qvm-prefs $d ip); echo "== $d: state=$(qvm-ls --raw-data --fields STATE $d) netvm=$(qvm-prefs $d netvm) ip=$ip completed=$(qvm-features $d preload-dispvm-completed 2>/dev/null)"; qvm-firewall $d list; r=$(qvm-run -p -u root sys-firewall "qubesdb-multiread /qubes-firewall/$ip/"); echo "sys-firewall QubesDB /qubes-firewall/$ip/:"; if [ -n "$r" ]; then echo "$r"; else echo "(no entries)"; fi; done
preload-dispvm=[disp2024 disp4885]
== disp2024: state=Paused netvm=sys-firewall ip=10.138.7.246 completed=1
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
sys-firewall QubesDB /qubes-firewall/10.138.7.246/:
0000 = action=drop
policy = drop
== disp4885: state=Paused netvm=sys-firewall ip=10.138.19.59 completed=1
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
sys-firewall QubesDB /qubes-firewall/10.138.19.59/:
0000 = action=drop
policy = drop

--- request dispfw-preload from a new disposable of default-dvm
$ qvm-run -p -u root sys-net 'wc -l < /tmp/dispfw.pcap.txt'
27
$ qvm-run --dispvm=default-dvm -p 'qubesdb-read /name; curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-preload' > /tmp/lab1-dispfw-preload.out 2>&1 & p=$!; until [ -s /tmp/lab1-dispfw-preload.out ] || ! kill -0 $p 2>/dev/null; do sleep 0.1; done; d=$(head -n1 /tmp/lab1-dispfw-preload.out); echo "firewall of $d while it answers:"; qvm-firewall "$d" list; wait $p; echo "request exit status: $?"; echo 'request output:'; cat /tmp/lab1-dispfw-preload.out; rm -f /tmp/lab1-dispfw-preload.out
firewall of disp2024 while it answers:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
request exit status: 7
request output:
disp2024
HTTP=000
# lab host (outside Qubes): requests for /dispfw-preload that reached the listener
$ grep -aF 'GET /dispfw-preload ' /srv/qubes-lab/runs/2026-11-30-hostile2/lab1/listener.log
listener hits for /dispfw-preload: 0
$ qvm-run -p -u root sys-net 'tail -n +28 /tmp/dispfw.pcap.txt'
sys-net tcpdump lines for this request: 0
RESULT dispfw-preload: answered by disp2024, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0

BEFORE observable:
  RESULT dispfw-after-restart: answered by k2-named, HTTP=200, listener hit: yes (1), sys-net tcpdump lines: 12
  RESULT dispfw-preload: answered by disp2024, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0

=== AFTER (workaround): save the drop rule on k2-named itself, then restart qubesd again
Observable: k2-named's firewall list after the second restart, HTTP code, listener hit, sys-net packet lines
$ qvm-shutdown --wait k2-named
$ qvm-firewall k2-named reset
$ qvm-firewall k2-named add drop
$ qvm-firewall k2-named del --rule-no 0
$ qvm-firewall k2-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ ls -la /var/lib/qubes/appvms/k2-named/
total 12
drwxr-sr-x  2 root qubes 4096 Nov 30 19:59 .
drwxrws--- 20 root qubes 4096 Nov 30 19:58 ..
-rw-rw-r--  1 root qubes  166 Nov 30 19:59 firewall.xml
$ cat /var/lib/qubes/appvms/k2-named/firewall.xml
<firewall version="2">
  <rules>
    <rule>
      <properties>
        <property name="action">drop</property>
      </properties>
    </rule>
  </rules>
</firewall>
$ systemctl restart qubesd
$ s=$SECONDS; for i in $(seq 1 90); do qvm-ls >/dev/null 2>&1 && break; sleep 2; done; echo "qvm-ls works again after $((SECONDS-s)) s"
qvm-ls works again after 1 s
$ qvm-firewall k2-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ qvm-start k2-named

--- request dispfw-wa from k2-named
$ qvm-run -p -u root sys-net 'wc -l < /tmp/dispfw.pcap.txt'
27
$ qvm-run -p k2-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-wa'
HTTP=000
(exit status 7)
# lab host (outside Qubes): requests for /dispfw-wa that reached the listener
$ grep -aF 'GET /dispfw-wa ' /srv/qubes-lab/runs/2026-11-30-hostile2/lab1/listener.log
listener hits for /dispfw-wa: 0
$ qvm-run -p -u root sys-net 'tail -n +28 /tmp/dispfw.pcap.txt'
sys-net tcpdump lines for this request: 0
RESULT dispfw-wa: answered by k2-named, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0
$ qvm-shutdown --wait k2-named

AFTER observable:
  RESULT dispfw-wa: answered by k2-named, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0

--- All requests in this recording
  RESULT dispfw-control: answered by personal, HTTP=200, listener hit: yes (1), sys-net tcpdump lines: 12
  RESULT dispfw-base: answered by k2-named, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0
  RESULT dispfw-after-restart: answered by k2-named, HTTP=200, listener hit: yes (1), sys-net tcpdump lines: 12
  RESULT dispfw-preload: answered by disp2024, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0
  RESULT dispfw-wa: answered by k2-named, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0
# k2-dvm, k2-named and every other change are removed or reverted next (changes.log).
END OF RECORDING dispfw
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/10-live-named-disposable-firewall-after-qubesd-restart.txt

</details>

<details><summary>After: live run with the fix installed (all four firewall fixes)</summary>

This post-fix run tested an earlier version of the fix; the linked PR has changed since.

```text
=== [LIVE WAVE-1 POST-FIX VERIFICATION (#11318, #11319, #11320, #11321) ON QUBES 4.3.2] ===
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-desktop-linux-common-4.3.1-1.fc41.noarch
92d37b3a8f5a7c9c49cedbe1f63f2334d39794b4a0b3619f4e37481bf6e909a4  /usr/lib/python3.13/site-packages/qubes/firewall.py
b627f8a22ae0fc0b5b53a948801fad8f9857dd14db23fdcbc923c1adbd377366  /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
825008409e0dff1d9cbec5177bbb510bc2be47e569808e0465755c46c260d57a  /usr/lib/python3.13/site-packages/qubes/vm/mix/net.py
=== [TEST 1: #11318 NAMED DISPOSABLE FIREWALL PERSISTENCE ACROSS qubesd RESTART] ===
DVM template rules:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
-rw-rw-r-- 1 root qubes 166 Dec  3 05:33 /var/lib/qubes/appvms/live-11318-named/firewall.xml
Named DispVM rules AFTER systemctl restart qubesd:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
PING 10.137.0.18 (10.137.0.18) 56(84) bytes of data.
From 10.137.0.19 icmp_seq=1 Packet filtered
From 10.137.0.19 icmp_seq=2 Packet filtered

--- 10.137.0.18 ping statistics ---
2 packets transmitted, 0 received, +2 errors, 100% packet loss, time 1004ms

BLOCKED_AFTER_RESTART_OK
```

Tests 2 and 3 of this run belong to #11319 and #11321; they are in the full file.

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt

</details>

Written with AI assistance.

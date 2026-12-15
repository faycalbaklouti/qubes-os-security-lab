### Qubes OS release

R4.3 (`qubes-core-dom0` 4.3.53-1)

### Brief summary

A compromised named disposable can get network access through its net qube after qubesd restarts, even when its disposable template has a firewall rule that drops everything. After the restart, the disposable lists the default `accept` rule instead of the rules it copied from its disposable template. Its net qube applies that rule when the disposable next starts. I tested this with `systemctl restart qubesd`, and the named disposable reached a web server outside Qubes OS on its next start. Disposable templates allow all traffic by default, so only users who restrict traffic on a disposable template are affected.

### Steps to reproduce

Replace `SERVER` with the address of a web server outside Qubes OS that listens on port 18080. In dom0:

1. Create a disposable template whose only firewall rule is `drop`, and create a named disposable from it. Then list the rules of the disposable and the files of both qubes:

   ```sh
   qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm=sys-firewall --property template_for_dispvms=True fw-dvm
   qvm-firewall fw-dvm add drop
   qvm-firewall fw-dvm del --rule-no 0
   qvm-create --class DispVM --template fw-dvm --label red fw-named
   qvm-firewall fw-named list
   ls -la /var/lib/qubes/appvms/fw-dvm/ /var/lib/qubes/appvms/fw-named/
   ```

2. Start `fw-named`, send a request to the server, then shut the disposable down:

   ```sh
   qvm-start fw-named
   qvm-run -p fw-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://SERVER:18080/'
   qvm-shutdown --wait fw-named
   ```

3. Restart qubesd, then list the rules and the files of `fw-named`:

   ```sh
   sudo systemctl restart qubesd
   qvm-firewall fw-named list
   ls -la /var/lib/qubes/appvms/fw-named/
   ```

4. Start `fw-named` and send the request again:

   ```sh
   qvm-start fw-named
   qvm-run -p fw-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://SERVER:18080/'
   ```

### Expected behavior

After the restart, the named disposable still lists the `drop` rule, and the request in step 4 doesn't reach the server.

### Actual behavior

After the restart, the named disposable listed `accept`. Its directory had no `firewall.xml` before or after the restart. Of the requests in steps 2 and 4, only the one after the restart reached the server. Output of steps 2 to 4 in my run, where `SERVER` was 10.0.2.2 and each request used its own path:

```text
$ qvm-run -p fw-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-base'
HTTP=000
[...]
$ qvm-firewall fw-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
[...]
$ qvm-run -p fw-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-after-restart'
HTTP=200
```

### Additional information

qubesd copies the rules of the disposable template before it creates the disposable's directory ([code at v4.3.53](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/dispvm.py#L397)), and it doesn't save them when it creates the directory. So after a restart, qubesd has only the default rule for the disposable.

A reboot restarts qubesd too, so it will probably have the same effect. I didn't test a reboot.

Workaround: set the rules on the named disposable itself with `qvm-firewall`. The end of the trace shows that they then survive a qubesd restart.

Fix: QubesOS/qubes-core-admin#1000. That PR also tests a backup and restore. On the stock package, the restored named disposable still listed `drop` but had no `firewall.xml`. That test didn't check network access.

The trace below is an excerpt of my run ([full file](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/10-live-named-disposable-firewall-after-qubesd-restart.txt)). The trace also shows two preloaded disposables that stayed paused across the restart. They listed `accept` afterwards, but sys-firewall kept their `drop` rule. A request from one of them didn't reach the server. In the output above and in the trace, I changed the qube names to those of the steps. In the trace I also shortened two file paths and wrote `server` for the machine outside Qubes OS.

<details><summary>Trace: stock qubes-core-dom0 4.3.53 on Qubes OS 4.3.2 in a virtual machine, qubesd restarted while the named disposable was shut down</summary>

```text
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
[...]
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
# server (outside Qubes): requests for /dispfw-control that reached the listener
$ grep -aF 'GET /dispfw-control ' listener.log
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

--- Step 1: disposable template fw-dvm whose only firewall rule is drop, and the named disposable fw-named
$ qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm=sys-firewall --property template_for_dispvms=True fw-dvm
$ qvm-firewall fw-dvm add drop
$ qvm-firewall fw-dvm del --rule-no 0
$ qvm-firewall fw-dvm list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ qvm-create --class DispVM --template fw-dvm --label red fw-named
$ qvm-prefs fw-named template; qvm-prefs fw-named netvm; qvm-prefs fw-named auto_cleanup
fw-dvm
sys-firewall
False
$ qvm-firewall fw-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ ls -la /var/lib/qubes/appvms/fw-dvm/ /var/lib/qubes/appvms/fw-named/
/var/lib/qubes/appvms/fw-dvm/:
total 12
drwxr-sr-x  2 root qubes 4096 Nov 30 19:52 .
drwxrws--- 20 root qubes 4096 Nov 30 19:53 ..
-rw-rw-r--  1 root qubes  166 Nov 30 19:52 firewall.xml

/var/lib/qubes/appvms/fw-named/:
total 8
drwxr-sr-x  2 root qubes 4096 Nov 30 19:53 .
drwxrws--- 20 root qubes 4096 Nov 30 19:53 ..

--- Step 2: baseline before any qubesd restart
$ qvm-start fw-named

--- request dispfw-base from fw-named
$ qvm-run -p -u root sys-net 'wc -l < /tmp/dispfw.pcap.txt'
15
$ qvm-run -p fw-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-base'
HTTP=000
(exit status 7)
# server (outside Qubes): requests for /dispfw-base that reached the listener
$ grep -aF 'GET /dispfw-base ' listener.log
listener hits for /dispfw-base: 0
$ qvm-run -p -u root sys-net 'tail -n +16 /tmp/dispfw.pcap.txt'
sys-net tcpdump lines for this request: 0
RESULT dispfw-base: answered by fw-named, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0
$ qvm-shutdown --wait fw-named
[...]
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

=== BEFORE: restart qubesd, then start fw-named again and repeat the request
Observable: fw-named's firewall list after the restart, HTTP code, listener hit, sys-net packet lines
$ systemctl restart qubesd
$ s=$SECONDS; for i in $(seq 1 90); do qvm-ls >/dev/null 2>&1 && break; sleep 2; done; echo "qvm-ls works again after $((SECONDS-s)) s"
qvm-ls works again after 0 s
$ qvm-firewall fw-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
$ ls -la /var/lib/qubes/appvms/fw-named/
total 8
drwxr-sr-x  2 root qubes 4096 Nov 30 19:53 .
drwxrws--- 20 root qubes 4096 Nov 30 19:53 ..
$ qvm-start fw-named

--- request dispfw-after-restart from fw-named
$ qvm-run -p -u root sys-net 'wc -l < /tmp/dispfw.pcap.txt'
15
$ qvm-run -p fw-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-after-restart'
HTTP=200
# server (outside Qubes): requests for /dispfw-after-restart that reached the listener
$ grep -aF 'GET /dispfw-after-restart ' listener.log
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
RESULT dispfw-after-restart: answered by fw-named, HTTP=200, listener hit: yes (1), sys-net tcpdump lines: 12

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
$ qvm-run --dispvm=default-dvm -p 'qubesdb-read /name; curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-preload' > /tmp/dispfw-preload.out 2>&1 & p=$!; until [ -s /tmp/dispfw-preload.out ] || ! kill -0 $p 2>/dev/null; do sleep 0.1; done; d=$(head -n1 /tmp/dispfw-preload.out); echo "firewall of $d while it answers:"; qvm-firewall "$d" list; wait $p; echo "request exit status: $?"; echo 'request output:'; cat /tmp/dispfw-preload.out; rm -f /tmp/dispfw-preload.out
firewall of disp2024 while it answers:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
request exit status: 7
request output:
disp2024
HTTP=000
# server (outside Qubes): requests for /dispfw-preload that reached the listener
$ grep -aF 'GET /dispfw-preload ' listener.log
listener hits for /dispfw-preload: 0
$ qvm-run -p -u root sys-net 'tail -n +28 /tmp/dispfw.pcap.txt'
sys-net tcpdump lines for this request: 0
RESULT dispfw-preload: answered by disp2024, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0

BEFORE observable:
  RESULT dispfw-after-restart: answered by fw-named, HTTP=200, listener hit: yes (1), sys-net tcpdump lines: 12
  RESULT dispfw-preload: answered by disp2024, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0

=== AFTER (workaround): save the drop rule on fw-named itself, then restart qubesd again
Observable: fw-named's firewall list after the second restart, HTTP code, listener hit, sys-net packet lines
$ qvm-shutdown --wait fw-named
$ qvm-firewall fw-named reset
$ qvm-firewall fw-named add drop
$ qvm-firewall fw-named del --rule-no 0
$ qvm-firewall fw-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ ls -la /var/lib/qubes/appvms/fw-named/
total 12
drwxr-sr-x  2 root qubes 4096 Nov 30 19:59 .
drwxrws--- 20 root qubes 4096 Nov 30 19:58 ..
-rw-rw-r--  1 root qubes  166 Nov 30 19:59 firewall.xml
$ cat /var/lib/qubes/appvms/fw-named/firewall.xml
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
$ qvm-firewall fw-named list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ qvm-start fw-named

--- request dispfw-wa from fw-named
$ qvm-run -p -u root sys-net 'wc -l < /tmp/dispfw.pcap.txt'
27
$ qvm-run -p fw-named 'curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/dispfw-wa'
HTTP=000
(exit status 7)
# server (outside Qubes): requests for /dispfw-wa that reached the listener
$ grep -aF 'GET /dispfw-wa ' listener.log
listener hits for /dispfw-wa: 0
$ qvm-run -p -u root sys-net 'tail -n +28 /tmp/dispfw.pcap.txt'
sys-net tcpdump lines for this request: 0
RESULT dispfw-wa: answered by fw-named, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0
$ qvm-shutdown --wait fw-named

AFTER observable:
  RESULT dispfw-wa: answered by fw-named, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 0
```

</details>

Models used: finding by Gemini 4 Carbon, verification by Kimi K3, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5 and Claude Fable 5.2 (title first written by Gemini 4 Neon).

Written with AI assistance.

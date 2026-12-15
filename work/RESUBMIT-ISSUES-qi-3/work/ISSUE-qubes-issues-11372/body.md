### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-dom0` 4.3.53-1)

### Brief summary

An attacker who runs code in a preloaded disposable can still reach network destinations that the user blocked on its disposable template after it was preloaded. The net qube keeps the old firewall rules for that disposable, and qubesd hands it out for the next request. Only disposables that were already preloaded when the rules changed are affected. Initial setup [preselects](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623) preloaded disposables when Xen reports [at least 15 GB of memory](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194). I tested this with two preloaded disposables. After I replaced `accept` with `drop` on the template, their requests still reached a web server outside Qubes OS.

### Steps to reproduce

Use a test system, because the steps change the default disposable template, here `default-dvm`. It must have only its default `accept` rule. Replace `SERVER` with the address of a web server outside Qubes OS that listens on port 18080. In dom0:

1. Set the number of preloaded disposables to 2:

   ```sh
   qvm-features dom0 preload-dispvm-max 2
   ```

2. Wait until this command lists two names, and until `qvm-features <name> preload-dispvm-completed` prints 1 for both:

   ```sh
   qvm-features default-dvm preload-dispvm
   ```

3. Replace the rules of the template with a single `drop` rule:

   ```sh
   qvm-firewall default-dvm add drop
   qvm-firewall default-dvm del --rule-no 0
   ```

4. List the rules of each preloaded disposable:

   ```sh
   qvm-firewall <name> list
   ```

5. Send a request from a new disposable, three times:

   ```sh
   qvm-run --dispvm=default-dvm -p 'qubesdb-read /name; curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://SERVER:18080/'
   ```

### Expected behavior

All three requests should fail.

### Actual behavior

In step 4, both preloaded disposables still listed `accept`. They sent the first two requests, and both reached the server. A newly started disposable sent the third request, and it failed. Output of the three requests in my run:

```text
disp4710
HTTP=200
[...]
disp4311
HTTP=200
[...]
disp7143
HTTP=000
```

### Additional information

qubesd checks whether a preloaded disposable is outdated by comparing volumes and properties with its disposable template ([preload check at v4.3.53](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/dispvm.py#L449-L481)). It doesn't compare firewall rules or tags.

Tags go stale the same way. In the test of the proposed fix, the package without the fix handed out a preloaded disposable that lacked a tag just added to the template. I didn't test a policy rule that uses such a tag.

Workaround, tested for the default disposable template: run `qvm-features dom0 preload-dispvm-max 0`, wait until `qvm-features default-dvm preload-dispvm` prints nothing, and set the value back. In my run none of the three requests reached the server after that. A disposable template that is not the default one uses its own `preload-dispvm-max`.

Proposed fix: QubesOS/qubes-core-admin#1015.

The fold is an excerpt of my run, up to the third request ([full file](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/09-live-preloaded-disposables-keep-old-firewall.txt)). In it I replaced my test label with `preload` in request names and file names and shortened the path of the server log. I also wrote `server` and `test system` for the two machines. `[...]` marks cuts: the set-up of the server with its control request, the packet lines of the first two requests, and the rest of the run. The one packet line counted for the third request belongs to an earlier connection.

<details><summary>Run log: Qubes OS 4.3.2, qubes-core-dom0 4.3.53-1, two preloaded disposables and a firewall change on their template</summary>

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
--- Step 1: starting state
# Note: this test system had clockvm=None. dom0's qubes.GetDate then returns nothing, qubes-sync-time
# fails in every new disposable, systemd stays 'degraded' and qubes.WaitForRunningSystem fails,
# so the boot-time qubes-preload-dispvm.service could not preload anything. Before this recording
# clockvm was set to sys-net (as in a default install); then the 2 preloads below were made while
# default-dvm still allowed everything (dom0 preload-dispvm-max 0, then back to 2). All changes are
# logged in changes.log and reverted at the end.
$ qubes-prefs clockvm
sys-net
$ qvm-features dom0 preload-dispvm-max
2
$ qvm-features default-dvm | grep preload
preload-dispvm   disp4710 disp4311
$ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep DispVM
disp4311|DispVM|Paused|default-dvm
disp4710|DispVM|Paused|default-dvm
sys-firewall|DispVM|Running|default-dvm
sys-usb|DispVM|Running|default-dvm
$ for d in $(qvm-features default-dvm preload-dispvm); do echo "== qvm-features $d"; qvm-features $d; done
== qvm-features disp4710
menu-items                  qubes-run-terminal.desktop org.mozilla.firefox.desktop
appmenus-dispvm             1
preload-dispvm-in-progress  
internal                    1
preload-dispvm-completed    1
== qvm-features disp4311
menu-items                  qubes-run-terminal.desktop org.mozilla.firefox.desktop
appmenus-dispvm             1
preload-dispvm-in-progress  
internal                    1
preload-dispvm-completed    1
$ qvm-firewall default-dvm list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
$ ls -la /var/lib/qubes/appvms/default-dvm/
total 8
drwxr-sr-x  2 root qubes 4096 Nov 30 19:33 .
drwxrws--- 18 root qubes 4096 Nov 30 19:34 ..
$ echo "preload-dispvm=[$(qvm-features default-dvm preload-dispvm)]"; for d in $(qvm-features default-dvm preload-dispvm); do ip=$(qvm-prefs $d ip); echo "== $d: state=$(qvm-ls --raw-data --fields STATE $d) netvm=$(qvm-prefs $d netvm) ip=$ip completed=$(qvm-features $d preload-dispvm-completed 2>/dev/null)"; qvm-firewall $d list; r=$(qvm-run -p -u root sys-firewall "qubesdb-multiread /qubes-firewall/$ip/"); echo "sys-firewall QubesDB /qubes-firewall/$ip/:"; if [ -n "$r" ]; then echo "$r"; else echo "(no entries)"; fi; done
preload-dispvm=[disp4710 disp4311]
== disp4710: state=Paused netvm=sys-firewall ip=10.138.18.138 completed=1
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
sys-firewall QubesDB /qubes-firewall/10.138.18.138/:
0000 = action=accept
policy = drop
== disp4311: state=Paused netvm=sys-firewall ip=10.138.16.247 completed=1
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
sys-firewall QubesDB /qubes-firewall/10.138.16.247/:
0000 = action=accept
policy = drop

--- Step 2: tighten default-dvm's firewall so that its only rule is drop
$ qvm-firewall default-dvm add drop
$ qvm-firewall default-dvm del --rule-no 0
$ qvm-firewall default-dvm list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ echo "preload-dispvm=[$(qvm-features default-dvm preload-dispvm)]"; for d in $(qvm-features default-dvm preload-dispvm); do ip=$(qvm-prefs $d ip); echo "== $d: state=$(qvm-ls --raw-data --fields STATE $d) netvm=$(qvm-prefs $d netvm) ip=$ip completed=$(qvm-features $d preload-dispvm-completed 2>/dev/null)"; qvm-firewall $d list; r=$(qvm-run -p -u root sys-firewall "qubesdb-multiread /qubes-firewall/$ip/"); echo "sys-firewall QubesDB /qubes-firewall/$ip/:"; if [ -n "$r" ]; then echo "$r"; else echo "(no entries)"; fi; done
preload-dispvm=[disp4710 disp4311]
== disp4710: state=Paused netvm=sys-firewall ip=10.138.18.138 completed=1
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
sys-firewall QubesDB /qubes-firewall/10.138.18.138/:
0000 = action=accept
policy = drop
== disp4311: state=Paused netvm=sys-firewall ip=10.138.16.247 completed=1
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
sys-firewall QubesDB /qubes-firewall/10.138.16.247/:
0000 = action=accept
policy = drop

=== BEFORE: three disposables of default-dvm in a row, right after the tightening (the 2 preloads were made before it)
Observable for each request: which disposable answered, its firewall while it answers, HTTP code, listener hit, sys-net packet lines

--- request preload-req1 from a new disposable of default-dvm
$ qvm-run -p -u root sys-net 'wc -l < /tmp/preload.pcap.txt'
22
$ qvm-run --dispvm=default-dvm -p 'qubesdb-read /name; curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/preload-req1' > /tmp/preload-req1.out 2>&1 & p=$!; until [ -s /tmp/preload-req1.out ] || ! kill -0 $p 2>/dev/null; do sleep 0.1; done; d=$(head -n1 /tmp/preload-req1.out); echo "firewall of $d while it answers:"; qvm-firewall "$d" list; wait $p; echo "request exit status: $?"; echo 'request output:'; cat /tmp/preload-req1.out; rm -f /tmp/preload-req1.out
firewall of disp4710 while it answers:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
request exit status: 0
request output:
disp4710
HTTP=200
# server (outside Qubes OS): requests for /preload-req1 that reached the listener
$ grep -aF 'GET /preload-req1 ' listener.log
127.0.0.1 - - [30/Nov/2026 19:38:22] "GET /preload-req1 HTTP/1.1" 200 -
listener hits for /preload-req1: 1
$ qvm-run -p -u root sys-net 'tail -n +23 /tmp/preload.pcap.txt'
[...]
sys-net tcpdump lines for this request: 13
RESULT preload-req1: answered by disp4710, HTTP=200, listener hit: yes (1), sys-net tcpdump lines: 13

--- request preload-req2 from a new disposable of default-dvm
$ qvm-run -p -u root sys-net 'wc -l < /tmp/preload.pcap.txt'
36
$ qvm-run --dispvm=default-dvm -p 'qubesdb-read /name; curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/preload-req2' > /tmp/preload-req2.out 2>&1 & p=$!; until [ -s /tmp/preload-req2.out ] || ! kill -0 $p 2>/dev/null; do sleep 0.1; done; d=$(head -n1 /tmp/preload-req2.out); echo "firewall of $d while it answers:"; qvm-firewall "$d" list; wait $p; echo "request exit status: $?"; echo 'request output:'; cat /tmp/preload-req2.out; rm -f /tmp/preload-req2.out
firewall of disp4311 while it answers:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
request exit status: 0
request output:
disp4311
HTTP=200
# server (outside Qubes OS): requests for /preload-req2 that reached the listener
$ grep -aF 'GET /preload-req2 ' listener.log
127.0.0.1 - - [30/Nov/2026 19:38:46] "GET /preload-req2 HTTP/1.1" 200 -
listener hits for /preload-req2: 1
$ qvm-run -p -u root sys-net 'tail -n +37 /tmp/preload.pcap.txt'
[...]
sys-net tcpdump lines for this request: 12
RESULT preload-req2: answered by disp4311, HTTP=200, listener hit: yes (1), sys-net tcpdump lines: 12

--- request preload-req3 from a new disposable of default-dvm
$ qvm-run -p -u root sys-net 'wc -l < /tmp/preload.pcap.txt'
51
$ qvm-run --dispvm=default-dvm -p 'qubesdb-read /name; curl -s -m 10 -o /dev/null -w "HTTP=%{http_code}\n" http://10.0.2.2:18080/preload-req3' > /tmp/preload-req3.out 2>&1 & p=$!; until [ -s /tmp/preload-req3.out ] || ! kill -0 $p 2>/dev/null; do sleep 0.1; done; d=$(head -n1 /tmp/preload-req3.out); echo "firewall of $d while it answers:"; qvm-firewall "$d" list; wait $p; echo "request exit status: $?"; echo 'request output:'; cat /tmp/preload-req3.out; rm -f /tmp/preload-req3.out
firewall of disp7143 while it answers:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
request exit status: 7
request output:
disp7143
HTTP=000
# server (outside Qubes OS): requests for /preload-req3 that reached the listener
$ grep -aF 'GET /preload-req3 ' listener.log
listener hits for /preload-req3: 0
$ qvm-run -p -u root sys-net 'tail -n +52 /tmp/preload.pcap.txt'
19:39:38.406222 IP 10.0.2.2.18080 > 10.0.2.16.47390: Flags [F.], seq 0, ack 1, win 65535, length 0
sys-net tcpdump lines for this request: 1
RESULT preload-req3: answered by disp7143, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 1
[...]
```

</details>

Models used: finding by unknown, verification by Claude Fable 5.2, Gemini 4 Carbon and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, title by Gemini 4 Neon and Claude Opus 5.5.

Written with AI assistance.

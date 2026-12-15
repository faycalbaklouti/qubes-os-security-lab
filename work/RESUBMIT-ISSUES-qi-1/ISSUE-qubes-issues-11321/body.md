### Qubes OS release

R4.3 (`qubes-core-agent` 4.3.48)

### Brief summary

A compromised qube can keep using connections it opened before the user tightened its firewall rules. Its net qube should cut off the connections that the new rules block. But it misses two kinds: TCP connections to some ports inside a blocked range, such as port 18080 under `2000-20000`, and ICMP, such as a running ping. The affected service, `qubes-firewall`, runs by default in Linux net qubes that have `qubes-core-agent-networking` installed. I tested this on R4.3 with the stock 4.3.48 packages. After I added rules that block TCP ports 2000-20000 and ICMP, the net qube blocked a new connection and a new ping. But the open TCP connection kept exchanging data, and the running ping kept getting replies.

### Steps to reproduce

Run these commands in one dom0 terminal. They create three test qubes from the default template (`fedora-44-xfce` in my run) and remove them in the last step. `fw-up` stands in for a server outside Qubes OS. `fw-test` is the net qube that enforces the firewall rules of `fw-client`. These three names must be unused. If a `qvm-create` fails, stop and remove only the qubes you created.

1. Create the qubes and start the client, which also starts its net qubes:

   ```sh
   qvm-create --class AppVM --label red --property maxmem=400 --property provides_network=True --property netvm= fw-up
   qvm-create --class AppVM --label red --property maxmem=400 --property provides_network=True --property netvm=fw-up fw-test
   qvm-create --class AppVM --label red --property maxmem=400 --property netvm=fw-test fw-client
   qvm-start fw-client
   SERVER=$(qvm-prefs fw-up ip)
   ```

2. Start a TCP echo server on port 18080 in `fw-up`:

   ```sh
   qvm-run -p -u root fw-up 'nft add rule ip qubes custom-input tcp dport 18080 accept; nohup socat TCP-LISTEN:18080,fork,reuseaddr EXEC:cat > /dev/null 2>&1 < /dev/null & sleep 1; ss -ltn | grep 18080'
   ```

3. Open a TCP connection from `fw-client` that sends the time once a second, and start a ping:

   ```sh
   qvm-run -p fw-client "nohup sh -c 'while sleep 1; do date +%T; done | socat - TCP:$SERVER:18080' > /tmp/echo.log 2>&1 < /dev/null & nohup ping -n $SERVER > /tmp/ping.log 2>&1 < /dev/null & sleep 5; tail -n 2 /tmp/echo.log /tmp/ping.log"
   ```

4. Block TCP ports 2000-20000 and ICMP for `fw-client`:

   ```sh
   qvm-firewall fw-client add --before 0 drop proto=tcp dstports=2000-20000
   qvm-firewall fw-client add --before 0 drop proto=icmp
   qvm-firewall fw-client list
   ```

5. Wait 5 seconds, then try a new connection and a new ping:

   ```sh
   sleep 5; qvm-run -p fw-client "socat - TCP:$SERVER:18080,connect-timeout=3 < /dev/null; ping -c 2 -W 2 -n $SERVER"
   ```

6. Count the lines of both logs twice, 5 seconds apart, then print the time and the last line of each log:

   ```sh
   qvm-run -p fw-client 'wc -l /tmp/echo.log /tmp/ping.log; sleep 5; wc -l /tmp/echo.log /tmp/ping.log; date +%T; tail -n 1 /tmp/echo.log /tmp/ping.log'
   ```

7. Remove the test qubes:

   ```sh
   qvm-kill fw-client fw-test fw-up
   qvm-remove -f fw-client fw-test fw-up
   ```

### Expected behavior

The old TCP connection should stop echoing the time, and the running ping should stop getting replies. Since the fix for #4141, `qubes-firewall` is meant to close existing connections that new rules block.

### Actual behavior

The net qube blocks the new connection and the new ping in step 5. But in step 6 the old connection still echoes the time every second, and the old ping still gets replies:

```text
$ sleep 5; qvm-run -p fw-client "socat - TCP:$SERVER:18080,connect-timeout=3 < /dev/null; ping -c 2 -W 2 -n $SERVER"
2026/12/14 22:18:34 socat[832] W connect(5, AF=2 10.137.0.23:18080, 16): No route to host
2026/12/14 22:18:34 socat[832] E TCP:10.137.0.23:18080: No route to host
PING 10.137.0.23 (10.137.0.23) 56(84) bytes of data.
From 10.137.0.24 icmp_seq=1 Packet filtered
From 10.137.0.24 icmp_seq=2 Packet filtered
[...]
$ qvm-run -p fw-client 'wc -l /tmp/echo.log /tmp/ping.log; sleep 5; wc -l /tmp/echo.log /tmp/ping.log; date +%T; tail -n 1 /tmp/echo.log /tmp/ping.log'
 12 /tmp/echo.log
 14 /tmp/ping.log
 26 total
  17 /tmp/echo.log
  19 /tmp/ping.log
  36 total
22:18:41
==> /tmp/echo.log <==
22:18:40

==> /tmp/ping.log <==
64 bytes from 10.137.0.23: icmp_seq=18 ttl=63 time=8.95 ms
```

### Additional information

`qubes-firewall` compares destination ports with the range bounds as strings, so `'2000' <= '18080'` is false. It also skips conntrack entries without a destination port, such as ICMP ([code at v4.3.48](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L200-L253)). The forward chain accepts established and related traffic before it checks the qube's rules, so these connections keep working. Before the cleanup in my run, `conntrack` in `fw-test` still listed both entries.

I didn't test UDP, but the same port comparison probably affects it too.

Proposed fix: QubesOS/qubes-core-agent-linux#704. The PR's bare-metal test measured the old TCP connection and the old ping from five seconds after the rule change until the test reset the rules. On stock 4.3.48, the connection delivered 3300 bytes in that time, and the ping got 33 replies. With the fix, both numbers were 0.

<details><summary>Stock qubes-core-agent 4.3.48 in the net qube: the steps above from a script in dom0, with package and service checks and a conntrack listing added</summary>

```text
$ rpm -q qubes-core-dom0
qubes-core-dom0-4.3.53-1.fc41.noarch
exit status: 0
$ qvm-create --class AppVM --label red --property maxmem=400 --property provides_network=True --property netvm= fw-up
exit status: 0
$ qvm-create --class AppVM --label red --property maxmem=400 --property provides_network=True --property netvm=fw-up fw-test
exit status: 0
$ qvm-create --class AppVM --label red --property maxmem=400 --property netvm=fw-test fw-client
exit status: 0
$ qvm-start fw-client
exit status: 0
$ SERVER=$(qvm-prefs fw-up ip)
exit status: 0
$ qvm-run -p fw-test 'rpm -q qubes-core-agent qubes-core-agent-networking; systemctl is-active qubes-firewall'
qubes-core-agent-4.3.48-1.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.fc44.noarch
active
exit status: 0
$ qvm-run -p -u root fw-up 'nft add rule ip qubes custom-input tcp dport 18080 accept; nohup socat TCP-LISTEN:18080,fork,reuseaddr EXEC:cat > /dev/null 2>&1 < /dev/null & sleep 1; ss -ltn | grep 18080'
LISTEN 0      5            0.0.0.0:18080      0.0.0.0:*   
exit status: 0
$ qvm-run -p fw-client "nohup sh -c 'while sleep 1; do date +%T; done | socat - TCP:$SERVER:18080' > /tmp/echo.log 2>&1 < /dev/null & nohup ping -n $SERVER > /tmp/ping.log 2>&1 < /dev/null & sleep 5; tail -n 2 /tmp/echo.log /tmp/ping.log"
==> /tmp/echo.log <==
22:18:26
22:18:27

==> /tmp/ping.log <==
64 bytes from 10.137.0.23: icmp_seq=4 ttl=63 time=6.76 ms
64 bytes from 10.137.0.23: icmp_seq=5 ttl=63 time=5.58 ms
exit status: 0
$ qvm-firewall fw-client add --before 0 drop proto=tcp dstports=2000-20000
exit status: 0
$ qvm-firewall fw-client add --before 0 drop proto=icmp
exit status: 0
$ qvm-firewall fw-client list
NO  ACTION  HOST  PROTOCOL  PORT(S)     SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     icmp      -           -               -          -       -
1   drop    -     tcp       2000-20000  -               -          -       -
2   accept  -     -         -           -               -          -       -
exit status: 0
$ sleep 5; qvm-run -p fw-client "socat - TCP:$SERVER:18080,connect-timeout=3 < /dev/null; ping -c 2 -W 2 -n $SERVER"
2026/12/14 22:18:34 socat[832] W connect(5, AF=2 10.137.0.23:18080, 16): No route to host
2026/12/14 22:18:34 socat[832] E TCP:10.137.0.23:18080: No route to host
PING 10.137.0.23 (10.137.0.23) 56(84) bytes of data.
From 10.137.0.24 icmp_seq=1 Packet filtered
From 10.137.0.24 icmp_seq=2 Packet filtered

--- 10.137.0.23 ping statistics ---
2 packets transmitted, 0 received, +2 errors, 100% packet loss, time 1004ms

exit status: 1
$ qvm-run -p fw-client 'wc -l /tmp/echo.log /tmp/ping.log; sleep 5; wc -l /tmp/echo.log /tmp/ping.log; date +%T; tail -n 1 /tmp/echo.log /tmp/ping.log'
 12 /tmp/echo.log
 14 /tmp/ping.log
 26 total
  17 /tmp/echo.log
  19 /tmp/ping.log
  36 total
22:18:41
==> /tmp/echo.log <==
22:18:40

==> /tmp/ping.log <==
64 bytes from 10.137.0.23: icmp_seq=18 ttl=63 time=8.95 ms
exit status: 0
$ qvm-run -p -u root fw-test "conntrack -L -s $(qvm-prefs fw-client ip) -d $SERVER"
tcp      6 src=10.137.0.25 dst=10.137.0.23 sport=52704 dport=18080 src=10.137.0.23 dst=10.137.0.24 sport=18080 dport=52704 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
icmp     1 29 src=10.137.0.25 dst=10.137.0.23 type=8 code=0 id=18459 src=10.137.0.23 dst=10.137.0.24 type=0 code=0 id=18459 mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=1
conntrack v1.4.9 (conntrack-tools): 2 flow entries have been shown.
exit status: 0
$ qvm-kill fw-client fw-test fw-up
exit status: 0
$ qvm-remove -f fw-client fw-test fw-up
exit status: 0
```

</details>

Raw log: [run.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-issues__11321__stock-4.3.48/run.txt)

Models used: finding by Gemini 4 Carbon, verification by Kimi K3 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2, text by Claude Opus 5.5 and Claude Fable 5.2 (title first written by Gemini 4 Neon).

Written with AI assistance.

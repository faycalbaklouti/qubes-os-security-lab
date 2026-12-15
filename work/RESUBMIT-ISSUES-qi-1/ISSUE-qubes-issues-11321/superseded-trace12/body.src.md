### Qubes OS release

R4.3 (`qubes-core-agent` 4.3.48)

### Brief summary

A compromised qube can keep using some connections it opened before the user tightened its firewall rules. `qubes-firewall` removes newly blocked connections when the rules change (QubesOS/qubes-issues#4141), but it misses two kinds. The first is a TCP or UDP connection to some ports inside a blocked range, such as port 18080 under `2000-20000`. The second is a connection of a protocol without ports, such as ICMP. I tested both with the default sys-firewall on R4.3. A running ping kept getting replies after the qube's rules became a single `drop`, while sys-firewall filtered a new ping. Conntrack entries for port 18080 also stayed after a `drop` rule for ports 2000-20000.

### Steps to reproduce

`SERVER` is a host outside Qubes OS that answers pings and accepts TCP connections on port 18080. `CLIENT_IP` is the output of `qvm-prefs personal ip`. In dom0:

1. `qvm-firewall personal reset`
2. `qvm-run -p personal 'curl -s -m 5 -o /dev/null -w HTTP=%{http_code} http://SERVER:18080/ok; echo'`
3. `qvm-run -p -u root sys-firewall 'conntrack -L -s CLIENT_IP -p tcp 2>/dev/null | grep 18080 || true'`
4. `qvm-firewall personal add --before 0 drop proto=tcp dstports=2000-20000`
5. After 2 seconds, run the command of step 3 again.
6. `qvm-firewall personal reset`
7. `qvm-run -p personal 'rm -f /tmp/ping-live.log; nohup ping -i 0.4 -n SERVER > /tmp/ping-live.log 2>&1 < /dev/null & sleep 1.5; cat /tmp/ping-live.log'`
8. `qvm-firewall personal add drop && qvm-firewall personal del --rule-no 0 && qvm-firewall personal list`
9. `qvm-run -p personal 'wc -l < /tmp/ping-live.log; sleep 2.5; wc -l < /tmp/ping-live.log; tail -n 5 /tmp/ping-live.log'`
10. `qvm-run -p personal 'ping -c 2 -W 2 -n SERVER || true'`

### Expected behavior

The conntrack entries for port 18080 disappear once the range is blocked, and the running ping stops getting replies once the rules are a single `drop`.

### Actual behavior

The entries stay, and the log of the running ping keeps growing with new replies. Only the new ping of step 10 is filtered. Output of steps 5 and 9, with `SERVER` 10.0.2.2 and `CLIENT_IP` 10.137.0.10:

```text
$ qvm-run -p -u root sys-firewall 'conntrack -L -s 10.137.0.10 -p tcp 2>/dev/null | grep 18080 || true'
tcp      6 src=10.137.0.10 dst=10.0.2.2 sport=50940 dport=18080 [...]
tcp      6 285 ESTABLISHED src=10.137.0.10 dst=10.0.2.2 sport=39122 dport=18080 [...]
$ qvm-run -p personal 'wc -l < /tmp/ping-live.log; sleep 2.5; wc -l < /tmp/ping-live.log; tail -n 5 /tmp/ping-live.log'
24
30
[...]
64 bytes from 10.0.2.2: icmp_seq=29 ttl=253 time=5.62 ms
```

### Additional information

The forward chain in sys-firewall accepts packets of established connections before it checks the qube's rules, so a connection keeps working while its conntrack entry stays. `qubes-firewall` compares the port with the range bounds as strings, so `'2000' <= '18080'` is false, and it skips entries without a destination port ([code at v4.3.48](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L206-L253)).

Proposed fix: QubesOS/qubes-core-agent-linux#704. Its bare-metal run shows an old TCP connection still delivering data on stock 4.3.48 after the rules were tightened, and none with the fix.

The trace below is the run of the steps above ([full file](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt)).

<details><summary>Trace: stock qubes-core-agent 4.3.48, rules tightened while the qube runs</summary>

```text
@@TRACE@@
```

</details>

Models used: finding by Gemini 4 Carbon, verification by Kimi K3, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2, text by Claude Opus 5.5.

Written with AI assistance.

### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-agent-4.3.48-1.fc44.x86_64`, `qubes-core-agent-networking-4.3.48-1.fc44.noarch`).

### Brief summary

Tightening `qvm-firewall` rules on a running qube can leave already-established connections open in two cases: port-range rules (due to string comparison) and portless protocols such as ICMP.

These rules are enforced in sys-firewall, outside the qube, so they should hold even when software in the qube is hostile. Here a connection the qube opened before the change keeps working until it ends, so a compromised qube keeps a channel the user has just blocked. The run below (nested 4.3.2 lab) shows the port-18080 entries still in sys-firewall's conntrack table and a running `ping` still answered after `0 drop`.

Because `forward` accepts `ct state established,related` before per-VM rules, `qubesagent/firewall.py` must evict newly blocked `conntrack` flows:
1. **String port-range comparison (`qubesagent/firewall.py:250-255`):** `is_blocked()` compares port strings lexicographically (`rule_port_range[0] <= con_dport <= rule_port_range[1]`). In ASCII, `'2000' <= '18080' <= '20000'` is `False` (`'1' < '2'`), leaving active `dport=18080` flows open after `drop proto=tcp dstports=2000-20000`.
2. **Portless flows skipped (`qubesagent/firewall.py:200-235`):** `conntrack_get_connections()` skips any entry without `dport`, so active ICMP/ICMPv6 flows remain open even after setting `0 drop`.

### Steps to reproduce

1. From an AppVM `fw-cli` behind `sys-firewall`, open an active TCP connection to `<host>:18080` and start a continuous `ping <host>`.
2. Run `qvm-firewall fw-cli add --before 0 drop proto=tcp dstports=2000-20000` in `dom0`, then inspect `conntrack -L -s <fw-cli-ip>` in `sys-firewall`.
3. Set `qvm-firewall fw-cli` to `0 drop` and check whether the ongoing `ping` keeps receiving replies.

### Expected behavior

Port bounds are compared as integers so `dport=18080` is evicted from `conntrack`, and `0 drop` immediately evicts active ICMP and other portless `conntrack` flows.

### Actual behavior

`dport=18080` stays in `conntrack`, and the ongoing `ping` keeps receiving replies after `0 drop`.

### Additional information

PR: https://github.com/QubesOS/qubes-core-agent-linux/pull/704

Observed on Qubes OS 4.3.2 (nested KVM lab), excerpt of the before run. After `drop proto=tcp dstports=2000-20000` the port-18080 entries are still in sys-firewall's conntrack table:

```text
$ qvm-run -p -u root sys-firewall 'conntrack -L -s 10.137.0.10 -p tcp 2>/dev/null | grep 18080 || true'
tcp      6 src=10.137.0.10 dst=10.0.2.2 sport=50940 dport=18080 src=10.0.2.2 dst=10.138.38.122 sport=18080 dport=50940 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
tcp      6 285 ESTABLISHED src=10.137.0.10 dst=10.0.2.2 sport=39122 dport=18080 [UNREPLIED] src=10.0.2.2 dst=10.138.38.122 sport=18080 dport=39122 mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=1
```

After setting the rules to `0 drop`, a ping started earlier keeps getting replies (its log grows from 24 to 30 lines in 2.5 s), while a new ping is filtered. With the fix installed (an earlier version of the PR), both conntrack counts drop to 0 after tightening and the running ping gets no more replies (`Ongoing ping replies at lockdown=19 vs +2s=19 (delta=0)`).

Full traces (verbatim; only lab host names removed):

<details><summary>Before: live run on Qubes OS 4.3.2, port-range and ICMP flows after tightening</summary>

```text
LIVE LAB: Qubes OS 4.3.2 on AWS nested KVM (latest + security-testing)
TEST: H12-01 (ASCII string port range comparison in is_blocked) & H12-02 (portless ICMP conntrack survives drop-all lockdown)
$ rpm -q qubes-core-dom0 ... && qvm-run -p sys-firewall 'rpm -q qubes-core-agent ...'
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-gui-dom0-4.3.18-1.fc41.x86_64
qubes-db-libs-4.3.3-1.fc41.x86_64
xen-hypervisor-4.19.6-6.fc41.x86_64
kernel-6.18.51-1.qubes.fc41.x86_64
kernel-6.18.63-1.qubes.fc41.x86_64
kernel-6.18.64-1.qubes.fc41.x86_64
qubes-core-agent-4.3.48-1.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.fc44.noarch

$ qvm-firewall personal reset
(rc=0)

--- Part A (H12-01): Active TCP connection on port 18080 vs 'drop proto=tcp dstports=2000-20000' ('2000' <= '18080' <= '20000' is False in ASCII)
$ qvm-run -p personal 'curl -s -m 5 -o /dev/null -w HTTP=%{http_code} http://10.0.2.2:18080/ok; echo'
HTTP=000
(rc=0)

$ qvm-run -p -u root sys-firewall 'conntrack -L -s 10.137.0.10 -p tcp 2>/dev/null | grep 18080 || true'
tcp      6 src=10.137.0.10 dst=10.0.2.2 sport=50940 dport=18080 src=10.0.2.2 dst=10.138.38.122 sport=18080 dport=50940 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
tcp      6 294 ESTABLISHED src=10.137.0.10 dst=10.0.2.2 sport=39122 dport=18080 [UNREPLIED] src=10.0.2.2 dst=10.138.38.122 sport=18080 dport=39122 mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=1
(rc=0)

$ qvm-firewall personal add --before 0 drop proto=tcp dstports=2000-20000
(rc=0)

$ qvm-firewall personal list
NO  ACTION  HOST  PROTOCOL  PORT(S)     SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     tcp       2000-20000  -               -          -       -
1   accept  -     -         -           -               -          -       -
(rc=0)

# Wait 2s for qubes-firewall to apply rules and run conntrack_drop; check that dport=18080 conntrack entry was NOT flushed because '2000' <= '18080' is False:
$ qvm-run -p -u root sys-firewall 'conntrack -L -s 10.137.0.10 -p tcp 2>/dev/null | grep 18080 || true'
tcp      6 src=10.137.0.10 dst=10.0.2.2 sport=50940 dport=18080 src=10.0.2.2 dst=10.138.38.122 sport=18080 dport=50940 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
tcp      6 285 ESTABLISHED src=10.137.0.10 dst=10.0.2.2 sport=39122 dport=18080 [UNREPLIED] src=10.0.2.2 dst=10.138.38.122 sport=18080 dport=39122 mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=1
(rc=0)

# Meanwhile a new connection to 18080 is blocked by nftables:
$ qvm-run -p personal 'curl -s -m 4 -o /dev/null -w HTTP=%{http_code} http://10.0.2.2:18080/ok; echo'
HTTP=000
(rc=0)

--- Part B (H12-02): Active ICMP echo stream survives full '0 drop' lockdown while new ICMP echo IDs are blocked
$ qvm-firewall personal reset
(rc=0)

$ qvm-run -p personal 'rm -f /tmp/ping-live.log; nohup ping -i 0.4 -n 10.0.2.2 > /tmp/ping-live.log 2>&1 < /dev/null & sleep 1.5; cat /tmp/ping-live.log'
PING 10.0.2.2 (10.0.2.2) 56(84) bytes of data.
64 bytes from 10.0.2.2: icmp_seq=1 ttl=253 time=6.71 ms
64 bytes from 10.0.2.2: icmp_seq=2 ttl=253 time=7.47 ms
64 bytes from 10.0.2.2: icmp_seq=3 ttl=253 time=7.73 ms
64 bytes from 10.0.2.2: icmp_seq=4 ttl=253 time=7.07 ms
(rc=0)

$ qvm-firewall personal add drop && qvm-firewall personal del --rule-no 0 && qvm-firewall personal list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
(rc=0)

# Record line count of active ping right after lockdown, wait 3s, and verify new replies keep arriving on the pre-existing ICMP echo ID:
$ qvm-run -p personal 'wc -l < /tmp/ping-live.log; sleep 2.5; wc -l < /tmp/ping-live.log; tail -n 5 /tmp/ping-live.log'
24
30
64 bytes from 10.0.2.2: icmp_seq=25 ttl=253 time=7.74 ms
64 bytes from 10.0.2.2: icmp_seq=26 ttl=253 time=6.10 ms
64 bytes from 10.0.2.2: icmp_seq=27 ttl=253 time=5.92 ms
64 bytes from 10.0.2.2: icmp_seq=28 ttl=253 time=5.61 ms
64 bytes from 10.0.2.2: icmp_seq=29 ttl=253 time=5.62 ms
(rc=0)

# Negative control: a new ping process (new ICMP ID) started after lockdown is 100% blocked:
$ qvm-run -p personal 'ping -c 2 -W 2 -n 10.0.2.2 || true'
PING 10.0.2.2 (10.0.2.2) 56(84) bytes of data.
From 10.138.38.122 icmp_seq=1 Packet filtered
From 10.138.38.122 icmp_seq=2 Packet filtered

--- 10.0.2.2 ping statistics ---
2 packets transmitted, 0 received, +2 errors, 100% packet loss, time 1003ms
(rc=0)

$ qvm-run -p personal 'pkill -f "ping -i 0.4" || true; rm -f /tmp/ping-live.log'
(rc=0)
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/12-live-firewall-runtime-tightening-port-string-and-icmp.txt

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
=== [TEST 3: #11321 RUNTIME TIGHTENING EVICTS TCP PORT-RANGE (18080 in 2000-20000) & ACTIVE ICMP] ===
Conntrack entries in fw-net-test BEFORE firewall tightening:
tcp      6 7 CLOSE src=10.137.0.20 dst=10.137.0.18 sport=55732 dport=18080 src=10.137.0.18 dst=10.137.0.19 sport=18080 dport=55732 [ASSURED] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=1
icmp     1 29 src=10.137.0.20 dst=10.137.0.18 type=8 code=0 id=54940 src=10.137.0.18 dst=10.137.0.19 type=0 code=0 id=54940 mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=1
TCP dport=18080 conntrack count AFTER drop proto=tcp dstports=2000-20000:
0
ICMP conntrack count AFTER full drop:
0
Ongoing ping replies at lockdown=19 vs +2s=19 (delta=0)
```

The other tests of this run belong to #11318 and #11319; they are in the full file.

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt

</details>

Written with AI assistance.

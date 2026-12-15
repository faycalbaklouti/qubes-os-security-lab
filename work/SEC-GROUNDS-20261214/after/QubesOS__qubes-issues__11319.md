### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41.noarch`).

### Brief summary

Temporary firewall allow rules (`expire=`, including Qube Settings -> *Allow full access for X min*) stay active indefinitely in `sys-firewall` if `qubesd` restarts before they expire, even though `qvm-firewall` hides them and displays `0 drop`.

A temporary rule is how a user lets a firewalled qube online for a few minutes, and the rules are enforced in sys-firewall, outside the qube. After a `qubesd` restart or a reboot before the rule expires, software in the qube keeps the access the rule gave with no time limit, while `qvm-firewall` shows it as blocked. The run below (nested 4.3.2 lab) shows `qvm-firewall` listing `0 drop` while sys-firewall still has `action=accept` and a ping from the qube gets through.

Expiration timers (`loop.call_later(..., self._expire_rules)`) are scheduled only in `Firewall.save()`, and `vm.firewall` is lazy-loaded. Neither `domain-load` / `Firewall.load()` nor `Firewall.clone()` schedules the timer, so after a `qubesd` restart or reboot `sys-firewall` keeps `0000 = action=accept`.

### Steps to reproduce

In `dom0` with a running AppVM `personal` behind `sys-firewall`:
```sh
qvm-firewall personal reset
qvm-firewall personal add drop && qvm-firewall personal del --rule-no 0
qvm-firewall personal add --before 0 accept expire=+15
sudo systemctl restart qubesd
sleep 18

qvm-firewall personal list
qvm-run -p -u root sys-firewall "qubesdb-multiread /qubes-firewall/$(qvm-prefs personal visible_ip)/"
```

### Expected behavior

On `domain-load` and `Firewall.clone()`, already-expired rules are pruned immediately and active `expire=` rules reschedule their expiry timer so `sys-firewall` returns to `drop` at the deadline.

### Actual behavior

`qvm-firewall personal list` shows `0 drop`, while `sys-firewall` retains `0000 = action=accept` and continues forwarding traffic.

### Additional information

PR: https://github.com/QubesOS/qubes-core-admin/pull/999

Observed on Qubes OS 4.3.2 (nested KVM lab). Excerpt of the before run, rule added with `expire=+20`, `qubesd` restarted, then 25 s of waiting:

```text
$ qvm-firewall personal list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ qvm-run -p -u root sys-firewall 'qubesdb-multiread /qubes-firewall/10.137.0.10/'
0000 = action=accept
0001 = action=drop
policy = drop
$ qvm-run -p personal 'ping -c 2 -W 2 -n 10.0.2.2'
2 packets transmitted, 2 received, 0% packet loss, time 1003ms
```

Re-saving the rules (`qvm-firewall personal add drop && qvm-firewall personal del --rule-no 0`) works around it: sys-firewall gets `0000 = action=drop` and the ping is filtered. With the fix installed (an earlier version of the PR), the same sequence with `expire=+15` left sys-firewall at `0000 = action=drop` 18 s after the deadline and the ping was filtered, without touching the rules by hand.

Full traces (verbatim; only lab host names removed):

<details><summary>Before: live run on Qubes OS 4.3.2, expire= rule after qubesd restart</summary>

```text
LIVE LAB: Qubes OS 4.3.2 on AWS nested KVM (latest + security-testing)
TEST: H05A-02 — Expiring firewall rule (expire=...) never expires in sys-firewall after qubesd restart, while qvm-firewall hides it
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

(rc=0)

$ qvm-firewall personal reset
(rc=0)

$ qvm-firewall personal add drop && qvm-firewall personal del --rule-no 0
(rc=0)

$ qvm-firewall personal add --before 0 accept expire=+20
(rc=0)

$ qvm-firewall personal list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          +17s    -
1   drop    -     -         -        -               -          -       -

(rc=0)

$ qvm-run -p -u root sys-firewall 'qubesdb-multiread /qubes-firewall/10.137.0.10/'
0000 = action=accept
0001 = action=drop
policy = drop

(rc=0)

# Restart qubesd before the 20s timer expires (Firewall.load() fails to schedule _expire_rules):
$ systemctl restart qubesd
(rc=0)

# Sleep 25s so the 20s expire deadline passes completely...
$ date +%s
1796160255

(rc=0)

# BEFORE workaround: dom0 qvm-firewall hides the expired rule and shows ONLY '0 drop', yet sys-firewall QubesDB still has '0000 = action=accept' and live ICMP packets pass through!
$ qvm-firewall personal list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

(rc=0)

$ qvm-run -p -u root sys-firewall 'qubesdb-multiread /qubes-firewall/10.137.0.10/'
0000 = action=accept
0001 = action=drop
policy = drop

(rc=0)

$ qvm-run -p personal 'ping -c 2 -W 2 -n 10.0.2.2'
PING 10.0.2.2 (10.0.2.2) 56(84) bytes of data.
64 bytes from 10.0.2.2: icmp_seq=1 ttl=253 time=8.23 ms
64 bytes from 10.0.2.2: icmp_seq=2 ttl=253 time=6.05 ms

--- 10.0.2.2 ping statistics ---
2 packets transmitted, 2 received, 0% packet loss, time 1003ms
rtt min/avg/max/mdev = 6.054/7.143/8.233/1.089 ms

(rc=0)

# AFTER workaround (re-saving firewall rules triggers QubesDB reload to drop):
$ qvm-firewall personal add drop && qvm-firewall personal del --rule-no 0
(rc=0)

$ qvm-firewall personal list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

(rc=0)

$ qvm-run -p -u root sys-firewall 'qubesdb-multiread /qubes-firewall/10.137.0.10/'
0000 = action=drop
policy = drop

(rc=0)

$ qvm-run -p personal 'ping -c 2 -W 2 -n 10.0.2.2 || true'
PING 10.0.2.2 (10.0.2.2) 56(84) bytes of data.
From 10.138.38.122 icmp_seq=1 Packet filtered
From 10.138.38.122 icmp_seq=2 Packet filtered

--- 10.0.2.2 ping statistics ---
2 packets transmitted, 0 received, +2 errors, 100% packet loss, time 1003ms


(rc=0)
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt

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
=== [TEST 2: #11319 EXPIRING RULE RESYNC AFTER qubesd RESTART] ===
Rules immediately after adding expire=+15:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          +14s    -
1   drop    -     -         -        -               -          -       -
PING 10.137.0.18 (10.137.0.18) 56(84) bytes of data.
64 bytes from 10.137.0.18: icmp_seq=1 ttl=63 time=8.07 ms

--- 10.137.0.18 ping statistics ---
1 packets transmitted, 1 received, 0% packet loss, time 0ms
rtt min/avg/max/mdev = 8.068/8.068/8.068/0.000 ms
Restarting qubesd BEFORE 15s expiry...
Sleeping 18s past expiry with ZERO manual vm.firewall access...
fw-net-test QubesDB rules after expiry:
0000 = action=drop
policy = drop
PING 10.137.0.18 (10.137.0.18) 56(84) bytes of data.
From 10.137.0.19 icmp_seq=1 Packet filtered
From 10.137.0.19 icmp_seq=2 Packet filtered

--- 10.137.0.18 ping statistics ---
2 packets transmitted, 0 received, +2 errors, 100% packet loss, time 1003ms

EXPIRED_RULE_BLOCKED_OK
```

The other tests of this run belong to #11318 and #11321; they are in the full file.

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt

</details>

Written with AI assistance.

### Qubes OS release

R4.3 (`qubes-core-dom0` 4.3.53)

### Brief summary

A compromised qube can keep sending traffic through sys-firewall after a temporary firewall rule that allowed it has expired, if qubesd restarts while the rule is still active. Only qubes with a temporary allow rule are affected. Users create one with the "Allow full access for" option in Qube Settings or with `expire=` in `qvm-firewall`. qubesd restarts when a dom0 update installs a new `qubes-core-dom0`. After the restart, qubesd no longer removes the rule from sys-firewall when it expires, although `qvm-firewall` stops listing it. The rule stays there until qubesd next writes the qube's rules to sys-firewall. I tested a 20-second rule on R4.3 with the stock package, and the qube still got ping replies after the rule had expired.

### Steps to reproduce

In dom0, use a running test qube whose net qube is sys-firewall (here `personal`). The commands replace its firewall rules. Replace `<ADDR>` with an IP address outside Qubes OS that answers ping.

1. Leave only a drop rule, then allow everything for 20 seconds:

   ```sh
   qvm-firewall personal reset
   qvm-firewall personal add drop
   qvm-firewall personal del --rule-no 0
   qvm-firewall personal add --before 0 accept expire=+20
   ```

2. Restart qubesd within the 20 seconds, then wait until the rule has expired:

   ```sh
   sudo systemctl restart qubesd
   sleep 25
   ```

3. List the rules in dom0 and in sys-firewall, and ping `<ADDR>` from the qube:

   ```sh
   qvm-firewall personal list
   qvm-run -p -u root sys-firewall "qubesdb-multiread /qubes-firewall/$(qvm-prefs personal ip)/"
   qvm-run -p personal 'ping -c 2 -W 2 -n <ADDR>'
   ```

### Expected behavior

sys-firewall has only the drop rule, and the ping fails.

### Actual behavior

In dom0, `qvm-firewall` lists only the drop rule, but sys-firewall still has the accept rule, and the ping gets both replies. Output of step 3 in my run (qube address 10.137.0.10, `<ADDR>` 10.0.2.2):

```text
$ qvm-firewall personal list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
$ qvm-run -p -u root sys-firewall 'qubesdb-multiread /qubes-firewall/10.137.0.10/'
0000 = action=accept
0001 = action=drop
policy = drop
$ qvm-run -p personal 'ping -c 2 -W 2 -n 10.0.2.2'
[...]
2 packets transmitted, 2 received, 0% packet loss, time 1003ms
```

### Additional information

qubesd sets the expiry timer only when it saves the rules, not when it loads them ([code at v4.3.53](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/firewall.py#L528-L640)).

Workaround: change the qube's firewall rules in any way. qubesd then saves them and writes them to sys-firewall without the expired rule. In my run, the ping failed after that (end of the trace). `qvm-firewall personal --reload` should also remove the expired rule, since it makes qubesd write the rules again, but I didn't test it.

Proposed fix, with its own before and after tests: QubesOS/qubes-core-admin#999.

Full run of the steps and the workaround ([raw file](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/11-live-expiring-firewall-rule-survives-qubesd-restart.txt#L3-L101)):

<details><summary>Trace: stock qubes-core-dom0 4.3.53, qubesd restarted while a 20-second rule was active</summary>

```text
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

</details>

Models used: finding by Gemini 4 Carbon, verification by Kimi K3, review by Claude Opus 5.5, GPT 6.3 Astra, Claude Fable 5.2, Gemini 4 Carbon and Gemini 4 Neon, text by Claude Opus 5.5 and Claude Fable 5.2 (title first written by Gemini 4 Neon).

Written with AI assistance.

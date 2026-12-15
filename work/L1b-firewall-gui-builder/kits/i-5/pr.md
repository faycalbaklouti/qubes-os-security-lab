Title: qubes-firewall: keep forwarding blocked while stopped [bug:mid]

Stopping `qubes-firewall` deletes its nftables tables. The `forward` chain left in `table ip qubes` has `policy accept`, so while the service is stopped, and for a moment during every restart, qubes behind the net qube can reach the network whatever their firewall rules say. dom0 still shows the rules. The firewall documentation says the firewall fails closed when the service is stopped, and unman wrote the same on QubesOS/qubes-doc#1657.

On stop, this now flushes only the `qubes-forward` chains. The `forward` chains with `policy drop` stay, so new connections from connected qubes are dropped until the service runs again. Established connections keep working, as before. On start, `init()` deletes and recreates the tables in one nft transaction.

This changes what `systemctl stop qubes-firewall` does for qubes without restrictions: they lose new connections until the service is started again. The reporter of the issue expected the opposite, so this needs a maintainer decision.

Tested on a bare-metal Qubes OS 4.3 system (qubes-core-agent-networking 4.3.48, fedora-44-xfce, Xen 4.19.6). The setup is client qube -> net qube running `qubes-firewall` -> a second net qube that counts the UDP packets reaching it. The fix was applied to the installed `firewall.py`, which matched `main` byte for byte. Full record: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1bca1699f44e89f52caecb24a08283c9d90481fc/proofs/QubesOS__qubes-issues__11352/README.md).

| Client rule and step | stock | with this PR |
|---|---|---|
| `accept`, service running | 1 | 1 |
| `drop`, service running | 0 | 0 |
| `drop`, after `systemctl stop qubes-firewall` | **1** | 0 |
| `drop`, 5 restarts during 12 s of 50 ms probes | **6** | 0 |
| `accept` again after the restarts | 1 | 1 |

`qubesagent/test_firewall.py` passes (22 tests; `test_006_init` and `test_007_cleanup` updated, and they fail on `main`). The commit cherry-picks cleanly to `release4.3` and doesn't conflict with #704, #705, #710 or #711. This doesn't address the error on stop reported in QubesOS/qubes-issues#10859.

Fixes QubesOS/qubes-issues#11352

<details><summary>Environment</summary>

```

### environment
host boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
6.18.66-2.qubes.fc41.x86_64
Sat Dec 12 03:10:04 PM UTC 2026
qubes-core-agent-networking-4.3.48-1.fc44.noarch
nftables-1.1.6-2.fc44.x86_64
6.18.66-2.qubes.fc41.x86_64
net qube firewall.py: /usr/lib/python3.14/site-packages/qubesagent/firewall.py md5 afb7ff8bb317bc5d9b07bda09a6d7b70
(upstream main 573c5c0 and release4.3 firewall.py md5: afb7ff8bb317bc5d9b07bda09a6d7b70)
client: 10.137.0.10 fd09:24ef:4179::a89:a  net qube: 10.137.0.9 fd09:24ef:4179::a89:9
$ nft list table inet l1b  (in e2e-l1b-up)
table inet l1b {
	counter u4 {
		packets 0 bytes 0
	}

	counter u6plain {
		packets 0 bytes 0
	}

	counter u6ext {
		packets 0 bytes 0
	}

	chain pre {
		type filter hook prerouting priority -500; policy accept;
		iifname "vif*" udp dport 9998 counter name "u4"
		iifname "vif*" udp dport 9996 counter name "u6plain"
		iifname "vif*" udp dport 9997 counter name "u6ext"
	}
}
```

</details>

<details><summary>Before: stock firewall.py (live run)</summary>

```
### A1: qubes-firewall stop/restart, stock firewall.py
$ qvm-firewall e2e-l1b-cl list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
RESULT [stock] rule accept, service running                 UDP packets that got out: 1
$ qvm-firewall e2e-l1b-cl list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
RESULT [stock] rule drop, service running                   UDP packets that got out: 0
$ systemctl stop qubes-firewall  (in e2e-l1b-fw)
inactive
RESULT [stock] rule drop, service stopped                   UDP packets that got out: 1
$ nft list tables  (in e2e-l1b-fw)
table ip qubes
table ip6 qubes
table inet qubes-nat-accel
$ systemctl start qubes-firewall  (in e2e-l1b-fw)
active
RESULT [stock] rule drop, service started again             UDP packets that got out: 0
RESULT [stock] rule drop, 5 restarts during 12 s of probes  UDP packets that got out: 6
$ qvm-firewall e2e-l1b-cl list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
RESULT [stock] rule accept again (normal use after restarts) UDP packets that got out: 1
$ systemctl is-active qubes-firewall; journalctl -u qubes-firewall -p warning -b --no-pager | tail -5  (in e2e-l1b-fw)
active
-- No entries --
```

</details>

<details><summary>After: with this change (live run)</summary>

```
### A2: qubes-firewall stop/restart, with the fix
applied: init() replaces the tables in one transaction, cleanup() flushes qubes-forward
$ diff -u firewall.py.stock firewall.py  (in e2e-l1b-fw)
--- /root/firewall.py.stock	2026-12-12 15:10:28.566346776 +0000
+++ /usr/lib/python3.14/site-packages/qubesagent/firewall.py	2026-12-12 15:11:04.990060648 +0000
@@ -649,6 +649,8 @@
 
     def init(self):
         nft_init = (
+            'table {family} qubes-firewall {{}}\n'
+            'delete table {family} qubes-firewall\n'
             'table {family} qubes-firewall {{\n'
             '  set dns-addr {{\n'
             '    type ipv{family_num}_addr\n'
@@ -681,8 +683,8 @@
 
     def cleanup(self):
         nft_cleanup = (
-            'delete table ip qubes-firewall\n'
-            'delete table ip6 qubes-firewall\n'
+            'flush chain ip qubes-firewall qubes-forward\n'
+            'flush chain ip6 qubes-firewall qubes-forward\n'
         )
         self.run_nft(nft_cleanup)
 
$ qvm-firewall e2e-l1b-cl list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
RESULT [fix] rule accept, service running                   UDP packets that got out: 1
$ qvm-firewall e2e-l1b-cl list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
RESULT [fix] rule drop, service running                     UDP packets that got out: 0
$ systemctl stop qubes-firewall  (in e2e-l1b-fw)
inactive
RESULT [fix] rule drop, service stopped                     UDP packets that got out: 0
$ nft list tables  (in e2e-l1b-fw)
table ip qubes
table ip6 qubes
table inet qubes-nat-accel
table ip qubes-firewall
table ip6 qubes-firewall
$ systemctl start qubes-firewall  (in e2e-l1b-fw)
active
RESULT [fix] rule drop, service started again               UDP packets that got out: 0
RESULT [fix] rule drop, 5 restarts during 12 s of probes    UDP packets that got out: 0
$ qvm-firewall e2e-l1b-cl list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
RESULT [fix] rule accept again (normal use after restarts)  UDP packets that got out: 1
$ systemctl is-active qubes-firewall; journalctl -u qubes-firewall -p warning -b --no-pager | tail -5  (in e2e-l1b-fw)
active
-- No entries --
```

</details>

<details><summary>Unit tests: main with the updated test_firewall.py, then this branch</summary>

```
# main 573c5c057134b6966c2d507e671d7f55dfbd5e1b + test_firewall.py from the fix (only test_006/test_007 expectations differ)
=========================== short test summary info ============================
FAILED qubesagent/test_firewall.py::TestNftablesWorker::test_006_init - Asser...
FAILED qubesagent/test_firewall.py::TestNftablesWorker::test_007_cleanup - As...
2 failed, 20 passed in 0.47s

# fix branch
......................                                                   [100%]
22 passed in 0.13s
```

</details>

Written with AI assistance.

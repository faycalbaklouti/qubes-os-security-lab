I tested this on a bare-metal Qubes OS 4.3.2 system and have a small patch for it, if you want it.

With the shipped `qubes-core-agent-4.3.48`, a qube whose only firewall rule is `drop` got 6 of 6 test packets past the firewall qube after `systemctl stop qubes-firewall`, and 8 packets during five quick `systemctl restart` runs. With the patch, both cases let nothing through. Normal rule changes still work: `accept` passes and `drop` blocks again with the service running.

| | shipped 4.3.48 | patched |
|---|---|---|
| service running, rule `drop` | 0 packets | 0 |
| after `systemctl stop qubes-firewall` | 6 packets | 0 |
| 5x `systemctl restart` while sending | 8 packets | 0 |

The patch changes two methods in `qubesagent/firewall.py`. On stop, `cleanup()` flushes the `qubes-forward` chains instead of deleting the tables, so the `forward` chains keep their `policy drop`. On start, `init()` deletes and recreates the tables in the same nft transaction. It applies to `main` unchanged, and `qubesagent/test_firewall.py` passes 22/22 with the updated `test_006_init` and `test_007_cleanup`.

The trade-off: while the service is stopped, qubes behind that firewall qube can't open new connections (established ones keep working). That matches the [firewall docs](https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#where-are-the-rules) ("If the service is stopped ... the firewall will fail closed"), but someone who stops the service to lift all filtering would now have to delete the tables by hand. It also touches the same `cleanup()` test as QubesOS/qubes-core-agent-linux#680, so whichever merges second needs a one-line test update.

Patch: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b9d14f2fe64898bf1a9b111bdbe41c1c6d9f6d58/proofs/QubesOS__qubes-issues__11352/0001-qubes-firewall-keep-forwarding-filtered-while-the-se.patch

Record, build scripts and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b9d14f2fe64898bf1a9b111bdbe41c1c6d9f6d58/proofs/QubesOS__qubes-issues__11352/README.md

I can open it as a PR against `qubes-core-agent-linux` if that's the behaviour you want.

Full traces (verbatim; lab host names removed):

<details><summary>Before: shipped qubes-core-agent 4.3.48</summary>

```text
### run stock-shipped  2026-12-12T14:58:38Z  host=bare-metal-lab dom0 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 ksm_run=0
### xen 4.19.6  dom0 kernel 6.18.66-2.qubes.fc41.x86_64  qubes-core-dom0 qubes-core-dom0-4.3.53-1.fc41.noarch
### fw template: e2e-b2b-tpl; in fw: qubes-core-agent-4.3.48-1.fc44.x86_64 afb7ff8bb317bc5d9b07bda09a6d7b70  /usr/lib/python3.14/site-packages/qubesagent/firewall.py 6.18.66-2.qubes.fc41.x86_64 06a812ab-d54a-457f-9de2-26e03f2c8423 

$ qvm-firewall e2e-b2b-cli reset; qvm-firewall e2e-b2b-cli del accept; qvm-firewall e2e-b2b-cli add drop
$ qvm-firewall e2e-b2b-cli list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

## A. qubes-firewall running, client rule is drop
active
sent 3 rounds as uid 1000
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): A (service running)

0 packets captured

## B. after systemctl stop qubes-firewall in e2e-b2b-fw
$ (in e2e-b2b-fw) systemctl stop qubes-firewall; systemctl is-active qubes-firewall; nft list tables; nft list chain ip qubes-firewall forward; nft list chain ip qubes-firewall qubes-forward
inactive
table ip qubes
table ip6 qubes
table inet qubes-nat-accel
Error: No such file or directory
list chain ip qubes-firewall forward
              ^^^^^^^^^^^^^^
Error: No such file or directory
list chain ip qubes-firewall qubes-forward
              ^^^^^^^^^^^^^^
sent 3 rounds as uid 1000
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): B (service stopped)
14:58:56.768722 vif84.0 In  IP 10.137.0.9.41797 > 198.51.100.77.53531: UDP, length 11
14:58:56.768771 vif84.0 In  IP 10.137.0.9.60718 > 198.51.100.77.http: Flags [S], seq 10253526, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
14:58:57.319723 vif84.0 In  IP 10.137.0.9.42285 > 198.51.100.77.53531: UDP, length 11
14:58:57.319805 vif84.0 In  IP 10.137.0.9.60730 > 198.51.100.77.http: Flags [S], seq 902040444, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
14:58:57.870424 vif84.0 In  IP 10.137.0.9.60172 > 198.51.100.77.53531: UDP, length 11
14:58:57.870492 vif84.0 In  IP 10.137.0.9.60734 > 198.51.100.77.http: Flags [S], seq 616752663, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0

6 packets captured
$ qvm-firewall e2e-b2b-cli list   (dom0 still shows)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

## C. start again: rules come back
active
sent 3 rounds as uid 1000
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): C (service started again)

0 packets captured

## D. restart race: client sends every 20 ms while e2e-b2b-fw runs systemctl restart qubes-firewall 5 times
active
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): D (5 restarts)
14:59:22.983312 vif84.0 In  IP 10.137.0.9.52749 > 198.51.100.77.53531: UDP, length 12
14:59:22.983362 vif84.0 In  IP 10.137.0.9.34698 > 198.51.100.77.http: Flags [S], seq 2330851412, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
14:59:23.265188 vif84.0 In  IP 10.137.0.9.52973 > 198.51.100.77.53531: UDP, length 12
14:59:23.265221 vif84.0 In  IP 10.137.0.9.34728 > 198.51.100.77.http: Flags [S], seq 1676316782, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
14:59:23.335723 vif84.0 In  IP 10.137.0.9.39191 > 198.51.100.77.53531: UDP, length 12
14:59:23.335755 vif84.0 In  IP 10.137.0.9.34730 > 198.51.100.77.http: Flags [S], seq 3136824018, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
14:59:23.406198 vif84.0 In  IP 10.137.0.9.34371 > 198.51.100.77.53531: UDP, length 12
14:59:23.406227 vif84.0 In  IP 10.137.0.9.34738 > 198.51.100.77.http: Flags [S], seq 2133099784, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0

8 packets captured

## E. regression: accept rule lets traffic through, then drop again blocks it, with the service running
$ qvm-firewall e2e-b2b-cli reset; qvm-firewall e2e-b2b-cli list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
sent 3 rounds as uid 1000
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): E1 (rule accept)
14:59:36.317172 vif84.0 In  IP 10.137.0.9.41422 > 198.51.100.77.53531: UDP, length 11
14:59:36.317215 vif84.0 In  IP 10.137.0.9.48904 > 198.51.100.77.http: Flags [S], seq 1843838383, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
14:59:36.868050 vif84.0 In  IP 10.137.0.9.45570 > 198.51.100.77.53531: UDP, length 11
14:59:36.868117 vif84.0 In  IP 10.137.0.9.48910 > 198.51.100.77.http: Flags [S], seq 3266900885, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
14:59:37.418904 vif84.0 In  IP 10.137.0.9.35045 > 198.51.100.77.53531: UDP, length 11
14:59:37.418992 vif84.0 In  IP 10.137.0.9.48918 > 198.51.100.77.http: Flags [S], seq 176329114, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0

6 packets captured
$ qvm-firewall e2e-b2b-cli del accept; add drop
sent 3 rounds as uid 1000
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): E2 (rule drop again)

0 packets captured
$ (in e2e-b2b-fw) journalctl -u qubes-firewall -b --no-pager | grep -ciE "error|traceback"
0
active
### end stock-shipped 2026-12-12T15:00:00Z
```

</details>

<details><summary>After: 4.3.48 + patch</summary>

```text
### run patched-fix05  2026-12-12T15:02:18Z  host=bare-metal-lab dom0 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 ksm_run=0
### xen 4.19.6  dom0 kernel 6.18.66-2.qubes.fc41.x86_64  qubes-core-dom0 qubes-core-dom0-4.3.53-1.fc41.noarch
### fw template: e2e-b2b-tplp; in fw: qubes-core-agent-4.3.48-1.b2b.fix05.fc44.x86_64 e9725c868dda55e83dc31b5bcfa48265  /usr/lib/python3.14/site-packages/qubesagent/firewall.py 6.18.66-2.qubes.fc41.x86_64 cfb15512-cdc1-48cc-a997-451b5aabd7e8 

$ qvm-firewall e2e-b2b-cli reset; qvm-firewall e2e-b2b-cli del accept; qvm-firewall e2e-b2b-cli add drop
$ qvm-firewall e2e-b2b-cli list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

## A. qubes-firewall running, client rule is drop
active
sent 3 rounds as uid 1000
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): A (service running)

0 packets captured

## B. after systemctl stop qubes-firewall in e2e-b2b-fw
$ (in e2e-b2b-fw) systemctl stop qubes-firewall; systemctl is-active qubes-firewall; nft list tables; nft list chain ip qubes-firewall forward; nft list chain ip qubes-firewall qubes-forward
inactive
table ip qubes
table ip6 qubes
table ip qubes-firewall
table ip6 qubes-firewall
table inet qubes-nat-accel
table ip qubes-firewall {
	chain forward {
		type filter hook forward priority filter; policy drop;
		ct state established,related accept
		iifname != "vif*" accept
		jump qubes-forward
	}
}
table ip qubes-firewall {
	chain qubes-forward {
	}
}
sent 3 rounds as uid 1000
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): B (service stopped)

0 packets captured
$ qvm-firewall e2e-b2b-cli list   (dom0 still shows)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

## C. start again: rules come back
active
sent 3 rounds as uid 1000
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): C (service started again)

0 packets captured

## D. restart race: client sends every 20 ms while e2e-b2b-fw runs systemctl restart qubes-firewall 5 times
active
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): D (5 restarts)

0 packets captured

## E. regression: accept rule lets traffic through, then drop again blocks it, with the service running
$ qvm-firewall e2e-b2b-cli reset; qvm-firewall e2e-b2b-cli list
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
sent 3 rounds as uid 1000
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): E1 (rule accept)
15:03:29.223649 vif91.0 In  IP 10.137.0.9.49034 > 198.51.100.77.53531: UDP, length 11
15:03:29.223692 vif91.0 In  IP 10.137.0.9.45260 > 198.51.100.77.http: Flags [S], seq 1216319713, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
15:03:29.774524 vif91.0 In  IP 10.137.0.9.34593 > 198.51.100.77.53531: UDP, length 11
15:03:29.774600 vif91.0 In  IP 10.137.0.9.45276 > 198.51.100.77.http: Flags [S], seq 783560791, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0
15:03:30.325216 vif91.0 In  IP 10.137.0.9.53379 > 198.51.100.77.53531: UDP, length 11
15:03:30.325286 vif91.0 In  IP 10.137.0.9.45286 > 198.51.100.77.http: Flags [S], seq 1791048459, win 64240, options [mss 1460,nop,nop,sackOK,nop,wscale 7], length 0

6 packets captured
$ qvm-firewall e2e-b2b-cli del accept; add drop
sent 3 rounds as uid 1000
--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): E2 (rule drop again)

0 packets captured
$ (in e2e-b2b-fw) journalctl -u qubes-firewall -b --no-pager | grep -ciE "error|traceback"
0
active
### end patched-fix05 2026-12-12T15:03:53Z
```

</details>

Written with AI assistance.

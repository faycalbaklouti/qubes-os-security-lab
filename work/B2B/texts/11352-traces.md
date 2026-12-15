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

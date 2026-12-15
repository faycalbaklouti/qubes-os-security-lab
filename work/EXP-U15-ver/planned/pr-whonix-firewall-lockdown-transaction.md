# Title
`enable-firewall: apply the lockdown in one transaction when possible [bug:low]`

# Target
- Repository: `Whonix/whonix-firewall`, base branch `master` (`919cbd69`, tag `19.6-1`)
- Commit: branch `u15-lockdown-transaction` (`f6357bcd`) in
  `/srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/src/whonix-firewall`, author
  `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned (the judge signs it)
- Patch: `/srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/finding-01/patch/0001-enable-firewall-apply-the-lockdown-in-one-transactio.patch`
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e4a2e2abd9d90267f664e0a43eb05e6a851203ee/proofs/Whonix__whonix-firewall__lockdown-transaction/README.md
- The report this PR answers: https://forums.whonix.org/t/23583 (a user's report from September 2026; a Whonix
  developer replied in posts 2 and 4)

# PR Body

When `systemctl restart whonix-firewall` fails on a running gateway, `firewall_lockdown()` deletes the loaded ruleset with one `nft` command and adds the drop policies with later ones. Until then the gateway filters nothing. viajred reported this in https://forums.whonix.org/t/23583, and the reply there was that for a firewall that is already loaded "applying atomically would be the better option".

This PR feeds the same nine statements to a single `nft --file -` call first. If `nft` refuses that transaction, the existing commands run as before, so the lockdown still applies as much as it can.

I measured it on a Qubes-Whonix 18 gateway that was connected to Tor, with `whonix-firewall` 3:19.5-1 and with the same package plus this commit. A process of `user` on the gateway sends test packets to 192.0.2.0/24 while a typo in `50_user.conf` makes the restart fail. Three failed restarts each:

| | 3:19.5-1 | with this PR |
|---|---|---|
| test packets seen on the sys-net uplink | 59, 95, 62 | 0, 0, 0 |
| time with no output filter | 456, 508, 129 ms | none, it is one transaction |
| ruleset after the failed restart | 3 drop chains | the same 3 drop chains |
| restart after fixing the typo, then a fetch through Tor from the workstation | works | works |

The impact is small, which is why the title says low. Only traffic that starts on the gateway is exposed, and a default gateway sends none. Workstation traffic did not leave the gateway in any run, because IP forwarding is off there.

Two concerns came up in the thread. The first was speed. Called on its own, the function took 131 to 147 ms with the nine commands and 30 to 72 ms with the transaction. The second was that an atomic lockdown must not fail as a whole. With an `nft` stand-in that refuses `--file`, the old commands ran and left the same three drop chains. A gateway that was booted with the typo in place came up locked down and sent no packet, with and without this change.

The thread also asked whether a failed restart should lock down at all, or keep the old ruleset. This PR does not change that. `whonix_firewall` run directly, as the menu entry does, already keeps the old ruleset when the new one fails to load; only the service path locks down. If you would rather have the service behave that way too, tell me and I will rework or close this.

Not tested: Non-Qubes-Whonix, the host firewall, a gateway with IPv6 enabled, and the fallback on a live gateway. The fallback ran in a separate network namespace on the gateway, with the real `nft` behind the stand-in. The numbers come from a nested test system, so the gap will have a different length on real hardware.

Logs, packet captures and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e4a2e2abd9d90267f664e0a43eb05e6a851203ee/proofs/Whonix__whonix-firewall__lockdown-transaction/README.md

<details>
<summary>Before: 3:19.5-1, third failed restart (output of the test script)</summary>

```text
##### [2026-12-13T01:37:38.568Z] trial 3: the failing restart
$ qvm-run -p -u root sys-whonix 'bash /run/u15/gw-fail-reload.sh'
/usr/local/etc/whonix_firewall.d/50_user.conf: INTERNAL_OPEN_PORTS+=" 91800 "
Job for whonix-firewall.service failed because the control process exited with error code.
See "systemctl status whonix-firewall.service" and "journalctl -xeu whonix-firewall.service" for details.
systemctl restart whonix-firewall: exit 1 after 17.21 s; state: failed
Dec 13 01:37:56 host enable-firewall[7821]: add rule inet nat prerouting iifname vif* ip6 daddr ::ffff:10.152.152.10 tcp dport 91800 counter redirect to :91800
Dec 13 01:37:56 host enable-firewall[7821]:                                                                                    ^^^^^
Dec 13 01:37:56 host enable-firewall[7821]: /var/lib/whonix-firewall/firewall.nft:77:82-86: Error: Service out of range
Dec 13 01:37:56 host enable-firewall[7821]: add rule inet nat prerouting iifname vif* ip6 daddr fd19:c33d:88bc::10 tcp dport 91800 counter redirect to :91800
Dec 13 01:37:56 host enable-firewall[7821]:                                                                                  ^^^^^
Dec 13 01:37:56 host enable-firewall[7161]: whonix-gateway-firewall ##################################################
Dec 13 01:37:56 host enable-firewall[7161]: whonix-gateway-firewall ERROR: Whonix firewall script failed!
Dec 13 01:37:56 host enable-firewall[7161]: whonix-gateway-firewall ##################################################
Dec 13 01:37:56 host systemd[1]: whonix-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 13 01:37:56 host systemd[1]: whonix-firewall.service: Failed with result 'exit-code'.
Dec 13 01:37:56 host systemd[1]: Failed to start whonix-firewall.service - Whonix firewall loader.
Dec 13 01:37:56 host systemd[1]: whonix-firewall.service: Consumed 5.628s CPU time, 8.3M memory peak.
-rw-r--r-- 1 root root 0 Dec 13 01:37 /run/anon-firewall/failed.status
{"label": "GW", "uid": 1000, "start": 1797125852.3520064, "udp_attempts": 5616, "udp_sendto_ok": 50, "udp_errors": {"EPERM": 5566}, "udp_ok_first": 1797125876.424523, "udp_ok_last": 1797125876.5688038, "tcp_syn_attempts": 1123, "end": 1797125879.1685412, "udp_ok_span_ms": 144.3}
{"label": "WS", "uid": 1000, "start": 1797125853.9741926, "udp_attempts": 6265, "udp_sendto_ok": 0, "udp_errors": {"EPERM": 6265}, "udp_ok_first": null, "udp_ok_last": null, "tcp_syn_attempts": 1253, "end": 1797125880.7627501}
--- nft ruleset events during the failed restart (epoch seconds, from 'nft monitor'):
1797125876.422826 delete table inet nat
1797125876.439862 delete table inet filter
1797125876.480494 add table inet nat
1797125876.499520 add table inet filter
1797125876.514503 add chain inet filter input { type filter hook input priority filter; policy drop; }
1797125876.551508 add chain inet filter forward { type filter hook forward priority filter; policy drop; }
1797125876.569046 add chain inet filter output { type filter hook output priority filter; policy drop; }
window with no output filter: 129.2 ms (delete table inet filter -> add chain inet filter output)
--- generations (one per nft transaction) during the restart: 7
--- probe packets that left sys-whonix (dst 192.0.2.0/24): 62
first 1797125876.700341 last 1797125876.844618 span 144.3 ms; udp 50, tcp 12; by source: 10.137.0.10=62
sys-net uplink (eth0): probe packets seen: 62
```

</details>

<details>
<summary>After: with this PR, first failed restart, then the restart with the typo fixed</summary>

```text
##### [2026-12-13T01:55:00.520Z] trial 1: the failing restart
$ qvm-run -p -u root sys-whonix 'bash /run/u15/gw-fail-reload.sh'
/usr/local/etc/whonix_firewall.d/50_user.conf: INTERNAL_OPEN_PORTS+=" 91800 "
Job for whonix-firewall.service failed because the control process exited with error code.
See "systemctl status whonix-firewall.service" and "journalctl -xeu whonix-firewall.service" for details.
systemctl restart whonix-firewall: exit 1 after 44.36 s; state: failed
Dec 13 01:55:50 host enable-firewall[4292]: add rule inet nat prerouting iifname vif* ip6 daddr ::ffff:10.152.152.10 tcp dport 91800 counter redirect to :91800
Dec 13 01:55:50 host enable-firewall[4292]:                                                                                    ^^^^^
Dec 13 01:55:50 host enable-firewall[4292]: /var/lib/whonix-firewall/firewall.nft:77:82-86: Error: Service out of range
Dec 13 01:55:50 host enable-firewall[4292]: add rule inet nat prerouting iifname vif* ip6 daddr fd19:c33d:88bc::10 tcp dport 91800 counter redirect to :91800
Dec 13 01:55:50 host enable-firewall[4292]:                                                                                  ^^^^^
Dec 13 01:55:50 host enable-firewall[3632]: whonix-gateway-firewall ##################################################
Dec 13 01:55:50 host enable-firewall[3632]: whonix-gateway-firewall ERROR: Whonix firewall script failed!
Dec 13 01:55:50 host enable-firewall[3632]: whonix-gateway-firewall ##################################################
Dec 13 01:55:51 host systemd[1]: whonix-firewall.service: Main process exited, code=exited, status=1/FAILURE
Dec 13 01:55:51 host systemd[1]: whonix-firewall.service: Failed with result 'exit-code'.
Dec 13 01:55:51 host systemd[1]: Failed to start whonix-firewall.service - Whonix firewall loader.
Dec 13 01:55:51 host systemd[1]: whonix-firewall.service: Consumed 7.883s CPU time, 8.2M memory peak.
-rw-r--r-- 1 root root 0 Dec 13 01:55 /run/anon-firewall/failed.status
{"label": "GW", "uid": 1000, "start": 1797126894.4436045, "udp_attempts": 4784, "udp_sendto_ok": 0, "udp_errors": {"EPERM": 4784}, "udp_ok_first": null, "udp_ok_last": null, "tcp_syn_attempts": 956, "end": 1797126953.7394938}
{"label": "WS", "uid": 1000, "start": 1797126895.2918167, "udp_attempts": 5688, "udp_sendto_ok": 0, "udp_errors": {"EPERM": 5688}, "udp_ok_first": null, "udp_ok_last": null, "tcp_syn_attempts": 1137, "end": 1797126954.73116}
--- nft ruleset events during the failed restart (epoch seconds, from 'nft monitor'):
1797126951.016784 delete table inet nat
1797126951.022611 delete table inet filter
1797126951.022612 add table inet nat
1797126951.023483 add table inet filter
1797126951.023588 add chain inet filter input { type filter hook input priority filter; policy drop; }
1797126951.023619 add chain inet filter forward { type filter hook forward priority filter; policy drop; }
1797126951.023646 add chain inet filter output { type filter hook output priority filter; policy drop; }
'delete table inet filter' and 'add chain inet filter output' are in the same nft transaction: no time without an output filter
--- generations (one per nft transaction) during the restart: 1
1797126951.023680 # new generation 13 by process 4297 (nft)
--- probe packets that left sys-whonix (dst 192.0.2.0/24): 0
sys-net uplink (eth0): probe packets seen: 0
##### [2026-12-13T01:56:05.482Z] trial 1: fix the typo, restart (normal successful reload), check Tor from the gateway and the workstation
$ qvm-run -p -u root sys-whonix 'bash /run/u15/gw-recover.sh'
systemctl restart whonix-firewall (config fixed): exit 0; state: active
Dec 13 01:56:08 host enable-firewall[4513]: 2026-12-13 01:56:08 - whonix-gateway-firewall - OK: Whonix firewall loaded.
      1 		type filter hook forward priority filter + 5; policy accept;
      3 		type filter hook forward priority filter; policy drop;
      1 		type filter hook input priority filter; policy drop;
      1 		type filter hook output priority filter; policy drop;
      2 		type nat hook output priority dstnat; policy accept;
250-status/bootstrap-phase=NOTICE BOOTSTRAP PROGRESS=100 TAG=done SUMMARY="Done"
250-status/circuit-established=1
250-network-liveness=up
fetch through Tor (gateway SocksPort), attempt 1: curl exit 0 {"IsTor":true,"IP":"171.25.193.81"}
$ qvm-run -p -u user anon-whonix 'curl -s --max-time 90 https://check.torproject.org/api/ip; echo'
{"IsTor":true,"IP":"193.218.118.128"}
```

</details>

<details>
<summary>The function on its own, and a boot with the typo in place</summary>

`firewall_lockdown()` from the installed file, called in a new network namespace after loading a small ruleset there. 3:19.5-1:

```text
--- nftables_cmd=nft (run 1)
  stand-in firewall loaded first: 4 base chains, 2 tables
  firewall_lockdown returned 0 after 147 ms, in 7 nft transactions
--- nftables_cmd=nft (run 2)
  firewall_lockdown returned 0 after 131 ms, in 7 nft transactions
--- nftables_cmd=nft (run 3)
  firewall_lockdown returned 0 after 147 ms, in 7 nft transactions
```

With this PR, first with the real `nft`, then with `nftables_cmd` set to a stand-in that refuses `--file` and passes everything else to the real `nft`:

```text
--- nftables_cmd=nft (run 1)
  stand-in firewall loaded first: 4 base chains, 2 tables
  firewall_lockdown returned 0 after 30 ms, in 1 nft transactions
--- nftables_cmd=nft (run 2)
  firewall_lockdown returned 0 after 30 ms, in 1 nft transactions
--- nftables_cmd=nft (run 3)
  firewall_lockdown returned 0 after 72 ms, in 1 nft transactions
--- nftables_cmd=/run/u15/nft-nofile (run 1)
  stand-in firewall loaded first: 4 base chains, 2 tables
nft-nofile: refusing --file (simulated failure)
  firewall_lockdown returned 0 after 203 ms, in 7 nft transactions
  ruleset afterwards:
    table inet nat {
    }
    table inet filter {
    	chain input {
    		type filter hook input priority filter; policy drop;
    	}

    	chain forward {
    		type filter hook forward priority filter; policy drop;
    	}

    	chain output {
    		type filter hook output priority filter; policy drop;
    	}
    }
```

Gateway booted with the typo in place, with this PR (`3:19.5-1+expu15fix2` is the version string of my test build). The capture ran in sys-firewall from before the gateway started; the last three lines are the same capture started again after the typo was fixed and Tor had connected:

```text
whonix-firewall 3:19.5-1+expu15fix2
cdcbf394165df47958342873e346664ed13875b6d533d7d4ef90a7644e92c31c  /usr/libexec/whonix-firewall/enable-firewall
whonix-firewall.service: failed
/run/anon-firewall/failed.status
table inet nat {
}
table inet filter {
	chain input {
		type filter hook input priority filter; policy drop;
	}

	chain forward {
		type filter hook forward priority filter; policy drop;
	}

	chain output {
		type filter hook output priority filter; policy drop;
	}
}
sys-firewall: /run/u15/C3-fix-19.5-1-boot-boot.pcap 24 bytes, 0 frames in total
IP packets sent by the gateway (src 10.137.0.10): 0
IP packets sent to the gateway (dst 10.137.0.10): 0
sys-firewall: /run/u15/C3-fix-19.5-1-boot-control-boot.pcap 23088 bytes, 203 frames in total
IP packets sent by the gateway (src 10.137.0.10): 84
IP packets sent to the gateway (dst 10.137.0.10): 119
```

</details>

Written with AI assistance.

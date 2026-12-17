A qube can send packets that its current firewall rules block when it connects to a net qube that still holds older rules for its address. The attacker is software in the qube, malicious or not, and it controls only its own traffic. The boundary it crosses is the qube's firewall rules, which qubes-firewall enforces in its net qube and which the [documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks) says can fully protect against unintentional leaks by non-malicious software. It needs the net qube to keep running with less strict rules for the qube's address. That happens after the user tightens the rules of a halted qube or of a qube behind another net qube, or when a new qube gets the address of a deleted one. The old rules apply until qubes-firewall has loaded the current ones, which takes seconds while it resolves the names of `dsthost=` rules or handles other qubes first. It happens with the default `sys-firewall`. I reproduced it on Qubes OS 4.3.2: with the stock package, packets to blocked addresses left the net qube in these cases, and with the fix none did.

qubesd publishes a qube's rules in the QubesDB of its net qube and leaves them there after the qube stops or moves to another net qube. With this change, qubesd replaces them with drop-all rules when the qube shuts down or changes its net qube. These are the rules qubesd already writes for an empty rule list, and removing the entries instead would make qubes-firewall [report a parse error](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L122-L123). The rules stay if another running qube behind the old net qube has the same address, which a manually set IP allows. If the QubesDB write fails, qubesd logs it and goes on with the shutdown or the net qube change, since the net qube may be shutting down too.

The old rules still apply to a qube that connects with the address before qubes-firewall has processed the drop-all rules. 4.3 is affected.

<details><summary><strong>Testing and verification</strong></summary>

The live test ran on bare-metal Qubes OS 4.3.2 with the stock qubes-core-dom0 4.3.53, then with 4.3.53 rebuilt with the fix, then with the stock package again, while a test DNS server made the lookups for `dsthost=` rules take 2.5 to about 10 seconds. With the stock package, 235 to 435 packets to blocked addresses left the net qube per case, and with the fix none did, except when qubes-firewall stayed busy the whole time the qube was away. The network regression checks passed on both packages, and with IPv6 and with a Debian 13 net qube, blocked packets passed with the stock package and none with the fix. The two new tests fail without the fix and pass with it, and each commit passes the repository's test and lint commands with only the failures main has in the test container. qubes-mirage-firewall wasn't tested, installing the fix doesn't clear rules already left behind, and the logs are on the [live test page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/README.md) and the [page with the per-commit runs](PROOF_URL).

</details>

<details><summary>Before: stock qubes-core-dom0 4.3.53, rules tightened while the qube was halted, then started</summary>

```text
F2-4: while halted, fw1 QubesDB for 10.137.0.11: 0000 = action=accept;policy = drop; chain on fw1: [accept; reject with icmp admin-prohibited; ]
F2-4: chain on fw1 1 s after qvm-start returned: [accept; reject with icmp admin-prohibited; ]
F2-4                         ok=527 b77=195 b78=194 syn=39 ok6=0 b6=0 vifs=vif3342.0 senders=1 blocked_from=+7.22s blocked_to=+11.21s span=3.99s blocked_via=vif3342.0:428
```

</details>

<details><summary>After: 4.3.53 with the fix, the same case</summary>

```text
F2-4: while halted, fw1 QubesDB for 10.137.0.11: policy = drop; chain on fw1: [reject with icmp admin-prohibited; ]
F2-4: chain on fw1 1 s after qvm-start returned: [reject with icmp admin-prohibited; ]
F2-4                         ok=329 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif3453.0 senders=1
```

`b77` and `b78` count the packets to the two blocked addresses that left the net qube.

</details>

<details><summary>Unit tests in qubes/tests/vm/mix/net.py</summary>

```text
main's code with the final tests:
2 failed, 13 passed, 1 skipped, 1 warning in 1.23s
the final tree:
15 passed, 1 skipped, 1 warning in 1.20s
the final tree with the fix commit reverted:
2 failed, 13 passed, 1 skipped, 1 warning in 1.26s
```

</details>

Related to QubesOS/qubes-issues#6733

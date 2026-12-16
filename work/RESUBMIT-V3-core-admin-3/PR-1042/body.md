A qube can send packets that its current firewall rules block when it connects to a net qube that still holds older rules for its address. Software in the qube, malicious or not, needs control only over its own traffic. This bypasses the qube's firewall rules, which qubes-firewall enforces in its net qube and which the [documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks) says can fully protect against unintentional leaks by non-malicious software. The net qube must keep running with less strict rules for that address. That happens after the user tightens the rules of a halted qube or of a qube behind another net qube, or when a new qube gets the address of a deleted one. The old rules apply until qubes-firewall loads the current ones. This takes seconds when it resolves `dsthost=` names or handles other qubes first. It happens with the default `sys-firewall`. I reproduced it on Qubes OS 4.3.2: with the stock package, packets to blocked addresses left the net qube in these cases, and with the fix none did.

When a qube shuts down or changes its net qube, qubesd leaves its firewall rules in the old net qube's QubesDB. It now replaces them with drop-all rules. qubesd already writes these rules for an empty rule list. Removing the entries instead would make qubes-firewall [report a parse error](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L122-L123). The rules stay if another running qube behind the old net qube has the same address, which a manually set IP allows. If the QubesDB write fails, qubesd logs the error and continues the shutdown or net qube change because the net qube may be shutting down too.

The old rules still apply if a qube connects with that address before qubes-firewall processes the drop-all rules. 4.3 is affected.

<details><summary><strong>Testing and verification</strong></summary>

The live test ran on bare-metal Qubes OS 4.3.2 with the stock qubes-core-dom0 4.3.53, then with 4.3.53 rebuilt with the fix, then with the stock package again, while a test DNS server made the lookups for `dsthost=` rules take 2.5 to about 10 seconds. With the stock package, 235 to 435 packets to blocked addresses left the net qube per case, and with the fix none did, except when qubes-firewall stayed busy the whole time the qube was away. The network regression checks passed on both packages, and with IPv6 and with a Debian 13 net qube, blocked packets passed with the stock package and none with the fix. The two new tests fail without the fix and pass with it, and each commit's test and lint results show only the failures seen on main in the test container. qubes-mirage-firewall wasn't tested, installing the fix doesn't clear rules already left behind, and the logs are on the [live test page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/README.md) and the [page with the per-commit runs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a2833b42918fd481f3da924b05969c0d3da98f29/proofs/QubesOS__qubes-core-admin__1042-commits/README.md).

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

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with no check by hand.

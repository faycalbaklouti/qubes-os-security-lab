A qube can send packets that its current firewall rules block when it connects to a net qube that still holds older rules for its address. The attacker is software in the qube, malicious or not, and it controls only its own traffic. It crosses the qube's firewall rules, which qubes-firewall enforces in its net qube. The documentation says the Qubes firewall "can fully protect against" unintentional leaks by non-malicious software ([type 3](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks)).

This needs a net qube that keeps running and still holds less strict rules for the qube's address. That happens after the user tightens the rules of a halted qube or of a qube behind another net qube. It also happens when a new qube gets the address of a deleted one. The old rules apply until qubes-firewall has loaded the current ones. That takes seconds while it resolves the names of `dsthost=` rules or handles other qubes first. It happens with the default sys-firewall, and 4.3 is affected. I reproduced it on Qubes OS 4.3.2: with the stock package, packets to blocked addresses left the net qube in these cases, and with the fix none did.

When a qube shuts down or changes net qubes, qubesd used to leave its rules in the old net qube's QubesDB. It now replaces them with the drop-all rules it already writes for an empty rule list. Removing the entries instead would make qubes-firewall report a [parse error](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L122-L123).

On a net qube change, qubesd saves the qube's addresses in `property-pre-set:netvm` and writes the rules in `property-set:netvm`. If another handler refuses the change, the rules stay in place, as ben-grande requested on [#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519). Since [default addresses depend on the net qube](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/mix/net.py#L49-L66), qubesd loses the old addresses if the qube switches to a net qube without IPv6 or to no net qube.

The rules stay if another running qube behind the old net qube shares the address through a manually set IP.

qubesd logs failed QubesDB writes and libvirt errors while checking whether another qube runs, then continues the shutdown or net qube change. The net qube may be shutting down too. So a failed write in `property-set:netvm` doesn't stop a default_netvm change for the other qubes. ben-grande pointed this out on [#1044](https://github.com/QubesOS/qubes-core-admin/pull/1044#issuecomment-7821201640) for detaching the old net qube, and this PR doesn't depend on how #1044 handles it.

The old rules can still apply until qubes-firewall has processed the drop-all rules, or if writing them fails.

#1044 also moves detachment of the old net qube to `property-set:netvm`. The PRs conflict, so I'll rebase whichever merges second.

<details><summary><strong>Testing and verification</strong></summary>

On bare-metal Qubes OS 4.3.2, I compared stock qubes-core-dom0 4.3.53 and both versions of this PR, each rebuilt from v4.3.53. After a default_netvm change with two running qubes, the old net qube kept their accept rules with the stock package. With this PR it held only the drop policy, which qubes-firewall applied. In one run, libvirt failed while qubesd checked whether the qube sharing the first qube's address was running. The previous version stopped the default_netvm change at the first qube, and this version logged a warning, blocked the second qube's address and finished the change. On 17 Dec I tested packets with the previous version, which takes the same path in those cases. With the stock package, 247 to 415 packets to blocked addresses left the net qube per case. With the fix none did, except when qubes-firewall stayed busy the whole time the qube was away. The new tests fail on main and earlier versions. In the test container, each commit passes the repository's tests and lint except for main's existing failures. I didn't test qubes-mirage-firewall or a Debian net qube, and the logs are on the proof page (PROOF_URL).

</details>

<details><summary>Default net qube change with two running qubes: the old net qube's rules for one of them</summary>

```text
stock 4.3.53:  old net qube, QubesDB for qube1 (10.137.0.13): 0000 = action=accept;policy = drop;
               old net qube, nft for qube1 (10.137.0.13): accept reject with icmp admin-prohibited
this PR:       old net qube, QubesDB for qube1 (10.137.0.13): policy = drop;
               old net qube, nft for qube1 (10.137.0.13): reject with icmp admin-prohibited
```

</details>

<details><summary>Default net qube change when libvirt fails for the other qube with qube1's address</summary>

```text
previous version:  exit code 1
  libvirt.libvirtError: Domain not found: no domain with matching uuid '76912793-9fde-47d9-b28d-34645247ceb1' (sharer)
  old net qube, QubesDB for qube2 (10.137.0.15): base=[Failed to read /qubes-firewall/10.137.0.15]
this PR:           exit code 0
  WARNING: vm.qube1: Cannot block traffic in netvm: Domain not found: no domain with matching uuid '76912793-9fde-47d9-b28d-34645247ceb1' (sharer)
  old net qube, QubesDB for qube2 (10.137.0.15): base=[] policy = drop;
```

The sharer has qube1's address set manually. Its libvirt domain was removed outside qubesd, so checking whether it runs fails.

</details>

<details><summary>Unit tests (test_213, test_208, test_209 and qubes/tests/vm/mix/net.py)</summary>

```text
main's code with these tests:
3 failed, 15 passed, 1 skipped, 1 warning
the PR's previous version (c99659fd) with these tests:
2 failed, 16 passed, 1 skipped, 1 warning, 2 errors
this branch:
18 passed, 1 skipped, 1 warning
```

</details>

Related to QubesOS/qubes-issues#6733

Written with AI assistance: Claude Opus 5.5 and Gemini 4 Neon found the bug, Claude Fable 5.2 and Claude Opus 5.5 wrote the patch, Claude Opus 5.5 wrote this text, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed them, and AI models ran the tests with no check by hand.

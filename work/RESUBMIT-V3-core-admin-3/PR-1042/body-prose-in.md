A qube can send packets that its current firewall rules block when it connects to a net qube that still holds older rules for its address. The attacker is software in the qube, malicious or not, and it controls only its own traffic. The boundary is the qube's firewall rules, which qubes-firewall enforces in its net qube. The documentation says the Qubes firewall "can fully protect against" unintentional leaks by non-malicious software ([type 3](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks)).

For this to happen, the net qube has to keep running and still hold less strict rules for the qube's address. That happens after the user tightens the rules of a halted qube or of a qube behind another net qube. It also happens when a new qube gets the address of a deleted one. The old rules apply until qubes-firewall has loaded the current ones. That takes seconds while it resolves the names of `dsthost=` rules or handles other qubes first. It happens with the default `sys-firewall`, and 4.3 is affected. I reproduced it on Qubes OS 4.3.2: with the stock package, packets to blocked addresses left the net qube in these cases, and with the fix none did.

qubesd publishes a qube's rules in the QubesDB of its net qube. It leaves them there after the qube stops or moves to another net qube. With this change, qubesd replaces them with drop-all rules when the qube shuts down or changes its net qube. These are the rules qubesd already writes for an empty rule list. Removing the entries instead would make qubes-firewall report a [parse error](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L122-L123).

On a net qube change, qubesd saves the qube's addresses in `property-pre-set:netvm` and writes the drop-all rules in `property-set:netvm`. If another handler refuses the change, the firewall rules stay as they were. ben-grande asked for this on [#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519). The addresses are saved first because the [default addresses depend on the net qube](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/mix/net.py#L49-L66). After the change, qubesd no longer knows the old ones when the qube has no net qube, or when its new net qube has no IPv6.

The rules stay if another running qube behind the old net qube has the same address, which a manually set IP allows. If the QubesDB write fails, qubesd logs it and goes on with the shutdown or the net qube change, since the net qube may be shutting down too.

One limitation remains. The old rules still apply to a qube that connects with the address before qubes-firewall has processed the drop-all rules.

MOVE_PR_URL moves the detach of the old net qube to `property-set:netvm` in the same way. The two PRs conflict in `qubes/vm/mix/net.py`, and I'll rebase whichever is merged second.

<details><summary><strong>Testing and verification</strong></summary>

The live test ran on bare-metal Qubes OS 4.3.2. It used the stock qubes-core-dom0 4.3.53, then 4.3.53 rebuilt with this fix, then the stock package again. A test DNS server made the lookups for `dsthost=` rules take 2.5 to about 10 seconds. With the stock package, 251 to 409 packets to blocked addresses left the net qube per case. With the fix none did, except when qubes-firewall stayed busy the whole time the qube was away. The same held for IPv6, including a move to a net qube without IPv6, and the network regression checks passed on both packages. The new tests fail on main and on the earlier version of this PR. Each commit passes the repository's test and lint commands, with only the failures main has in the test container. I didn't test qubes-mirage-firewall or a Debian net qube in this run. Installing the fix doesn't clear rules already left behind. The logs are on the [proof page](PROOF_URL).

</details>

<details><summary>Before: stock qubes-core-dom0 4.3.53, rules tightened while the qube was halted, then started</summary>

```text
F2-4                         ok=527 b77=186 b78=186 syn=37 ok6=0 b6=0 vifs=vif953.0 senders=1 blocked_from=+7.26s blocked_to=+11.08s span=3.82s blocked_via=vif953.0:409
V2-second-net-qube-without-ipv6 ok=518 b77=133 b78=133 syn=27 ok6=444 b6=71 vifs=vif1038.0,vif1042.0 senders=1 blocked_from=+0.44s blocked_to=+3.15s span=2.71s blocked_via=vif1038.0:364
```

</details>

<details><summary>After: 4.3.53 with the fix, the same cases</summary>

```text
F2-4                         ok=325 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif1044.0 senders=1
V2-second-net-qube-without-ipv6 ok=386 b77=0 b78=0 syn=0 ok6=376 b6=0 vifs=vif1129.0,vif1133.0 senders=1
```

`b77`, `b78` and `b6` count the packets to blocked addresses that left the net qube. F2-4 is a qube whose rules were tightened while it was halted. V2 is a qube moved away and back while the other net qube had no IPv6.

</details>

<details><summary>Unit tests in qubes/tests/vm/mix/net.py</summary>

```text
main's code with these tests:
2 failed, 14 passed, 1 skipped, 1 warning
the PR's previous version (8cde6933) with these tests:
2 failed, 14 passed, 1 skipped, 1 warning
this branch:
16 passed, 1 skipped, 1 warning
```

</details>

Related to QubesOS/qubes-issues#6733

Written with AI assistance: Claude Opus 5.5 and Gemini 4 Neon found the bug, Claude Fable 5.2 and Claude Opus 5.5 wrote the patch, Claude Opus 5.5 wrote this text, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed them, and AI models ran the tests with no check by hand.

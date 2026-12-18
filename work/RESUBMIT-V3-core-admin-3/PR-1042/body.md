A qube can send packets that its current firewall rules block when it connects to a net qube that still holds older rules for its address. The attacker is software in the qube, malicious or not, and it controls only its own traffic. The boundary is the qube's firewall rules, which qubes-firewall enforces in its net qube. The documentation says the Qubes firewall "can fully protect against" unintentional leaks by non-malicious software ([type 3](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks)).

This needs a net qube that keeps running and still holds less strict rules for the qube's address. That happens after the user tightens the rules of a halted qube or of a qube behind another net qube, or when a new qube gets the address of a deleted one. The old rules apply until qubes-firewall has loaded the current ones. That takes seconds while it resolves the names of `dsthost=` rules or handles other qubes first. It happens with the default sys-firewall. I reproduced it on Qubes OS 4.3.2: with the stock package, packets to blocked addresses left the net qube in these cases, and with the fix none did.

qubesd leaves a qube's rules in its net qube's QubesDB after the qube stops or moves to another net qube. 4.3 is affected too. On shutdown or a net qube change, qubesd now writes the same drop-all rules it uses for an empty rule list. Removing the entries instead would make qubes-firewall report a [parse error](https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L122-L123).

On a net qube change, qubesd saves the qube's addresses in `property-pre-set:netvm` and writes the rules in `property-set:netvm`. If another handler refuses the change, the rules stay intact, as ben-grande requested on [#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519). Since [default addresses depend on the net qube](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/mix/net.py#L49-L66), qubesd loses the old addresses if the qube ends up without a net qube or its new net qube lacks IPv6.

The rules stay if another running qube behind the old net qube has the same address, which a manually set IP allows. The net qube may be shutting down too, so qubesd logs QubesDB write failures or libvirt errors checking whether the other qube runs and continues the shutdown or net qube change. A failed write in `property-set:netvm` therefore doesn't stop a default_netvm change for other qubes. ben-grande pointed out that problem for detaching the old net qube on [#1044](https://github.com/QubesOS/qubes-core-admin/pull/1044#issuecomment-7821201640), and this PR doesn't depend on how #1044 handles it.

The old rules can still apply until qubes-firewall processes the drop-all rules or if the write fails. #1044 also moves detachment of the old net qube to `property-set:netvm`, so the PRs conflict. I'll rebase whichever merges second.

<details><summary><strong>Testing and verification</strong></summary>

I compared the stock qubes-core-dom0 4.3.53 with both versions of this PR on bare-metal Qubes OS 4.3.2, each rebuilt from v4.3.53. After a default_netvm change, the old net qube kept two running qubes' accept rules with stock but only the drop policy with this PR, which qubes-firewall applied. When libvirt failed for another qube sharing the first qube's address, the previous version stopped the default_netvm change at the first qube, while this version logged a warning and finished it. The packet test of 17 Dec ran the previous version, which takes the same path: with stock, 247 to 415 packets to blocked addresses left the net qube per case, and with the fix none did. I didn't test qubes-mirage-firewall or a Debian net qube, and the unit, CI and live logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5b874c0d4d5139b239aa1b849183fcd8ae37ba8f/proofs/QubesOS__qubes-core-admin__1042-rule1044/README.md).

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

The sharer is the qube with qube1's manually set address. Its libvirt domain was removed outside qubesd, so checking whether it runs fails.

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

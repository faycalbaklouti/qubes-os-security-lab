# Facts for the description of QubesOS/qubes-core-admin#1042 (revision of 18 Dec 2026)

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3) on 18 Dec 2026, after the shape round said `ship` for tree cf760e76 (two commits on main fb2b66d8: the fix a864a366, then its tests 9bcf46d5). Sources: the final diff, and the proof page (PROOF_URL): this lane's live runs of 18 Dec on bare-metal Qubes OS 4.3.2, its unit and CI runs, and, in its subfolder, the packet test of 17 Dec of the previous version of this change.

Placement: V visible, T in the bold Testing and verification fold, F in a plain fold below it, X leave out.

Title (unchanged): `Block a qube's address in the netvm it leaves [sec:low]`

## What breaks (V, first; the first sentence names no file or function)

1. A qube can send packets that its current firewall rules block when it connects to a net qube that still holds older rules for its address.

## Security grounds (V, right after the first sentence; unchanged from the posted body)

2. Attacker: software in the qube, malicious or not. It controls only its own traffic.
3. Boundary: the qube's firewall rules, which qubes-firewall enforces in its net qube. The documentation says the Qubes firewall "can fully protect against" unintentional leaks by non-malicious software (https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks, type 3).
4. Precondition: the net qube keeps running and still holds less strict rules for the qube's address. That happens after the user tightens the rules of a halted qube or of a qube behind another net qube, or when a new qube gets the address of a deleted one. The old rules apply until qubes-firewall has loaded the current ones, which takes seconds while it resolves the names of `dsthost=` rules or handles other qubes first. It happens with the default `sys-firewall`.
5. Shown: one clause without numbers, with "reproduced": "I reproduced it on Qubes OS 4.3.2: with the stock package, packets to blocked addresses left the net qube in these cases, and with the fix none did."

## Cause and change (V)

6. qubesd publishes a qube's rules in the QubesDB of its net qube and leaves them there after the qube stops or moves to another net qube.
7. qubesd now replaces them with drop-all rules when the qube shuts down or changes its net qube. These are the rules qubesd already writes for an empty rule list. Removing the entries instead would make qubes-firewall report a parse error (https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L122-L123).
8. On a net qube change, qubesd saves the qube's addresses in `property-pre-set:netvm` and writes the rules in `property-set:netvm`, so a change that another handler refuses leaves the firewall rules as they were. ben-grande asked for this on #1029 (https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519). One or two sentences.
9. Why the addresses are saved first, one sentence: the default addresses depend on the net qube (https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/mix/net.py#L49-L66), so after the change qubesd no longer knows the old ones when the qube has no net qube, or its new net qube has no IPv6.
10. The rules stay if another running qube behind the old net qube has the same address, which a manually set IP allows.
11. qubesd logs a failed QubesDB write, or a libvirt error while checking whether such another qube runs, and goes on with the shutdown or the net qube change. The net qube may be shutting down too.
12. The #1044 tie-in (V, one sentence, right after fact 11; required): so a failed write in `property-set:netvm` doesn't stop a default_netvm change for the other qubes, which ben-grande pointed out for detaching the old net qube on #1044 (https://github.com/QubesOS/qubes-core-admin/pull/1044#issuecomment-7821201640), and it doesn't depend on how #1044 handles that.
13. The one limitation (V, one sentence): the old rules can still apply until qubes-firewall has processed the drop-all rules, or if writing them fails.
14. 4.3 is affected (one clause).
15. #1044 (V, one sentence, after the limitation): #1044 moves the detach of the old net qube to `property-set:netvm` in the same way. The two PRs conflict, and I'll rebase whichever is merged second.

## Testing and verification (T: exactly five sentences, one per fact below, in this order; nothing else in this fold; no semicolons)

16. I compared the stock qubes-core-dom0 4.3.53 with both versions of this PR on bare-metal Qubes OS 4.3.2, each rebuilt from v4.3.53.
17. After a default_netvm change, the old net qube kept the accept rules of two running qubes with stock, and with this PR it held only the drop policy, which qubes-firewall applied.
18. When libvirt failed for another qube with the first qube's address, the previous version stopped the default_netvm change at the first qube, and this version logged a warning and finished the change.
19. The packet test of 17 Dec ran the previous version, which takes the same path: with stock, 247 to 415 packets to blocked addresses left the net qube per case, and with the fix none did.
20. I didn't test qubes-mirage-firewall or a Debian net qube, and the unit, CI and live logs are on the proof page (PROOF_URL).

## Decisive lines (F: one plain fold each; the test qubes have role names in these excerpts)

21. Fold "Default net qube change with two running qubes: the old net qube's rules for one of them":

```text
stock 4.3.53:  old net qube, QubesDB for qube1 (10.137.0.13): 0000 = action=accept;policy = drop;
               old net qube, nft for qube1 (10.137.0.13): accept reject with icmp admin-prohibited
this PR:       old net qube, QubesDB for qube1 (10.137.0.13): policy = drop;
               old net qube, nft for qube1 (10.137.0.13): reject with icmp admin-prohibited
```

22. Fold "Default net qube change when libvirt fails for the other qube with qube1's address":

```text
previous version:  exit code 1
  libvirt.libvirtError: Domain not found: no domain with matching uuid '76912793-9fde-47d9-b28d-34645247ceb1' (sharer)
  old net qube, QubesDB for qube2 (10.137.0.15): base=[Failed to read /qubes-firewall/10.137.0.15]
this PR:           exit code 0
  WARNING: vm.qube1: Cannot block traffic in netvm: Domain not found: no domain with matching uuid '76912793-9fde-47d9-b28d-34645247ceb1' (sharer)
  old net qube, QubesDB for qube2 (10.137.0.15): base=[] policy = drop;
```

One line under it: the sharer is the qube with qube1's manually set address. Its libvirt domain was removed outside qubesd, so checking whether it runs fails.

23. Fold "Unit tests (test_213, test_208, test_209 and qubes/tests/vm/mix/net.py)":

```text
main's code with these tests:
3 failed, 15 passed, 1 skipped, 1 warning
the PR's previous version (c99659fd) with these tests:
2 failed, 16 passed, 1 skipped, 1 warning, 2 errors
this branch:
18 passed, 1 skipped, 1 warning
```

## Trailer (last lines, in this order)

24. `Related to QubesOS/qubes-issues#6733` (not `Fixes`: the limitation in fact 13 remains).
25. Don't write an AI disclosure or a model list. The disclosure sentence is added after the text is written.

## Leave out (X)

- The PR's history, the councils, how the design was found (the naive move, the load loop, the stopping-qube case, the dispid-0 disposable), the commit layout.
- Lab, host, lane and model names, and the real names of the test qubes. Don't mention timing precision below a second.
- The libvirt-outage step (it fails on every package in qubesd's own check on 4.3.53, before this code), the loop start check and the package names; they are on the proof page.

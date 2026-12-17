# Facts for the description of QubesOS/qubes-core-admin#1042 (revision of 17 Dec 2026)

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3) on 17 Dec 2026, after the shape round said `ship` for tree c99659fd (two commits on main fb2b66d8: the fix 370d5942, then its tests fe27dd89). Sources: the final diff, this lane's live run on bare-metal Qubes OS 4.3.2 and its unit and CI runs (PROOF_URL), and the earlier live run (LIVE_URL).

Placement: V visible, T in the bold Testing and verification fold, F in a plain fold below it, X leave out.

Title (unchanged): `Block a qube's address in the netvm it leaves [sec:low]`

## What breaks (V, first; the first sentence names no file or function)

1. A qube can send packets that its current firewall rules block when it connects to a net qube that still holds older rules for its address.

## Security grounds (V, right after the first sentence; unchanged from the posted body)

2. Attacker: software in the qube, malicious or not. It controls only its own traffic.
3. Boundary: the qube's firewall rules, which qubes-firewall enforces in its net qube. The documentation says the Qubes firewall "can fully protect against" unintentional leaks by non-malicious software (https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks, type 3).
4. Precondition: the net qube keeps running and still holds less strict rules for the qube's address. That happens after the user tightens the rules of a halted qube or of a qube behind another net qube, or when a new qube gets the address of a deleted one. The old rules apply until qubes-firewall has loaded the current ones, which takes seconds while it resolves the names of `dsthost=` rules or handles other qubes first. It happens with the default `sys-firewall`.
5. Shown: in one clause without numbers, with "reproduced": "I reproduced it on Qubes OS 4.3.2: with the stock package, packets to blocked addresses left the net qube in these cases, and with the fix none did."

Keep one parenthetical per sentence and no semicolons.

## Cause and change (V)

6. qubesd publishes a qube's rules in the QubesDB of its net qube and leaves them there after the qube stops or moves to another net qube.
7. qubesd now replaces them with drop-all rules when the qube shuts down or changes its net qube. These are the rules qubesd already writes for an empty rule list. Removing the entries instead would make qubes-firewall report a parse error (https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L122-L123).
8. On a net qube change, qubesd saves the qube's addresses in `property-pre-set:netvm` and writes the rules in `property-set:netvm`, so a change that another handler refuses leaves the firewall rules as they were. ben-grande asked for this on #1029 (https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519: "pre_event handlers should really avoid writing things"). Say it in one or two sentences.
9. Why the addresses are saved first, one sentence: the default addresses depend on the net qube (https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/mix/net.py#L49-L66), so after the change qubesd no longer knows the old ones when the qube has no net qube, or its new net qube has no IPv6.
10. The rules stay if another running qube behind the old net qube has the same address, which a manually set IP allows.
11. If the QubesDB write fails, qubesd logs it and goes on with the shutdown or the net qube change, since the net qube may be shutting down too.
12. The one limitation (V, one sentence): the old rules still apply to a qube that connects with the address before qubes-firewall has processed the drop-all rules.
13. 4.3 is affected (one clause).
14. The move PR (V, one sentence, after the limitation): MOVE_PR_URL moves the detach of the old net qube to `property-set:netvm` in the same way. The two PRs conflict in `qubes/vm/mix/net.py`, and I'll rebase whichever is merged second. Write MOVE_PR_URL literally; the pipeline fills in the link.

## Testing and verification (T: four or five short sentences, in this order, close to this wording; no semicolons)

15. The live test ran on bare-metal Qubes OS 4.3.2 with KSM off, with the stock qubes-core-dom0 4.3.53, then 4.3.53 rebuilt with this fix, then the stock package again, while a test DNS server made the lookups for `dsthost=` rules take 2.5 to about 10 seconds.
16. With the stock package, 247 to 415 packets to blocked addresses left the net qube per case, and with the fix none did, except when qubes-firewall stayed busy the whole time the qube was away.
17. The same held for IPv6, including a move to a net qube without IPv6, and the network regression checks passed on both packages.
18. The new tests fail on main and on the earlier version of this PR, and each commit passes the repository's test and lint commands with only the failures main has in the test container.
19. qubes-mirage-firewall and a Debian net qube weren't tested in this run, installing the fix doesn't clear rules already left behind, and the logs are on the [proof page](PROOF_URL).

## Decisive lines (F: one plain fold each, the lines verbatim)

20. Fold "Before: stock qubes-core-dom0 4.3.53, rules tightened while the qube was halted, then started":

```text
F2-4                         ok=527 b77=186 b78=186 syn=37 ok6=0 b6=0 vifs=vif953.0 senders=1 blocked_from=+7.26s blocked_to=+11.08s span=3.82s blocked_via=vif953.0:409
V2-second-net-qube-without-ipv6 ok=518 b77=133 b78=133 syn=27 ok6=444 b6=71 vifs=vif1038.0,vif1042.0 senders=1 blocked_from=+0.44s blocked_to=+3.15s span=2.71s blocked_via=vif1038.0:364
```

21. Fold "After: 4.3.53 with the fix, the same cases":

```text
F2-4                         ok=325 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif1044.0 senders=1
V2-second-net-qube-without-ipv6 ok=386 b77=0 b78=0 syn=0 ok6=376 b6=0 vifs=vif1129.0,vif1133.0 senders=1
```

One line under the second fold: `b77`, `b78` and `b6` count the packets to blocked addresses that left the net qube. F2-4 is a qube whose rules were tightened while it was halted. V2 is a qube moved away and back while the other net qube had no IPv6.

22. Fold "Unit tests in qubes/tests/vm/mix/net.py":

```text
main's code with these tests:
2 failed, 14 passed, 1 skipped, 1 warning
the PR's previous version (8cde6933) with these tests:
2 failed, 14 passed, 1 skipped, 1 warning
this branch:
16 passed, 1 skipped, 1 warning
```

## Trailer (last lines, in this order)

23. `Related to QubesOS/qubes-issues#6733` (not `Fixes`: the limitation in fact 12 remains).
24. Don't write an AI disclosure or a model list. The disclosure sentence is added after the text is written.

## Leave out (X)

- The PR's history, the councils, how the move was found (the naive move, the load loop and the stopping-qube cases), the commit layout.
- Lab, host, lane and model names. Don't mention timing precision below a second.
- The fast-lookup runs, the regression case list and the earlier live run's numbers (they are on the proof pages).

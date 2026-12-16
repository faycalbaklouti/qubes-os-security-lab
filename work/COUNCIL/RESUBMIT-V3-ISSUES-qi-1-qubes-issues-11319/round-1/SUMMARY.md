# Council RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11319, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11319/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Updating qubes-core-dom0 restarts qubesd, and a disposable that inherits a temporary rule from its disposable template ends up in the same state." WITH "Updating qubes-core-dom0 restarts qubesd. A disposable is also affected if it inherits a temporary rule from its disposable template."
- REPLACE "I tested this on 4.3.2. Eight seconds after its expiry time, the accept rule was still in the firewall qube's QubesDB and 3 of 3 pings got through. At the same time, `qvm-firewall` in dom0 listed only the drop rule." WITH "On 4.3.2, all 3 pings got through 8 s after expiry even though `qvm-firewall` in dom0 listed only the drop rule."
- REPLACE "In another run, a 40 s rule was still enforced 10 minutes after it expired." WITH "In another run, a 40 s rule remained in effect 10 minutes past expiry."
- REPLACE "The net qube of `test-fw` is at 10.137.0.11 here. Put in the addresses from your system." WITH "Replace 10.137.0.11 with the IP of `test-fw`'s net qube."
- REPLACE "After the expiry time, the firewall qube has only the drop rule and the pings fail." WITH "After expiry, the firewall qube has only the drop rule and pings fail."
- REPLACE "The expiry timer is started only when the rules are saved." WITH "Only saving the rules starts the expiry timer."
- REPLACE "Fix: QubesOS/qubes-core-admin#999 also starts the timer when rules are loaded and when they are copied into a disposable." WITH "Fix: QubesOS/qubes-core-admin#999 also starts the timer in both cases."
- REPLACE "I didn't test a reboot. Going by the code, it should have the same effect if the qube starts again before the rule expires. I also didn't test traffic other than ICMP echo. Only R4.3 was tested." WITH "I tested only ICMP echo on R4.3. I didn't test a reboot, but the code suggests the same effect if the qube restarts before expiry."

### Reader

1. A temporary firewall rule can remain in effect after it expires if qubesd restarts while the rule is active. Dom0 shows the rule as gone, but the firewall qube still allows the traffic. Disposables can inherit the same problem from their templates.

2. Users who grant temporary network access can unknowingly leave it open, even after a routine package update. A compromised qube can continue sending traffic that should have been blocked. The report demonstrates this with ICMP echo.

3. QubesOS/qubes-core-admin#999 starts the expiry timer when rules are loaded after a restart or copied into a disposable.

4. Only saving rules currently starts the timer. Loading and copying bypass that step, so nothing tells the firewall qube to remove the expired rule.

5. I'd check that the fix handles multiple expiry times, rules already expired when loaded, and disposables inheriting temporary rules. I'd also ask whether the workaround is safe for arbitrary rulesets, since deleting rule 0 could remove an unrelated rule.

6. I skimmed or would have skipped:
   - “It controls only its own traffic and needs no exploit.”
   - “I didn't test a reboot, but the code suggests the same effect if the qube restarts before expiry.”
   - “Written with AI assistance: the AI found the bug, ran the live tests and wrote this text.”
   - “No person re-ran the steps by hand.”

7. There is no “Testing and verification” section. I'd open “Output 8 s after expiry” to confirm the discrepancy between dom0 and the firewall qube, then look for the post-fix results in the linked PR.

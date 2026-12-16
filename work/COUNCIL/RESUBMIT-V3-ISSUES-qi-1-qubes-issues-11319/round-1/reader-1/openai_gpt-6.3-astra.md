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

1. A temporary firewall rule can stay in effect after it expires if qubesd restarts or a disposable inherits the rule. Dom0 shows that access has been revoked, but the firewall qube still allows the traffic.

2. Users who grant temporary network access can inadvertently leave it open after a qubes-core-dom0 update. A compromised qube can continue using that access. The report demonstrates this with ICMP echo on R4.3.

3. QubesOS/qubes-core-admin#999 starts the expiry timer when loading rules after a restart and when copying rules into a disposable.

4. Saving rules already starts the timer. The other two paths omit that step, so the firewall qube never receives the update at expiry.

5. I'd check that both paths enforce the original expiry time, that multiple temporary rules expire independently, and that saving rules again doesn't leave duplicate timers. I'd also ask whether the workaround assumes the temporary rule has already expired, since deleting rule 0 before expiry could remove a valid rule.

6. I would have skimmed these sentences:
   - “It controls only its own traffic and needs no exploit.”
   - “On Qubes OS 4.3.2, all 3 pings got through 8 s after expiry despite dom0 listing only the drop rule.”
   - “Written with AI assistance: the AI found the bug, ran the live tests and wrote this text, and no person re-ran the steps by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open “Output 8 s after expiry” to compare the two rule listings with the ping results. I'd look in the linked PR for evidence that the fix works in both cases.

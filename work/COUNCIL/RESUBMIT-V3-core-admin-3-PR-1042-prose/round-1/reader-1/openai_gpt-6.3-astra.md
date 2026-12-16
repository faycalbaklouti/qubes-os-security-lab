1. A net qube can briefly enforce stale firewall rules when a qube connects using an address it has seen before. The patch replaces those rules with drop-all rules when the previous connection ends, but a race remains if the address comes back into use too quickly.

2. Software in a qube can send packets to destinations the user has blocked, even with the default `sys-firewall`. This affects users who tighten rules while a qube is halted or connected elsewhere, or whose new qube inherits a deleted qube's address. The exposure can last seconds.

3. On shutdown or a net qube change, qubesd writes drop-all rules to the old net qube's QubesDB unless another running qube there shares the address. If the write fails, qubesd logs the error and lets the operation continue.

4. qubesd already knows how to write drop-all rules for an empty rule list. Deleting the entries would cause a parse error in qubes-firewall. A failed write shouldn't prevent shutdown because the net qube itself may be shutting down.

5. How often does the remaining race occur during a normal restart or a quick switch back to the previous net qube? Can qubes-firewall miss the intermediate drop-all rules entirely? I'd also check that a running qube sharing the address keeps its connectivity and that the reconnecting qube regains access to permitted destinations.

6. I would have skimmed these sentences:

   > This bypasses the qube's firewall rules, which qubes-firewall enforces in its net qube and which the [documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks) says can fully protect against unintentional leaks by non-malicious software.

   > The net qube must keep running with less strict rules for that address.

   > I reproduced it on Qubes OS 4.3.2: with the stock package, packets to blocked addresses left the net qube in these cases, and with the fix none did.

   > 4.3 is affected.

7. Yes. The visible before/after summaries cover only the halted-qube case. I'd open the testing section to see whether the other two cases were exercised, how quickly the qube reconnected, and whether the tests covered the remaining race.

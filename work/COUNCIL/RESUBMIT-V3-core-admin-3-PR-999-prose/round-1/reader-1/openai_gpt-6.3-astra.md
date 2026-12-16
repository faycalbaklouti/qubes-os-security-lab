1. Temporary firewall rules can remain in effect after they expire, even though `qvm-firewall` no longer lists them. The fix restores expiry timers after a qubesd restart and when a disposable inherits its firewall rules.

2. Users who grant temporary network access can unknowingly leave that access open. A compromised qube can keep using it after the deadline if qubesd restarted before expiry or the qube inherited the rule from its disposable template.

3. Loading or cloning rules now starts the expiry timer. At startup, qubesd loads every qube's firewall, warns if a file can't be loaded and continues. The timer saves the rules from memory, removing expired rules from memory and disk.

4. Previously, only saving rules started the timer. Reloading from disk at expiry would also replace a disposable's inherited rules with the default rule, so the timer needs to use the rules in memory.

5. I'd check what happens when a rule expires while qubesd is down, whether changing or deleting a rule cancels the old timer, and whether expiry preserves the disposable's other inherited rules. I'd also check the startup cost of loading every firewall and what happens to network access when `firewall.xml` is invalid.

6. I would have skimmed these sentences:

   > A compromised qube controls only its own traffic.

   > It needs no exploit to bypass its firewall because the net qube enforcing it keeps the expired accept rule.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with no check by hand.

7. Yes. The visible text says both cases were reproduced, but the before-and-after summaries mention only the restart. I'd open the section to see how the disposable case was tested and whether rules that weren't due to expire still worked.

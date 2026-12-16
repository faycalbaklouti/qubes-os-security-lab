# Council RESUBMIT-V3-core-admin-3-PR-999-prose, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md.round1: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 37 s |
| reader body.md.round1: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md.round1

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-3-PR-999-prose/round-1/cut-body.md.round1` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A temporary firewall rule stays in force in the net qube after it expires, if qubesd restarts before the rule expires or if a disposable inherits the rule from its disposable template." WITH "The net qube keeps enforcing an expired firewall rule if qubesd restarted before expiry or a disposable inherited the rule from its disposable template."
- REPLACE "`qvm-firewall <qube> list` then no longer shows the rule, but the net qube keeps applying it." WITH "`qvm-firewall <qube> list` no longer shows the rule."
- REPLACE "The attacker is a compromised qube. It controls only its own traffic and needs no exploit, because its net qube, which enforces the firewall from outside, keeps the expired accept rule. The boundary is the qube's firewall rules, enforced in its net qube." WITH "A compromised qube controls only its own traffic. It needs no exploit to bypass its firewall because the net qube enforcing it keeps the expired accept rule."
- REPLACE "Then either qubesd restarts before the rule expires, which an update of `qubes-core-dom0` does, or a disposable inherits the rule from its disposable template." WITH "Updating `qubes-core-dom0` restarts qubesd and can trigger the first case."
- REPLACE "Only saving the rules starts the timer that removes an expired rule. Nothing starts it for rules loaded from disk after a restart or copied into a new disposable." WITH "Only saving the rules starts the expiry timer, so rules loaded after a restart or copied into a new disposable have no timer."
- REPLACE "With this change, loading and cloning the rules start the timer too, and qubesd loads every qube's firewall when it starts, so a restart arms the timers again." WITH "Loading and cloning rules now start the timer too. At startup, qubesd loads every qube's firewall to rearm the timers."
- REPLACE "A `firewall.xml` that qubesd can't load gives a warning at start. qubesd still starts, and using that qube's firewall still fails, as before." WITH "If qubesd can't load `firewall.xml`, it warns and continues startup. Using that qube's firewall still fails."
- REPLACE "When the timer fires it saves the rules from memory instead of reloading the file first, because reloading would replace a disposable's copied rules with the default rule." WITH "The timer saves rules from memory because reloading the file would replace a disposable's copied rules with the default rule."
- REPLACE "Saving now also drops expired rules from memory, not only from the file." WITH "Saving now drops expired rules from both memory and disk."

### Reader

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

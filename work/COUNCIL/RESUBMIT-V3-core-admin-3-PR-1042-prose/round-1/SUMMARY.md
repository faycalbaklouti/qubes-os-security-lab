# Council RESUBMIT-V3-core-admin-3-PR-1042-prose, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md.round1: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 38 s |
| reader body.md.round1: openai/gpt-6.3-astra | ok | 0 | lead restated | 48 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md.round1

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-3-PR-1042-prose/round-1/cut-body.md.round1` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The attacker is software in the qube, malicious or not, and it controls only its own traffic." WITH "Software in the qube, malicious or not, needs control only over its own traffic."
- REPLACE "The boundary it crosses is the qube's firewall rules, which qubes-firewall enforces in its net qube and which the" WITH "This bypasses the qube's firewall rules, which qubes-firewall enforces in its net qube and which the"
- REPLACE "It needs the net qube to keep running with less strict rules for the qube's address." WITH "The net qube must keep running with less strict rules for that address."
- REPLACE "The old rules apply until qubes-firewall has loaded the current ones, which takes seconds while it resolves the names of `dsthost=` rules or handles other qubes first." WITH "The old rules apply until qubes-firewall loads the current ones. This takes seconds when it resolves `dsthost=` names or handles other qubes first."
- REPLACE "qubesd publishes a qube's rules in the QubesDB of its net qube and leaves them there after the qube stops or moves to another net qube. With this change, qubesd replaces them with drop-all rules when the qube shuts down or changes its net qube." WITH "When a qube shuts down or changes its net qube, qubesd leaves its firewall rules in the old net qube's QubesDB. It now replaces them with drop-all rules."
- REPLACE "These are the rules qubesd already writes for an empty rule list, and removing the entries instead would make qubes-firewall" WITH "qubesd already writes these rules for an empty rule list. Removing the entries instead would make qubes-firewall"
- REPLACE "If the QubesDB write fails, qubesd logs it and goes on with the shutdown or the net qube change, since the net qube may be shutting down too." WITH "If the QubesDB write fails, qubesd logs the error and continues the shutdown or net qube change because the net qube may be shutting down too."
- REPLACE "The old rules still apply to a qube that connects with the address before qubes-firewall has processed the drop-all rules." WITH "The old rules still apply if a qube connects with that address before qubes-firewall processes the drop-all rules."
- REPLACE "The two new tests fail without the fix and pass with it, and each commit passes the repository's test and lint commands with only the failures main has in the test container." WITH "The two new tests fail without the fix and pass with it, and each commit's test and lint results show only the failures seen on main in the test container."

### Reader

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

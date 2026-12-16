# Council RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11318, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 51 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 24 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11318/round-3/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The firewall qube enforces those rules, but the named disposable keeps its copy only in memory." WITH "The firewall qube enforces those rules, but the disposable keeps them only in memory."
- REPLACE "I tested this on Qubes OS 4.3.2 with the signed 4.3.55-1. With a single drop rule on the template," WITH "On signed 4.3.55-1 with a single drop rule on the template,"
- REPLACE "The disposable copies the template's rules but never saves them to firewall.xml:" WITH "The disposable never saves the copied rules to firewall.xml:"
- REPLACE "QubesOS/qubes-core-admin#1000 fixes this by saving the copied rules when the disposable is created." WITH "QubesOS/qubes-core-admin#1000 saves the copied rules at creation."
- DELETE ", not on real hardware"

### Reader

1. Named disposables inherit their template’s firewall rules but never save them to disk. After qubesd restarts or a backup is restored, the disposable defaults to allowing traffic. The linked fix saves the rules when the disposable is created.

2. Users who rely on their disposable template’s firewall rules can silently lose those restrictions after a reboot, package update or backup restore. Software in a compromised named disposable can then send traffic that the template blocked.

3. QubesOS/qubes-core-admin#1000 saves the copied firewall rules to `firewall.xml` at creation. Existing named disposables still need their rules reapplied.

4. The rules are already copied correctly. Saving them makes them survive a restart without changing how the firewall qube enforces them.

5. I’d check that the fix preserves the rules across both restart and backup restore, that explicit rules on the disposable still take precedence, and that unnamed disposables behave as before. I’d also ask what happens to a running disposable during a qubesd restart.

6. I would have skimmed these sentences because the reproducer already shows both outcomes:

   > After the restart, work-disp still lists the drop rule from work-dvm.

   > After the restart, work-disp lists the default accept rule.

7. There’s no “Testing and verification” section. I’d open “Signed 4.3.55-1 vs. the fix commit” to check that the patched version actually blocks traffic after the restart, rather than merely listing the expected rule.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11318/round-3/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "the firewall rules of their disposable template" WITH "their disposable template's firewall rules"

### Reader

1. This reports a firewall regression affecting named disposables. Restarting qubesd causes them to lose the firewall rules inherited from their disposable template.

2. Users who rely on their disposable template's firewall rules lose those rules on named disposables after qubesd restarts.

3. Not stated.

4. Not stated.

5. I'd check which rules take effect after the restart, whether previously blocked traffic gets through, and whether a fix preserves rules set explicitly on the named disposable.

6. None.

7. Yes. I'd want to see the effective firewall rules and traffic results before and after restarting qubesd. No such section is visible in the supplied text.

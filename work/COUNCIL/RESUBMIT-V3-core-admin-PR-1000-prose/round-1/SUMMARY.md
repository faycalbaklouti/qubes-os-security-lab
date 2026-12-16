# Council RESUBMIT-V3-core-admin-PR-1000-prose, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round1.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 34 s |
| reader body-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-PR-1000-prose/round-1/cut-body-round1.md` (10 cuts applied, 0 not found in the text).

### Cuts

- DELETE " (for example a document opened there)"
- REPLACE "After the restart the disposable has the default rule, which accepts everything, and the net qube enforces that." WITH "The net qube then enforces the default rule, which accepts everything."
- REPLACE "This needs a disposable template with rules other than the default and a disposable that outlives a qubesd restart." WITH "This requires non-default template rules and a disposable that outlives a qubesd restart."
- REPLACE "A named disposable outlives one at every reboot and at every update of `qubes-core-dom0`." WITH "A named disposable does so at every reboot and every `qubes-core-dom0` update."
- REPLACE "So the rules are lost at the next load of `qubes.xml`. A backup of the disposable has no `firewall.xml` either." WITH "Reloading `qubes.xml` loses the rules, and backups lack `firewall.xml`."
- REPLACE "With this change the disposable saves the cloned rules once its directory exists (`domain-create-on-disk`). It skips the save when loading the rules from disk already gives the same rules." WITH "At `domain-create-on-disk`, the disposable saves the cloned rules unless loading from disk gives the same rules."
- REPLACE "So a disposable whose template has the default rules still gets no `firewall.xml`, as now." WITH "Disposables with default template rules still get no `firewall.xml`."
- REPLACE "Disposables created before this fix have no `firewall.xml`, so their rules have to be set again." WITH "Disposables created before this fix lack `firewall.xml`, so their rules must be set again."
- DELETE ", not real hardware"
- REPLACE "I ran this on a nested Qubes OS 4.3.2 test system" WITH "I tested on nested Qubes OS 4.3.2"

### Reader

1. A disposable can lose the firewall rules it inherited from its template when qubesd restarts. This PR makes those rules survive a restart and ensures backups include them.

2. Users who set restrictive firewall rules on a disposable template can find that their disposable allows all traffic after qubesd restarts. Untrusted software in the disposable can then reach destinations the user blocked. Named disposables encounter this on every reboot and `qubes-core-dom0` update.

3. When the disposable's directory is created, it saves the inherited rules to `firewall.xml` if they differ from what loading from disk would return. Default rules still need no file. Users must reapply the rules on existing disposables.

4. The rules are initially copied before the directory exists, so they live only in memory. `domain-create-on-disk` is the point where they can be saved. Comparing against the rules loaded from disk avoids creating unnecessary files.

5. I'd check whether the comparison accounts for rule order and expiration, whether changing a template later leaves existing disposables' saved rules intact, and whether a backup and restore preserves the restrictions. I'd also check that the regression test exercises a reload from disk.

6. “The first commit is the fix; the second adds its test.”

7. Yes. The visible text already gives convincing before-and-after evidence for a restart. I'd open the section to see whether backup and restore, ordinary unnamed disposables, and the default-rule case were tested too.

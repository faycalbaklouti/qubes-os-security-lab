# Council RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11318, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11318/round-1/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Software in a compromised disposable can get around the firewall rules the user set on its disposable template." WITH "Software in a compromised disposable can bypass the firewall rules the user set on its disposable template."
- REPLACE "Those rules are enforced by the firewall qube, but the disposable keeps its copy of them only in memory." WITH "The firewall qube enforces those rules, but the disposable keeps its copy only in memory."
- REPLACE "After qubesd restarts, the disposable falls back to the default accept rule and nothing warns the user." WITH "After qubesd restarts, the disposable falls back to the default accept rule without warning."
- REPLACE "qubesd restarts on every reboot and on every qubes-core-dom0 update." WITH "qubesd restarts on every reboot and every qubes-core-dom0 update."
- REPLACE "I tested this on Qubes OS 4.3.2 with the signed 4.3.55-1. The template of a named disposable had a single drop rule. After a qubesd restart, the disposable listed accept, and 3 of 3 pings to the upstream qube got out." WITH "On signed 4.3.55-1, a named disposable whose template had a single drop rule listed accept after a qubesd restart. All 3 pings reached the upstream qube."
- REPLACE "In dom0 (work-dvm and work-disp are new qubes, and any template works):" WITH "In dom0 (use new qubes work-dvm and work-disp and any template):"
- REPLACE "After the restart, work-disp still lists the drop rule it got from work-dvm." WITH "After the restart, work-disp still lists the drop rule from work-dvm."
- REPLACE "Disposables created before the fix still have the problem, so set their rules again as well." WITH "Disposables created before the fix remain affected. Set their rules again."
- REPLACE "I tested on a nested Qubes OS 4.3.2 system, not on real hardware. I did not test the traffic of a disposable that keeps running across the restart, and I did not test other releases." WITH "I tested only on nested Qubes OS 4.3.2, not on real hardware or other releases. I did not test traffic from a disposable that kept running across the restart."
- REPLACE "The live runs and logs are on the proof page:" WITH "Live runs and logs:"

### Reader

1. A disposable inherits its template’s firewall rules but loses them when qubesd restarts. The firewall qube then allows traffic that the user intended to block. The linked fix saves the inherited rules when the disposable is created.

2. Users who rely on their disposable template’s firewall restrictions can lose those restrictions silently after a reboot, a qubes-core-dom0 update, or a backup restore of a named disposable. Software in a compromised disposable can then send traffic that should have been blocked.

3. QubesOS/qubes-core-admin#1000 writes the copied rules to `firewall.xml` when creating the disposable. Existing disposables still need their rules set again.

4. The rules are already copied correctly, but the copy exists only in memory. Saving it lets qubesd reload the intended rules instead of falling back to accept.

5. I’d check that the fix preserves inherited rules across both a restart and a backup restore, and that explicit rules on the disposable still take precedence. What happens to traffic from a disposable that stays running across the restart? Does the same problem affect unnamed disposables?

6. I skimmed these sentences:

   > On signed 4.3.55-1, a named disposable whose template had a single drop rule listed accept after a qubesd restart.

   > After the restart, work-disp still lists the drop rule from work-dvm.

   > After the restart, work-disp lists the default accept rule, and once it starts the firewall qube enforces accept.

   > Written with AI assistance: the AI found the bug, ran the live tests and wrote this text.

   > No person re-ran the steps by hand.

7. There’s no fold titled “Testing and verification.” I’d open “Signed 4.3.55-1 vs. the fix commit” to see whether the patched system actually blocked the pings after the restart, since the visible text gives only the before result.

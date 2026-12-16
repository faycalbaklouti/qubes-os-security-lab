# Council RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11318, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 27 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11318/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Software in a compromised named disposable can bypass the firewall rules the user set on its disposable template." WITH "Software in a compromised named disposable can bypass the firewall rules set on its template."
- REPLACE "After qubesd restarts, the disposable falls back to the default accept rule without warning. qubesd restarts on every reboot and every qubes-core-dom0 update." WITH "When qubesd restarts, including on every reboot and qubes-core-dom0 update, the disposable silently falls back to the default accept rule."
- REPLACE "I tested this on Qubes OS 4.3.2 with the signed 4.3.55-1: a named disposable whose template had a single drop rule listed accept after a qubesd restart. All 3 pings reached the upstream qube." WITH "With a single drop rule on the template, all 3 pings reached the upstream qube after the restart."
- REPLACE "After the restart, work-disp lists the default accept rule, and once it starts the firewall qube enforces accept." WITH "After the restart, work-disp lists the default accept rule. The firewall qube enforces it when work-disp starts."
- REPLACE "Disposables created before the fix remain affected. Set their rules again." WITH "Reapply the rules to disposables created before the fix, which remain affected."
- REPLACE "I tested only on nested Qubes OS 4.3.2, not on real hardware or other releases." WITH "I tested only on nested Qubes OS 4.3.2."

### Reader

1. Named disposables lose their inherited firewall rules when qubesd restarts or a backup is restored. The rules exist only in memory, so the disposable falls back to accepting all traffic.

2. Users who rely on their disposable template’s firewall restrictions can unknowingly lose those restrictions after a reboot, update or restore. Software in a compromised named disposable can then reach destinations the template blocks.

3. QubesOS/qubes-core-admin#1000 saves the inherited rules to `firewall.xml` when the disposable is created. Existing disposables still need their rules reapplied.

4. The disposable already copies the correct rules. Saving that copy lets the existing firewall configuration survive a restart without changing how rules are inherited.

5. I’d check that the fix survives both a restart and a backup restore, preserves rules set directly on the disposable, and handles unnamed disposables correctly. I’d also want to know what happens to traffic from a disposable that stays running through the restart.

6. I skimmed the repeated observation and the disclosure:
   - “After the restart, work-disp lists the default accept rule.”
   - “Written with AI assistance: the AI found the bug, ran the live tests and wrote this text.”
   - “No person re-ran the steps by hand.”

7. There’s no “Testing and verification” section visible. I’d open “Signed 4.3.55-1 vs. the fix commit” to see whether the patched version actually blocks traffic after the restart, beyond showing the correct rule in `qvm-firewall`.

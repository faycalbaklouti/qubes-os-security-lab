# Council RESUBMIT-V3-core-admin-PR-1000-rules-body, round 1 (prose, QubesOS/qubes-core-admin), author claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 35 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut body-candidate.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 46 s |
| reader body-candidate.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 58 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-PR-1000-rules-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is about saving firewall rules that a disposable qube inherits from its template. The title classifies it as a security fix of medium priority.

2. Not stated.

3. It saves the firewall rules cloned from the disposable template.

4. Not stated.

5. When are the cloned rules lost, and what rules apply instead? Can a disposable make connections that its template forbids? I'd also check that explicitly configured rules survive the change.

6. None. Only the title was visible.

7. Yes. I'd want to see the effective firewall rules and actual network behavior before and after the fix. No testing section was visible.

## body-candidate.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-PR-1000-rules-body/round-1/cut-body-candidate.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The firewall qube enforces the rules the user set, but after qubesd restarts the named disposable gets the default rule, which accepts everything, and the firewall qube enforces that instead." WITH "After qubesd restarts, the firewall qube enforces the named disposable's default rule, which accepts everything, instead of the user's rules."
- REPLACE "qubesd restarts at every reboot and at every update of `qubes-core-dom0`." WITH "qubesd restarts on every reboot and `qubes-core-dom0` update."
- DELETE "A disposable whose template has the default rules still gets no `firewall.xml`, as now."
- REPLACE "Existing disposables without a saved `firewall.xml` keep the bug: reapply any non-default rules to them." WITH "Reapply any non-default rules to existing disposables without a saved `firewall.xml`."
- REPLACE "The earlier form compared the two firewall objects instead of their rule lists. Both comparisons give the same result, because `Firewall.__eq__` compares the rule lists; the new unit test covers the current one." WITH "The earlier form compared firewall objects. `Firewall.__eq__` compares their rule lists, so the result is the same. The new unit test covers the direct rule list comparison."
- REPLACE "Backup and restore of the named disposable kept `drop`, also after a qubesd restart (proof page)." WITH "The restored named disposable kept `drop` even after a qubesd restart (proof page)."
- REPLACE "One more behaviour change: a disposable that inherits a temporary rule now gets that rule's timer, and if it is removed before the rule ends, qubesd logs `firewall save error` once, as it already does for any qube removed with a pending temporary rule (proof page)." WITH "A disposable now inherits a temporary rule's timer too. If removed before expiry, it triggers one `firewall save error` in qubesd, as for any qube removed with a pending temporary rule (proof page)."
- REPLACE "I ran CI's commands locally in the repository's Fedora 41 test container, not the upstream pipeline." WITH "I ran CI's commands in the repository's local Fedora 41 test container, not upstream."
- REPLACE "Not tested: real hardware, and the traffic of a disposable that keeps running across the restart." WITH "Not tested: real hardware or traffic from a disposable running through the restart."

### Reader

1. Named disposables lose the firewall rules they inherit from their template when qubesd restarts. This change saves those rules when the disposable's directory is created so they survive restarts and backups.

2. Users who rely on their disposable template's firewall restrictions can unknowingly give a named disposable unrestricted network access after a reboot or `qubes-core-dom0` update. Software running inside the disposable can then reach destinations the user intended to block. The demonstrated bypass was for pings on Qubes OS 4.3.2.

3. The disposable saves its inherited rules at `domain-create-on-disk` if they differ from the rules loaded from disk. Users must reapply non-default rules to existing disposables that lack `firewall.xml`.

4. The directory doesn't exist when `DispVM.__init__()` clones the rules. Waiting until it exists makes persistence possible. Comparing the rules first avoids an unnecessary file and `firewall-changed` event for the default configuration.

5. What changed since the version tested on Qubes OS? I'd check that the final patch preserves non-default rules across a qubesd restart and backup/restore, leaves default rules alone, and doesn't overwrite an existing disposable's own rules.

6. I skimmed these two sentences:

   “It controls only what runs in that disposable.”

   “Written with AI assistance: Gemini 4 Carbon found the bug, Claude Fable 5.2 wrote the patch and Claude Opus 5.5 its `.rules` line, Claude Fable 5.1 wrote this text, GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 reviewed the code and the text, and Claude Opus 5.5 and Claude Fable 5.2 ran the tests on a nested Qubes OS 4.3.2 system, with no check by hand.”

7. Yes. Both the after and normal-use summaries say they cover an earlier version of the change. I'd want to know what differs in the proposed version and which checks cover it before merging.

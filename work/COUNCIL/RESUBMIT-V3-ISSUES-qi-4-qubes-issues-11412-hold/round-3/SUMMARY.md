# Council RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412-hold, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut issue-as-read.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 34 s |
| reader issue-as-read.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## issue-as-read.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412-hold/round-3/cut-issue-as-read.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I reproduced this on 4.3.2: the restored qube's `qubes.SaltLinuxVM` service wrote a file as root in the target." WITH "On 4.3.2, the restored qube's `qubes.SaltLinuxVM` service wrote a file as root in the target."
- REPLACE "Test qubes are shown by role:" WITH "Qubes shown by role:"
- REPLACE "Limitation: the attack requires a rare, command-line-only paranoid-mode restore and a later qubesctl run that includes the target." WITH "The attack requires a rare, command-line-only paranoid-mode restore and a later qubesctl run targeting that qube."
- REPLACE "Check each listed qube and remove it if needed before the next run." WITH "Check each result and remove the qube if needed before the next run."
- REPLACE "The check listed the restored qube in testing." WITH "The test listed the restored qube."

### Reader

1. A qube restored from an untrusted backup can impersonate the temporary management qube that qubesctl uses. Even a paranoid-mode restore can let the backup author gain root in an existing qube that wasn't in the backup.

2. Users who restore an untrusted backup in paranoid mode and later run qubesctl against the affected target are at risk. qubesctl trusts the management qube's name alone, so it can run the restored qube's Salt service with root access to the target.

3. The linked fix makes qubesctl create a new management DispVM every time.

4. Creating a fresh DispVM prevents an existing qube from impersonating it by name and preserves the isolation promised by the Salt documentation.

5. I'd check that the fix handles an existing name collision without starting or deleting the existing qube, and that normal Salt runs still work and clean up afterward. I'd also ask whether paranoid mode is required for the attack or simply the restore mode tested. The summary and additional information suggest different answers.

6. I would have skimmed these sentences:
   - “Qubes shown by role:”
   - “The test listed the restored qube.”
   - “Written with AI assistance: an AI agent found the bug, ran the test and wrote this text, and no person checked them by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open the linked proof to check the restore conditions and confirm that the observed root access came from the restored qube.

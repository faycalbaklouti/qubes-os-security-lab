# Council RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 46 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 34 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412/round-1/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "they can use those qubes to get root in an existing qube that was never in the backup." WITH "they can use restored qubes to get root in an existing qube outside the backup."
- REPLACE "I reproduced this on 4.3.2: the restored qube's own" WITH "On 4.3.2, the restored qube's own"
- REPLACE "These are the decisive lines, with the test qubes renamed to their roles:" WITH "Test qubes are shown by role:"
- DELETE "This bug breaks that promise."
- REPLACE "It also needs a later qubesctl run that includes the target, for example one with `--all`." WITH "A later qubesctl run must include the target."
- REPLACE "qubesctl removes its own management DispVM when a run ends, so check any name this prints, and remove it if needed, before the next run." WITH "qubesctl removes its own management DispVM after each run. Before the next run, check each listed qube and remove it if needed."

### Reader

1. An untrusted backup can compromise an existing qube even when restored in paranoid mode. The problem is that qubesctl trusts a qube's name to identify its management DispVM.

2. Users who restore an untrusted backup in paranoid mode and later run qubesctl against an affected target can unknowingly give the backup author root access to that target. The target need not be part of the backup.

3. Not stated. The issue links to a fix but doesn't describe it.

4. Not stated. The issue explains why management qubes must be isolated, but doesn't explain the proposed fix.

5. I'd check whether the fix ensures qubesctl uses only a management qube it created itself. I'd also check that an existing qube with a conflicting name is left untouched and that ordinary Salt runs still work.

6. I would have skimmed these sentences:
   - “Nothing visible happens.”
   - “Test qubes are shown by role:”
   - “In the test it printed the restored qube.”
   - “Written with AI assistance: an AI agent found the bug, ran the test and wrote this text, and no person checked them by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open the linked proof before merging because the visible trace demonstrates the original problem but doesn't show the result after the fix.

# Council RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412-hold, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 34 s |
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 72 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412-hold/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. An untrusted qube restored from a backup can gain root access to another qube. The issue concerns a restored qube whose name matches the target's management disposable.

2. Users restoring an untrusted backup risk giving the restored qube root access to the target. The title doesn't say which restore modes are affected.

3. Not stated.

4. Not stated.

5. Does this affect paranoid-mode restores, ordinary restores, or both? What prevents a restored qube from assuming the identity of a management disposable after the fix?

6. None. I read the entire title.

7. Yes, if available. I'd want to see evidence of root access in the target before the fix and a successful management operation afterward.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412-hold/round-2/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- DELETE "use restored qubes to "
- DELETE "then "
- REPLACE "I reproduced this on 4.3.2: the restored qube's `qubes.SaltLinuxVM` service wrote a file as root in the target." WITH "On 4.3.2, the restored qube's `qubes.SaltLinuxVM` service wrote a file as root in the target."
- REPLACE "The qube `work` already exists in dom0 and is not in the backup." WITH "`work` already exists in dom0 and isn't in the backup."
- REPLACE "qubesctl creates its own temporary management DispVM for `work` and never uses a qube it didn't create." WITH "qubesctl uses only a temporary management DispVM it creates for `work`."
- DELETE " (`disp-mgmt-<target>`)"
- REPLACE "Before the next run, check each listed qube and remove it if needed." WITH "Check each listed qube and remove it if needed before the next run."

### Reader

1. An untrusted backup can supply a qube that qubesctl mistakes for its temporary management qube. Even after a paranoid-mode restore, that qube can gain root access to an existing qube that wasn't in the backup.

2. Users who restore an untrusted backup in paranoid mode and later run qubesctl against an affected target can unknowingly give the backup author root access to that target. The report demonstrates a root file write on Qubes OS 4.3.2.

3. The linked fix makes qubesctl create a new management DispVM every time.

4. Selecting an existing qube by name alone lets an untrusted qube impersonate the management DispVM. Creating a fresh one preserves the isolation promised by the Salt documentation.

5. I'd check what happens when the management name is already taken, whether the existing qube remains untouched, and whether normal Salt runs still work and clean up their temporary qubes. I'd also ask whether the bug is specific to paranoid-mode restores or whether that's just the scenario tested.

6. I would have skimmed or skipped:
   - “Nothing visible happens.”
   - “Test qubes are shown by role:”
   - “The check listed the restored qube in testing.”
   - “Written with AI assistance: an AI agent found the bug, ran the test and wrote this text, and no person checked them by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open the linked proof before merging to check the post-fix result and normal Salt behavior. The visible trace already establishes the reported failure.

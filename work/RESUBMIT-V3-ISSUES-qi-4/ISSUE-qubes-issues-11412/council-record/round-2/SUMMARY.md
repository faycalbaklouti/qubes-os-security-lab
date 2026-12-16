# Council RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An attacker who prepares an untrusted backup controls the names and private volumes of the qubes it restores." WITH "An attacker who prepares an untrusted backup controls the restored qubes' names and private volumes."
- REPLACE "I reproduced this on 4.3.2: the restored qube's own `qubes.SaltLinuxVM` service wrote a file as root in the target." WITH "On 4.3.2, the restored qube's `qubes.SaltLinuxVM` service wrote a file as root in the target."
- REPLACE "(any qubesctl run that includes `work` works too, for example `--all`)" WITH "(any qubesctl run that includes `work`)"
- REPLACE "Cause: qubesctl uses any existing qube named `disp-mgmt-<target>` as the management DispVM for that target and doesn't check what that qube is." WITH "Cause: qubesctl selects the management DispVM by name alone (`disp-mgmt-<target>`)."
- REPLACE "Limitation: the attack needs a paranoid-mode restore, which is command line only and rare. A later qubesctl run must include the target." WITH "Limitation: the attack requires a rare, command-line-only paranoid-mode restore and a later qubesctl run that includes the target."
- REPLACE "while no qubesctl run is in progress." WITH "when qubesctl is idle."
- REPLACE "In the test it printed the restored qube." WITH "The check listed the restored qube in testing."
- REPLACE "Fix: QubesOS/qubes-mgmt-salt#50 makes qubesctl always create a new management DispVM, so a qube it didn't create is never used." WITH "Fix: QubesOS/qubes-mgmt-salt#50 makes qubesctl always create a new management DispVM."

### Reader

1. A qube restored from an untrusted backup can impersonate the temporary management qube that `qubesctl` uses for another qube. Even after a paranoid-mode restore, the attacker can gain root in an existing qube that wasn't in the backup.

2. Users who restore an untrusted backup in paranoid mode and later run `qubesctl` against a target whose management qube name the attacker anticipated are affected. The report demonstrates a root file write in that target.

3. QubesOS/qubes-mgmt-salt#50 makes `qubesctl` create a fresh management DispVM for every run.

4. Selecting a qube by name alone doesn't establish that `qubesctl` created it. Creating a fresh DispVM preserves the isolation that the Salt documentation promises.

5. I'd check that the fix handles an existing name without starting or deleting the unrelated qube, that concurrent runs remain isolated, and that normal Salt operations and cleanup still work.

6. I'd have skimmed these sentences:
   - “Nothing visible happens.”
   - “Test qubes are shown by role:”
   - “The check listed the restored qube in testing.”
   - “Written with AI assistance: an AI agent found the bug, ran the test and wrote this text, and no person checked them by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open the linked proof to check the post-fix result and normal-use regression tests. The visible trace already establishes the pre-fix behavior.

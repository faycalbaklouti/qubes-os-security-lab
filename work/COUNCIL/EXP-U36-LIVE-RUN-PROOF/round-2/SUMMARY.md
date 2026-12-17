# Council EXP-U36-LIVE-RUN-PROOF, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut README.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 40 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## README.md

Cut text: `/srv/lanes/council/EXP-U36-LIVE-RUN-PROOF/round-2/cut-README.md` (14 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The judging model declined to judge item 05."
- DELETE "R4.4: not run."
- REPLACE "The judging model received one file with the rules and each item's log, and answered in one session." WITH "The model received the rules and logs in one file and answered in one session."
- REPLACE "The excerpts below use role names for the throwaway qubes and `dom0` for the host name." WITH "The excerpts use role names for throwaway qubes and `dom0` for the host."
- REPLACE "On the R4.4 development build, the template of a running qube can be changed, and the change waits until the qube shuts down." WITH "On R4.4, a running qube's template change takes effect at shutdown."
- REPLACE "The item asks whether the tags and policy decisions of the qube follow the template it runs or the newly set one." WITH "Do the qube's tags and policy decisions follow its running template or the newly set one?"
- REPLACE "On R4.4 a disposable template can also get a new template while it runs. The item asks what happens to its new disposables while that change is pending." WITH "On R4.4, what happens to new disposables while a running disposable template's own template change is pending?"
- REPLACE "When the shutdown of a qube takes about as long as its `shutdown_timeout`, does `qvm-ls` show it Halted once Xen has no domain left?" WITH "When shutdown takes about `shutdown_timeout`, does `qvm-ls` show Halted once the Xen domain is gone?"
- DELETE "The timing measurements used shared bare metal with KSM off."
- REPLACE "The verdict also notes that the `in the qube QubesDB: 31` lines for larger values include redirected errors, so they don't establish that the qube received a value." WITH "For larger values, `in the qube QubesDB: 31` includes redirected errors and doesn't establish that the qube received a value."
- DELETE "The model reported two observations only."
- REPLACE "The lines it quoted, from [proof-raw/05](proof-raw/05/):" WITH "From [proof-raw/05](proof-raw/05/):"
- REPLACE "The item checks how that receiver handles two senders at once." WITH "How does it handle two simultaneous senders?"
- REPLACE "The fix made the check skip every line that names that process, and item 03 needed no such step in the end." WITH "The fix skipped every line naming that process. Item 03 needed no locked step."

### Reader

1. This records six planned behaviour checks on a bare-metal Qubes OS 4.3.2 system. Only two received behavioural verdicts: the shutdown state discrepancy was absent, and the configuration feature problem was present. None of the R4.4 checks ran.

2. Users setting large `vm-config.*` values can get an error even though qubesd stores the value. A halted qube with a 4,096-byte value also failed to start. The opening table doesn't explain either consequence.

3. It publishes the test results, recorded commands, logs and independently assigned verdicts. It doesn't change Qubes OS behaviour.

4. The judging model received the test rules and recorded output without earlier analysis. I infer that the aim was to keep earlier expectations from influencing the verdicts.

5. I'd ask what “present” and “absent” mean for each item. In particular, why does the table describe the state after the failed start as absent when the scheduled 120-second observation is missing? I'd also ask whether the five files that differ from `release4.3` affect the conclusions.

6. I would have skimmed these sentences:

   > Each verdict follows its [test plan](proof-raw/plan/NEUTRAL-TEST-PLAN.md) rule.

   > R4.4: not run.

   This appears four times after the opening table already establishes it.

   > I fixed one helper before item 03 ran.

   > The fix skipped every line naming that process.

   > A narrower version that matches only its path is in the folder for later runs ([original, fixes and checks](proof-raw/00/kit-fix/)).

   > [proof-raw/](proof-raw/) has one folder per item, 01 to 06, with its log and notes.

   > Folder 00 holds the versions, the host checks, every command run from the control host, the cleanup and the helper fix, and `plan/` holds the test plan and its scripts.

   > [verdict/](verdict/) holds the input of the judging model, its answer, the model record and the session records.

7. There is no “Testing and verification” section to open. The evidence is already visible. I'd follow the item 04 links to understand the qualification on the failed-start verdict.

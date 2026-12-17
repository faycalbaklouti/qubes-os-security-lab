# Council EXP-U36-LIVE-RUN-PROOF, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut README.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 33 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## README.md

Cut text: `/srv/lanes/council/EXP-U36-LIVE-RUN-PROOF/round-1/cut-README.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A fixed test plan for six Qubes OS behaviours ran live on a bare-metal Qubes OS 4.3.2 machine." WITH "I ran the fixed test plan on bare-metal Qubes OS 4.3.2."
- REPLACE "Items 03 and 04 got a verdict on the behaviour itself." WITH "Only items 03 and 04 got behavioural verdicts."
- REPLACE "Items 01, 02 and 06 need the R4.4 development build, so on 4.3.2 the run could only show that their functions are missing." WITH "Items 01, 02 and 06 require R4.4 development features missing from 4.3.2."
- REPLACE "Each verdict applies the decision rule of that item from the [test plan](proof-raw/plan/NEUTRAL-TEST-PLAN.md)." WITH "Each verdict follows its [test plan](proof-raw/plan/NEUTRAL-TEST-PLAN.md) rule."
- REPLACE "I ran the scripts of the plan in dom0 and saved every command with its output, without judging any item." WITH "I ran the scripts in dom0 and saved every command and its output without judging the results."
- REPLACE "The judging model then got one file with the decision rules of the plan and the log of each item, and it answered in a single session." WITH "The judging model received one file with the rules and each item's log, and answered in one session."
- REPLACE "The content filter of its provider rejected the first attempt before the model had read the file." WITH "The provider's content filter rejected the first attempt before the model read the file."
- REPLACE "It also had a subagent write two sentences on which environment ran, and it used them in its first paragraph." WITH "A subagent wrote two sentences about the test environment in the first paragraph."
- DELETE "R4.4: not run. "
- REPLACE "The timing comes from bare metal with KSM off, on a machine that other test runs used at the same time." WITH "The timing measurements used shared bare metal with KSM off."
- REPLACE "The sweep holds each shutdown on purpose, so it gives no rate for normal use." WITH "The deliberate shutdown delays give no rate for normal use."
- REPLACE "The verdict also notes that the `in the qube QubesDB: 31` lines for the larger values include redirected error output. So they don't show that the qube received a value." WITH "The `in the qube QubesDB: 31` lines for larger values include redirected errors, so they don't establish that the qube received a value."
- REPLACE "The judging model gave no verdict for either part:" WITH "The model declined both verdicts:"
- REPLACE "The versions log and the cleanup log are in [proof-raw/00](proof-raw/00/)." WITH "[proof-raw/00](proof-raw/00/) contains the version and cleanup logs."
- REPLACE "The results files of the plan weren't written, because the verdicts come from the judging model." WITH "The judging model supplied the verdicts instead of the plan's results files."

### Reader

1. This records six planned behaviour checks on bare-metal Qubes OS 4.3.2. Only two produced verdicts: the shutdown state discrepancy didn't appear, and large `vm-config.*` values caused errors. Three checks needed R4.4, and the judging model declined the remaining check.

2. Users setting large `vm-config.*` values can get an error even though qubesd stores the value. A qube configured with a 4,096-byte value while halted failed to start. The page doesn't say how often users encounter this.

3. It publishes the test plan, recorded outputs, verdicts and limitations. It doesn't change Qubes OS or fix the observed behaviour.

4. A separate model judged the recorded outputs against predefined rules so earlier analysis wouldn't influence its conclusions. Why model verdicts replaced the planned results files is not stated.

5. I'd ask what “present” and “absent” mean for each check without having to open the test plan. I'd also ask whether the missing 120-second observation warrants an inconclusive verdict for that part of item 04. The `REVIEW_MODELS` placeholder needs filling before publication.

6. I would have skipped these sentences:

   > The provider's content filter rejected the first attempt before the model read the file.

   > For the second attempt I cut the input to the rules and one log per item.

   > I also ran it from a directory outside the audit workspace, so the workspace rules weren't loaded.

   > The session still carried the general agent rules, and the model opened one writing guide.

   > A subagent wrote two sentences about the test environment in the first paragraph.

   > Notes on each item are in NOTES.txt in its folder.

7. There is no “Testing and verification” fold. The test results and excerpts are already visible. I'd open the linked test plan to understand the verdict criteria rather than the collapsed “Model for each step” section.

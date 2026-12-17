# Council R44-LAB-EXP-U36-PROOF, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut README.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 44 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## README.md

Cut text: `/srv/lanes/council/R44-LAB-EXP-U36-PROOF/round-2/cut-README.md` (13 cuts applied, 0 not found in the text).

### Cuts

- DELETE "On 4.3.2 it found item 03 absent and the two main parts of item 04 present. Items 01, 02 and 06 need features that 4.3.2 lacks. On R4.4 it found items 01 and 02 present, and item 06 got mixed results across its five parts. For item 05 it picked the plan's present case on both releases."
- DELETE "The second session answered them for both releases."
- DELETE "On R4.4 the verdict is present in all four cases."
- DELETE "The full lab screen during that step:"
- DELETE "On R4.4, what happens to new disposables while a running disposable template's own template change is pending?"
- DELETE "On R4.4 the verdict is present on both paths."
- DELETE "When shutdown takes about `shutdown_timeout`, does `qvm-ls` show Halted once the Xen domain is gone?"
- DELETE "Features named `vm-config.<name>` are copied into the QubesDB of the qube."
- DELETE "The first answer file has no verdict for this item, because the model declined it there."
- DELETE "How does it handle two simultaneous senders?"
- DELETE "On R4.4:"
- DELETE "The plan compares 12 installed qubesd and add-on files with the upstream branches."
- DELETE "The kit itself ran unchanged on R4.4."

### Reader

1. This is a record of six live Qubes OS behaviour checks on 4.3.2 and an R4.4 development build. A second AI model assessed the recorded output against a predefined test plan. The page documents which behaviours occurred, which didn't, and where the evidence was inconclusive.

2. On R4.4, users who change a running qube's template can get policy decisions that no longer match the running system. Creating disposables during a pending template change can also leave qubesd unable to restart. On 4.3.2, large `vm-config.*` values can cause errors and prevent a qube from starting. Both releases showed stale disposable policy information and errors handling large update counts. On R4.4, users who explicitly enable `qubes.Log` can receive success acknowledgements for lost messages or see messages broadcast to a console. The shutdown check found no discrepancy.

3. It adds the test results, recorded evidence, environment details and verdicts to the lab repository. It doesn't describe a fix to Qubes OS.

4. The fixed plan and separate judging model let readers compare the recorded observations against rules set before the tests. The raw logs let them check the verdicts independently.

5. I'd check three things before merging:
   - Which verdict is authoritative for item 05 on 4.3.2? The page says the first session declined that item and the second answered for both releases, but also says all 4.3.2 verdicts come from the first answer file.
   - Does item 04's decision rule permit an absent verdict without the separate observation at 120 seconds?
   - Could the opening table state what actually happened instead of relying on “present” and “absent”? In particular, “present on both paths” gives no indication that qubesd could no longer restart.

6. I would have skimmed these sentences:

   > It comes from a different vendor than the model that ran the tests.

   > Its [transcript](verdict/B/gpt-transcript-B.jsonl) shows four reads of its [input](verdict/B/gpt-input-B.md) and nothing else.

   > The model also reported what the plan asks for without a verdict.

   > They stayed at A5, after the second change, and at A6, after the change back.

   > In case B the feature `gui-events-max-delay` was set to 100 at B2, B3 and B4.

   > The fix skipped every line naming that process.

   > Item 03 needed no locked step.

   > A narrower version that matches only its path is in the folder for later runs ([original, fixes and checks](proof-raw/00/kit-fix/)).

   > It has no USB qube, because the machine has no USB controller.

   > The system qubes got a qrexec timeout of 600 seconds, as in the plan's image.

   > The recovery script of item 02 ran after each path, and its two logs carry the path in their names.

7. There is no “Testing and verification” fold in the rendered README. The evidence is already visible. I'd open the linked test plan and verdict files to resolve the questions about items 04 and 05.

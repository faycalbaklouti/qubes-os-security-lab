# Responses to round 2 (prose, cut critic and reader GPT 6.3 Astra)

The round was clean (the reader restated what the page is about). I took the cut text as the base and answered every cut and every reader note below. The changes after the cut text are reviewed in round 3.

## Cuts

1. Lead results sentences: accepted. The summary table right below the two lead sentences carries every result.
2. "The second session answered them for both releases.": accepted. The reader then found a contradiction (item 05 on 4.3.2 comes from the second session, but the page said every 4.3.2 verdict comes from the first answer file). Fixed: "So both item 05 results on this page come from the R4.4 session, and every other 4.3.2 verdict comes from the first answer file."
3. "On R4.4 the verdict is present in all four cases.": rejected. It is the item's result, in the section that shows its evidence, and readers reach the section from the table's links. The 4.3.2 verdict sentence of the same section was kept by the cut, so the section would give one release's verdict and not the other's.
4. "The full lab screen during that step:": accepted; the image's alt text says what it shows.
5. Item 02 question: accepted; the summary table now says what the behaviour is.
6. "On R4.4 the verdict is present on both paths.": rejected, for the reason given in point 3.
7. Item 03 question: accepted.
8. "Features named `vm-config.<name>` are copied into the QubesDB of the qube.": accepted.
9. "The first answer file has no verdict for this item, because the model declined it there.": accepted; "How the verdicts were made" says it.
10. Item 06 question: accepted.
11. "On R4.4:": accepted; the paragraph above the table starts with "On R4.4".
12. "The plan compares 12 installed qubesd and add-on files with the upstream branches.": accepted, but the next sentence's "the other 7" then had no total. Rewritten so it carries the number: "On 4.3.2, 7 of the 12 qubesd and add-on files that the plan hashes match `release4.3`, and 5 qubes-core-admin files differ from it at d092db8b."
13. "The kit itself ran unchanged on R4.4.": accepted; the R4.4 run notes say it.

## Reader, question 5

- Which item 05 verdict is authoritative for 4.3.2: fixed, see cut 2.
- Item 04's rule and the missing 120-second reading: no change. The verdict and its limit are quoted from the first answer file as given; the runner doesn't judge them.
- The summary table relies on "present" and "absent": accepted. A column "The behaviour, if present" now says, in the plan's own terms, what each item looks for (item 02: "stores a TemplateVM as `active_template`, and qubesd then fails to restart"). The column comes last, so the verdict columns stay visible on a phone (render_md.py, phone width).

## Reader, question 6 (skimmed sentences)

- "It comes from a different vendor than the model that ran the tests.": deleted; the model table names both models.
- "Its transcript shows four reads of its input and nothing else.": kept, without its links. It is the fact that the R4.4 verdicts rest on the input alone. Its two links moved into a new small table that links each session's input, answers, transcript and model record, as round 1 promised (the 4.3.2 input and transcript had no link before).
- "The model also reported what the plan asks for without a verdict.": kept. It marks the next sentences as reported observations, not verdicts.
- "They stayed at A5, after the second change, and at A6, after the change back.": deleted.
- "In case B the feature `gui-events-max-delay` was set to 100 at B2, B3 and B4.": deleted.
- "The fix skipped every line naming that process.": deleted.
- "Item 03 needed no locked step.": kept. It says that the helper fix couldn't change item 03's result.
- "A narrower version that matches only its path is in the folder for later runs (...)": deleted; its link moved to "I fixed one helper".
- "It has no USB qube, because the machine has no USB controller.": deleted; the R4.4 run notes say it.
- "The system qubes got a qrexec timeout of 600 seconds, as in the plan's image.": deleted; in the run notes.
- "The recovery script of item 02 ran after each path, and its two logs carry the path in their names.": deleted; in the item 02 run notes.

## Reader, question 7

There is no Testing and verification fold because this is a proof page, not a PR (round 1 critic: "D2.6's mandatory testing spoiler applies to PR bodies, not this proof README").

## Other changes after the cut text

- The model table's last line linking the two model records moved into the new records table.
- "a nested virtual machine on a shared virtualization host", the term round 1 asked for, replaces "lab host" in the environment table.
- Mechanical: leading spaces left by the cuts removed.

Checks on the text sent to round 3: verify_readme.py (51 excerpt lines found verbatim after the role-name mapping, 25 links and 7 anchors resolve, 37 inline code spans found), style-check --kind issue 0 FAIL 0 WARN, render_md.py --check 0 errors 0 warnings, renders looked at for desktop and phone, light and dark.

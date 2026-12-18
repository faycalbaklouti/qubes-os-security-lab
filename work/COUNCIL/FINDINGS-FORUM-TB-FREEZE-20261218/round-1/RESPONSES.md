# Responses to council round 1 (author: Claude Opus 5.5)

Round 1 result: clean (both readers restated the lead). The author took the cut texts as the base and answers each
cut and each reader point below. Because the final texts differ from the round-1 cut texts (restorations and fixes
listed here), they go through round 2 before they are final.

Evidence for every number: notes/FACTS.md (recount from the raw logs) and the proof folders in docs.patch.

## docs/audits/tor-browser-preloaded-freeze-2026-12-18.md

| # | Cut | Outcome |
|---|---|---|
| 1 | DELETE "The freeze didn't happen here." | accepted: the next sentence states the result |
| 2 | REPLACE "So this audit found no root cause ..." | accepted, with "the" before "responsible project" |
| 3 | REPLACE "Instead, it publishes the test record and a capture kit ..." WITH "The test record includes a kit ..." | rejected: the kit is not part of the test record, it is the next step; kept the original, with "the audit" as subject because the previous sentence's subject changed |
| 4 | DELETE "Three small side issues stay here as tracker notes." | rejected: the brief requires the three side notes, and the next sentence ("the side issues are reliability bugs") needs this antecedent |
| 5 | REPLACE "Hypothesis 1 of the report:" WITH "Hypothesis 1:" | rejected: the table comes before the section that describes the report, so its first row has to say whose hypotheses these are |
| 6 | REPLACE "... so not at every unpause" | accepted: the tracker note carries the inference |
| 7 | REPLACE the tag sentence | accepted; kept although the reader would skip it, because it discloses that the tags had no separate priority review |
| 8 | REPLACE "Their only way out ..." | accepted |
| 9 | DELETE "The report names three possible causes ..." | accepted: the table rows already name them as the report's hypotheses (see 5) |
| 10 | REPLACE "A Whonix developer asked ..." | accepted |
| 11 | REPLACE "A detector in each disposable judged every start ..." WITH "... [judged each start][p-judged] frozen under two conditions." | rejected as written: "judged each start frozen" reads as if every start was judged frozen; took "automated" and kept two sentences: "An automated detector in each disposable [judged every start][p-judged]. It calls a start frozen when two things hold." |
| 12 | DELETE "On a main thread made to loop on purpose, it said frozen." | accepted: the first row of "Checked and found clean" has the result |
| 13 | REPLACE the rates.md sentence | accepted; kept although the reader would skip it, because it is the only link to the per-batch rates the brief asks for |
| 14 | REPLACE the workaround caveat | accepted |
| 15 | REPLACE the second-check intro | accepted |
| 16 | REPLACE the verdict sentence WITH "The [two verdicts][work] ..." | rejected as written: the link goes to the mirror index, not to the verdicts, so the link text would mislead; now "Its two verdicts, in the [mirror of the working data][work], asked for corrections and then confirmed them in the published records." |
| 17 | REPLACE "Where the first record and the second check disagreed ..." | accepted; kept although the reader would skip it, because the brief requires the page to say that the second check's counts win |
| 18 | REPLACE the kit lead | accepted |
| 19 | REPLACE the signal sentence | accepted, with "the built-in profiler of Tor Browser" instead of a possessive on a program name (W12) |
| 20 | REPLACE the report contents | accepted, with the three possessives rewritten (W12: at most one per sentence) |
| 21 | REPLACE "In the stacks only three kinds ..." | accepted |
| 22 | REPLACE "Thread names stay only when ..." WITH "The kit keeps only 55 thread names ..." | rejected as written: it reads as a cap of 55 names, but the rule is an allow-list; now "Thread names stay only if they are on a list of 55 seen in this build." |
| 23 | REPLACE the raw-profile sentence | accepted |
| 24 | REPLACE the harness sentences | accepted |
| 25 | REPLACE "The test caused this itself ..." | accepted |
| 26 | REPLACE "Reading the code suggests ..." | accepted |
| 27 | REPLACE the tb-updater lead | accepted: the heading carries the version |
| 28 | REPLACE the privleapd counts | accepted |
| 29 | DELETE "No freeze in these runs doesn't exclude a rarer one." | accepted: the bound paragraph says the freeze may be rarer |
| 30 | DELETE "The rows below are checks of the method and the kit." | accepted |
| 31 | REPLACE the screen-mode item | accepted |
| 32 | REPLACE the thread-name item | accepted |
| 33 | REPLACE "The first machine did all 116 starts ..." | deleted instead, as the reader would skip it and the counts table has a machine column |
| 34 | DELETE "An offline harness tested the kit ..." | accepted |

Reader, answer 5 (what they would check):

- The 25 % CPU cap sits below the 30 % CPU test, so the detector could not say frozen in that batch: fixed, the
  trigger row now says "the cap keeps the CPU test from firing, but all 6 answered the ping" (proof README, "How a
  start is judged", and the second check's first verdict, blocking item 5).
- The report puts the clock step just before the browser launch, while the tests stepped the clock after it: fixed.
  The recount found no backward step before the browser start in any counted run (26 of the 30 Tor Browser starts
  with Tor had steps only after the start, 3 had none, 1 had a forward step 0.4 s before). The hypothesis-2 row now
  says "tested only with steps after the start", and "Not tested" has the before-launch timing.
- A late profile copy after the 20 s window: fixed, one sentence from the proof README ("A frozen browser that
  recovers later can still write a copy then, which is one more reason to power the disposable off").

Reader, answer 6: the tag sentence, the rates.md sentence and the correction sentences stay for the reasons in 7, 13
and 17; the machine sentence is deleted (33). The correction table stays: the brief asks for the corrected claims.

## proofs/whonix__tor-browser__preloaded-disposable-freeze-amd-zen5/README.md

| # | Cut | Outcome |
|---|---|---|
| 1 | REPLACE the first sentence, dropping the machine | accepted: the title names the machine and the table has the rest |
| 2 | REPLACE the main-folder sentences | accepted, reordered so that "on different hardware" can't attach to "freeze" |
| 3 | REPLACE the qube kernel row | accepted |
| 4 | REPLACE the dom0 screen row | accepted in part: the log shows the 1920x1200 mode, not the rejection, so the log reference now sits next to the mode |
| 5 | REPLACE "the runner and the detector of the main proof folder unchanged" | accepted |
| 6 | REPLACE the service-call sentence WITH "the app menu's service call" | accepted, with "the service call of the app menu" (W12) |
| 7 | REPLACE the detector sentence | accepted |
| 8 | REPLACE the host-name paragraph | accepted, with "the host name of this dom0" and "didn't treat it as the GUI domain of the qubes", which is what the wrapper fixed |
| 9 to 11 | table headers | accepted |
| 12 | DELETE "Tor Browser started normally in those 5 too." | accepted: the result table shows 0 frozen of 20 |
| 13 to 15 | not-tested and file items | accepted |
| 16 | REPLACE the renaming paragraph | accepted; kept although the reader would skip it, because the proof rules require the README to say which names were mapped |

Reader, answer 6: "A second model family ran this batch ..." is deleted (the disclosure names who ran it); the
renaming sentence stays (16); the disclosure always stays.
Reader, answers 4 and 5: why the batch had no Tor is not in the second check's record, so the page doesn't guess; it
lists Tor under "What was not tested".

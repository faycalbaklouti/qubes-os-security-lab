# FINDINGS-EXP-U36-A2 round 3 (prose): answers

Critics that answered: GPT 6.3 Astra for the cut step (59 edits) and the reader step. Author: Claude Opus 5.5. Result: clean, 0 open reader points. This was the last round. The final pages are the round's cut text, with the declines and the two reader fixes below.

The council tool applied each edit once, so five of the six proof pages kept the old boilerplate. The critic meant the shorter boilerplate for every proof page, so I applied the accepted edits to every occurrence (`apply_cuts.py`: 50 applied, 0 not found).

## Cuts declined (11), with the reason

1. Audit page lead, "On Qubes OS 4.4, starting a disposable or refilling a preload ...". Declined: it puts `qubes.xml` into the first sentence, and `style-check` then warns that the lead names code. The reviewed original is kept.
2. "The probe logged as using a narrow policy refused `+deferred`." Declined: the policy refused the call, not the probe. The original is kept: "In a probe that the log labels as using a narrow policy, `+deferred` was refused."
3. "This tracker also has a fix for checking the `vm-config` name only after storing the feature". Declined: it reads as if the fix moved the check after storing. The original sentence is kept.
4. DELETE "The first run's case is in the qubes.Log logs." Declined: the next sentence names a log but not the run, so without this sentence a reader can't tell that it's the first run.
5. and 6. "The source on `main` ... matches the logged sequence" and "... matches the tracebacks". Declined: they drop the label that the cause is a reading of the source. Round 1 asked for that label, so the originals are kept.
7. vm-config lead, "qubesd accepts `vm-config.*` values that QubesDB can't store." Declined: code in the first sentence (lead rule). The original two sentences are kept.
8. and 9. qubes.Log lead, "Qubes OS 4.4 adds `qubes.Log` ..." and the matching deletion of "The service is `qubes.Log`, ...". Declined together: code in the first sentence (lead rule). The originals are kept.
10. "`$` marks dom0 commands; `IN <qube> $` marks commands inside that qube." Declined: it adds a semicolon (S6). The original sentence is kept.
11. "The race may take several attempts." Declined after taking it: it removed the last timing word from the finding 3 page, and `style-check` then failed the KSM sentence ("KSM outside a timing or memory claim"). That page is about a race, so the timing sentence belongs there. The original is kept.

## Fixed after the cuts

- qubes.Log page: cut 52 deleted "Two checks in that log didn't run as meant.", so the next sentence lost its referent. It now names the log as a link: "In the first concurrent check of [f06.log][f06], ...".

## Reader, answer 5

1. Computer restart. Fixed: the finding 2 page no longer says that restarting the computer fails. Only qubesd restarts were tested. Deleting " or the computer" from the sentence was a cut.
2. Starting a halted qube with exactly 3,072 bytes. Not run: the failed starts used 4,096 bytes (second run) and 5,000 bytes (first run). The 3,072-byte limit comes from the running qube, where 3,072 failed, and from QubesDB's source. This is the one case a reviewer would assume was tested, so the finding 4 page's Not covered list now says so.
3. Reproducing the race and the mixed lines without the scripts. Both pages already say that their steps weren't run as written, and why: the logs don't show how the power-off was started, and the scripts sent the log lines. No change.

## Reader, answer 6

The quoted sentences are the shared setup, log-handling and disclosure sentences of each proof page. Each proof page has to stand alone with its versions, KSM state and log handling (the brief), and the disclosure sentences always stay. "This page says where that matters." was cut. No further deletion.

## Reader, answer 7

No fold on these tracker pages.

## Size

Prose patch: 65,866 bytes in the round, 64,066 bytes after the cuts, declines and fixes.

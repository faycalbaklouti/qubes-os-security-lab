# Responses to council round 2 (author: Claude Opus 5.5)

Round 2 result: clean (both readers restated the lead). The texts that ship are the round-2 inputs, byte for byte
(SHA-256 bf5375c1... for the audit page, 69cf9554... for the second-machine README, 6816ff4f... for docs.patch).
Every cut below is rejected. Some would make a statement wrong or break a check that round 1 already fixed. The rest
only reword accurate sentences, and taking a subset would need a third round with no change in meaning. Evidence:
notes/FACTS.md and the raw logs in docs.patch.

## docs/audits/tor-browser-preloaded-freeze-2026-12-18.md

| # | Cut | Outcome |
|---|---|---|
| 1 | lead: "No browser froze in 116 starts on one machine or 20 on another." | rejected: drops that the first machine was bare-metal Qubes OS 4.3.2 with the reporter's versions, which is what makes the negative result mean something |
| 2 | "This page includes the test record, a kit ... and three tracker notes." | rejected: the test record and the kit are in the proof folders, not on this page, and the page as its own subject is T6 |
| 3 | row 1: "Tor Browser starts frozen: ..." | rejected: drops "sometimes" and "in a preloaded Whonix disposable", the two conditions of the report |
| 4 | row 3: "no freeze; only post-launch steps tested, ..." | rejected: same facts in a fragment; the current verdict reads as a sentence |
| 5 | tag sentence | rejected: rewording only |
| 6 | "shared their AI agent's findings" | rejected: rewording only |
| 7 | "From launch, the main thread uses about 60 % CPU ..." | rejected: rewording only |
| 8 | one-sentence detector definition | rejected: 36 words in one sentence (S6); the current three sentences say the same |
| 9 | "12 to 60 s after launch" | rejected: the 12 to 60 s run from the browser start logged in the qube, not from the launch call |
| 10 | bound sentence rewrite | rejected: rewording only; the current form states the claim as a likelihood, as the proof README does |
| 11 | "The script generates ..." | rejected: rewording only |
| 12 | workaround lead rewrite | rejected: rewording only |
| 13 | "Its [two verdicts][work] requested and confirmed ..." | rejected: the link goes to the mirror index, not to the verdicts (round 1, cut 16) |
| 14 | "start Tor Browser's profiler" | rejected: possessive on a program name (W12), fixed in round 1 |
| 15 | "the main thread's state ... the five busiest threads' CPU times" | rejected: two possessives in one sentence (W12), fixed in round 1 |
| 16 | "The kit keeps only 55 thread names ..." | rejected: reads as a cap of 55 names, but the rule is an allow-list (round 1, cut 22) |
| 17 | "It includes browser libraries ..." | rejected: rewording only |
| 18 | "... so the reporter should then power off the disposable." | rejected: "then" ties the power-off to the late write; the advice is to power off after the capture |
| 19 | healthy and spin sample sentences | rejected: rewording only |
| 20 | "The table excludes these [empty-layout test calls][p-side]." | rejected: drops the plain statement that the test's own call caused the empty layout |
| 21 | DELETE "The code suggests dom0 could also send an empty layout." | rejected: the topic sentence of the paragraph, and the one that marks the dom0 path as code reading |
| 22 | "only the lab's manual Tor Browser installation was affected" | rejected: rewording only |
| 23 | privleapd sentences rewrite | rejected: rewording only |
| 24 | "The intermittent kills suggest a race." | rejected: rewording only |
| 25 | not-tested item: "... All counted steps came after launch." | rejected: false for forward steps; one counted start had a forward step 0.4 s before the browser started. The current item says "every backward step" |
| 26 | "Both machines ran Qubes OS 4.3.2 on bare metal with KSM off." | rejected: without the timing clause, style-check fails the KSM mention ("KSM outside a timing or memory claim") |

Reader, answer 5:

- A late profile write after the 20 s window: the kit section already says so and advises powering the disposable off.
- The bound and the single check per start: the 6 CPU-capped starts count as responsive because each answered the
  ping, and a frozen browser can't (the trigger row says so); a freeze that begins after the check is listed under
  "Not tested". No change.
- A clock step before the launch: listed under "Not tested" since round 1. No change.

Reader, answer 6: the tag, rates.md and correction sentences stay for the reasons given in round 1 (7, 13, 16 and 17);
the disclosure always stays.

## proofs/whonix__tor-browser__preloaded-disposable-freeze-amd-zen5/README.md

| # | Cut | Outcome |
|---|---|---|
| 1 | "This batch retested the [reported start-up freeze](...) ..." | rejected: the link goes to the main proof folder, so its text should name the folder |
| 2 | DELETE " (`logs/screen-batch.log`)" | rejected: the only pointer to the file that shows the screen mode |
| 3 | "the management controller's VGA output" | rejected: rewording only |
| 4 | "the app menu's service call" | rejected: possessive on a program name (W12), fixed in round 1 |
| 5 | "dom0's host name ... the qubes' GUI domain" | rejected: two possessives in one sentence (W12) |
| 6 | "systemd's 10-second watchdog" | rejected: possessive on a program name (W12) |
| 7 | "The reporter's qube kernel and 1920x1080 screen." | rejected: rewording only |
| 8 | "Only two names changed: ..." | rejected: rewording only |

Reader, answers 5 and 6: the timing questions are answered on the audit page and in the main proof README; the
detector sentence, the renaming sentence and the disclosure stay (round 1).

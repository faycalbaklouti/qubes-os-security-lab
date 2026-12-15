# Round 4 (prose) responses, REV-999-BODY

Critics: GPT 6.3 Astra (1 blocking), Gemini 4 Neon (0 blocking, ready after the non-blocking changes), Gemini 4 Carbon
(spare, 0 blocking, ready). Claude Fable 5.2 returned only an acknowledgement (not a review). This was the fourth round
(plan plus three prose rounds), so the council skill allows one arbiter round next; it runs on the fixed texts below.

## Blocking point

1. GPT B1, regression check 4 in the first fold was not runnable: no 25 s rules, and `@<time of the removal>` fails
   `bash -n`. **Fixed** from `run.sh`: a `rules` function written exactly as `rules_expiring` in run.sh (reset, accept
   ICMP with `expire=+N`, drop, delete rule 0), used for A, B, check 1, check 4 and hold.sh; check 4 now creates
   `test-gone`, sets its 25 s rule, sets the template's 25 s rule, creates `test-gone2`, records the time, removes
   both, waits 32 s and queries the journal with `--since "@$G"`, then resets the template, as run.sh does. The whole
   command block of the first fold, cut from `body.md` as posted, passes `bash -n` (`fold1-commands.sh`, exit 0).

## Non-blocking points

- Carbon, Neon: `test-work` was never started. Fixed: `qvm-start -q test-up; qvm-start -q test-fw; qvm-start -q
  test-work` after the test bed, as `bed()` in run.sh does. Check 3 now also ends with the reset run.sh makes.
- Carbon, Neon, GPT: the failure-reasons comment hid the 9 existing-directory errors on main. Fixed: "Both runs fail or
  error on the same 50 storage tests, none of them on the firewall, and neither run got to exercise them. The
  exceptions differ between the runs", with the counts quoted right below. No cause for the difference is claimed.
- Carbon: three-gerund subject and subject shifts in the reply. Fixed: "One helper, `_schedule_expire_rules()`, now finds
  the next expiry for loading, cloning and saving, so saving walks the rules twice."
- Carbon: "The timer callback" twice in a row. Fixed by Carbon's reordering: the skip sentence first, then "It calls
  `save()` without reloading the file first ...".
- Carbon: possessives on program and tool names in authored fold comments. Fixed ("Journal lines of qubesd ...", "from
  main under the tests of this commit", "the warnings summary of pytest", "the size limit of GitHub"). The quoted log
  header "# run base: main's firewall.py ..." is verbatim log text and stays.
- Neon: the update sentence didn't link back to the restart case. Fixed: "The restart case needs no more than an update
  of `qubes-core-dom0`, which restarts qubesd."
- Neon: "the three pings" had no visible antecedent. Fixed: "no ping passed in either case (three in each)".
- GPT: "because it needs a 4.4 dom0" claims more than the proof shows. Fixed with the proof's own facts: "I didn't run
  main live: it is 4.4.1, and the test machine runs 4.3.2."
- GPT: "if qubesd restarts before then". Fixed: "stays in force past its expiry if qubesd restarts before the rule
  expires".
- GPT: "The timer callback also skips ... instead of failing with a traceback" could be "It skips ...". Superseded by
  Carbon's reordering above.
- GPT: lead the reply with the design and drop "so my earlier reply to your review no longer describes the code".
  **Put to the arbiter round:** Neon (round 4) and Fable (round 2, which proposed that sentence) keep the opening with the
  size pair and the stale-reply note in the thread; GPT prefers the design first.
- Carbon, Neon, GPT: the proof README credits the finding to "an unrecorded model", the body to Gemini 4 Carbon from the
  current attribution record. Kept in the body; flagged in SUMMARY.md for the judge to align the README before the
  permalinks go in.
- Neon: if the reply is ever posted top-level, name the reviewer and the thread. Recorded in SUMMARY.md: the reply goes
  in thread r4892618763; the top-level fallback needs that one-line change and a new check.

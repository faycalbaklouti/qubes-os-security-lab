# Round 2 (prose) responses, REV-999-BODY

Critics: GPT 6.3 Astra (3 blocking), Gemini 4 Neon (2 blocking), Claude Fable 5.2 (0 blocking, ready after the
non-blocking changes). Every point below is fixed in the texts or the folds unless it says otherwise.

## Blocking points

1. GPT B1, fold 1 summary "in both cases, up to 10 minutes after expiry": only the restart case was held 10 minutes; the
   disposable was watched for 25 s. **Fixed:** "the expired rule stays in the net qube in both cases, and 10 minutes
   after expiry in the restart case".
2. GPT B2, "within 0.1 s of its expiry and no ping passed afterwards" joins two measurements. **Fixed:** "With the commit,
   in both cases the rule was gone from the net qube's QubesDB within 0.1 s of expiry. Eight seconds after expiry, none
   of three pings passed." The After fold summary names QubesDB.
3. GPT B3 and Neon B1, reply: "`_expire_rules()` then has nothing left to return" hides the second pass; "already
   skipped" is the wrong tense; the question covered only the removal. **Fixed:** present tense ("already skips"), the
   helper named with its second pass ("One helper, `_schedule_expire_rules()`, finds the next expiry in a second pass
   for loading, cloning and saving"), and the question now covers both: "Should I move the removal and the next expiry
   into `_expire_rules()`, as you suggested?"
4. Neon B2, two journal lines in the After fold that the proof folder doesn't contain (D6 row 9). **Fixed by removing
   them.** The fold now says only what the published excerpt supports: it keeps every qubesd line about the firewall,
   an exception in a callback or a destroyed task (README, "Qube names in these files"), so the run's one Traceback is
   not among them. This lane doesn't add files to the proof folder, which REV-999-PROOF is rewriting.

## Non-blocking points

- GPT, Fable: paragraph 1 wording. Fixed with Fable's sentence ("after it expires if qubesd restarts before then, or if a
  disposable inherits ..."), "expire" throughout (W9).
- GPT, Fable, Neon: "Restarts are routine, as every `qubes-core-dom0` update restarts qubesd." Fixed: "The restart case
  needs qubesd to restart while the rule is pending, which a `qubes-core-dom0` update does." The fact is in the spec
  (`%systemd_postun_with_restart qubesd.service`), not in the proof; noted for the judge.
- GPT, Neon: move the `test_006_auto_expire_rules` sentence beside the unit-test result. Fixed (last paragraph); the
  comma before "and" in its parenthetical is gone.
- GPT: "4.3 is affected too" repeats the stock result. Fixed: "4.3 needs the fix too: the cherry-pick has two context
  conflicts, and the proof has the resolved backport."
- GPT: whole-suite block has omissions. Fixed: labelled "Whole-suite summaries ... the first three and last two lines of
  each log", with both raw logs linked and the `diff` of the FAILED and ERROR lines kept.
- GPT, Neon, Fable: reply framing ("The commit no longer has", "Your review suggested", "redid"). Fixed: first person,
  "the callback that duplicated `save()`", and Fable's opening, which also tells him our earlier reply in his thread no
  longer describes the code. **Kept against Fable:** one short clause on what was removed, because the lane brief asks
  for "the size numbers and what was removed"; GPT proposes the same clause.
- GPT, Neon, Fable: model lines. Fixed: GPT 6.3 Astra's round-2 file is a full review, so it is added to both text-review
  lists; Gemini 4 Carbon (round 1), Gemini 4 Neon and Claude Fable 5.2 (rounds 1 and 2) are there. The last round's
  critics are checked against its SUMMARY.md before the item is queued. The patch qualifier is now in parentheses.
- Neon, Fable: "as its net qube still applies the rule" repeats paragraph 1. Fixed: the sentence ends at "gave it".
- Neon, Fable: the stock result stated twice, stacked "after". Fixed: paragraph 2 keeps the demonstration clause; the
  verification paragraph gives only the 10-minute restart result and the after measurements.
- Neon: "Its callback" anaphora. Fixed: "The timer callback".
- Neon: paragraph 4 mixed three topics, "stock qubesd". Fixed: the removed-qube skip moved next to the callback sentence
  ("It also skips a qube removed in the meantime. Before, that case logged a traceback."), the test sentence moved to
  the last paragraph, "stock" kept only for the package.
- Neon: "this commit's qubes/firewall.py" possessive and mixed "change"/"commit". Fixed: "from this commit"; "the commit"
  throughout the visible text and fold labels.
- Fable: causal "as" four times. Fixed: "because" where a reason is meant.
- Fable: C6.3 citation in PLAN.md. Fixed: C6.3 says "implement theirs or withdraw"; the reply asks (D5.3, S5), and if he
  says yes the code lane implements his shape without arguing. Recorded in PLAN.md and SUMMARY.md.
- Fable: length about 345 words of prose. No further cut, as Fable advises; nothing added beyond the fixes above.
- Fable: README says "firewall qube" and "lists all 19 qubes" for every run, while the third run printed 20. Out of scope:
  the README belongs to REV-999-PROOF, which is rewriting it now; flagged in SUMMARY.md for that lane and the judge. The
  body cites neither.
- Fable: the swap record ended with "cleanup" and "RUN-FINISHED" before the patched run's log. Fixed: the record of all
  three swaps now closes the third fold, after the run it ends with.

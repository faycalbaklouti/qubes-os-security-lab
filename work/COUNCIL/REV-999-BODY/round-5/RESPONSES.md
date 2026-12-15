# Round 5 (arbiter) responses, REV-999-BODY

Critics: GPT 6.3 Astra (0 blocking, ready after the non-blocking changes), Gemini 4 Neon (0 blocking, ready), Claude
Fable 5.2 (0 blocking, ready). RESULT: clean. This was the arbiter round the council skill allows after four rounds;
the process stops here, and `body.md` and `reply.txt` stay byte-identical to this round's inputs (sha256 f8e3ea0a...
and 10f03469...). Changing them now would need another round, so the non-blocking points below are recorded, not
applied.

## Arbiter questions

1. Regression command block: all three keep it as it is (it follows run.sh, `bash -n` exits 0). Followed.
2. Reply opening: Gemini 4 Neon and Claude Fable 5.2 keep the current opening with the size pair and the stale-reply
   clause, citing PRS.md section 5 and core-qrexec#154 (replies maintainers approve open with what changed) and the 11
   Dec reply that sits directly above in the thread. GPT 6.3 Astra prefers the design first. Followed the two with
   maintainer evidence: the opening stays.

## Non-blocking points (not applied; texts stay the reviewed bytes)

- Fable, Neon, GPT: the fold comments "Their commands, written out" and "each followed by the checks above" are broader
  than the excerpt (checks 1 to 3 omit their waits and probes, check 4 reads only the journal, check 5 also lists
  `test-bad` and reads the journal). The commands shown are exact, the log printed right below shows what each check
  did, and run.sh is linked in that fold. Optional follow-up for a later revision, with a new round.
- Fable, Neon: check 5 lacks the journal query behind the line "journal since the restart, lines about the firewall of
  test-bad:" (`B=$(date +%s)` before the restart, then `journalctl -u qubesd --since "@$B" -o short-iso --no-pager |
  grep test-bad | grep -i firewall`). The output and the warning it shows are in the After fold; the query is in
  run.sh. Optional follow-up.
- Fable: the hold.sh comment comes before its two commands. Optional follow-up.
- Fable: "The restart case needs no more than an update of `qubes-core-dom0`, which restarts qubesd" could be "An update
  of `qubes-core-dom0` restarts qubesd, so it can trigger the restart case." The fact holds (spec scriptlet, linked from
  the proof README); the live runs used `systemctl`, which the fold shows. Optional follow-up.
- Fable: "Eight seconds after expiry, no ping passed in either case (three in each)." follows "With the commit, ..." in
  the same paragraph, so the condition is the preceding sentence's. Optional follow-up to join the two.
- Fable, GPT: reply helper sentence wording ("now finds the next expiry" versus "schedules the timer"). The helper does
  both; the sentence names the part his suggestion was about. Optional follow-up.
- GPT: lead the reply with the design and drop the stale-reply clause. Decided by the arbiter question above: kept.
- Neon: three inanimate possessives in fold comments ("The run's one Traceback", "The run's own excerpt", "the
  repository's ./run-tests"). Optional follow-up; W12 forbids possessives on programs, files and identifiers, and these
  are on "run" and "repository".
- Neon, Fable, GPT: the proof README's model line credits the finding to "an unrecorded model". For the judge before the
  permalinks go in (SUMMARY.md); the body keeps Gemini 4 Carbon from the current attribution record.
- Fable: length after substitution. 61,890 characters with a 40-character commit, under 65,536.
- Fable: the critic's environment lacked spaCy. This lane's final checks ran with the detectors
  (`style-check-body.txt`, `style-check-reply.txt`: 0 failures; body 1 warning on the model line).
- Fable, GPT: decisions to keep (body A, the question to Marek, the before result in both the grounds and the
  verification, the folds): kept.

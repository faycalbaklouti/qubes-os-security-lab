# RESPONSES, round 4 (author Claude Opus 5.5, 15 Dec 2026)

Round 4 (run again at 14:44 UTC after the first attempt failed for all critics at 14:29 UTC; that attempt is kept as round-4-attempt-1): blocking (GPT 6.3 Astra 1 blocking, 6 non-blocking; Gemini 4 Neon 1 blocking, 5 non-blocking; Gemini 4 Carbon timed out after 900 s, no critique). Both blocking points are the same point, and it is fixed as asked. Steps, the excerpt and the fold are unchanged.

## GPT 6.3 Astra

B1. The summary dropped the condition that the call still waits for its answer. Fixed: "A qrexec call from a qube gets no answer if a signal kills its policy handler before the call is allowed or refused. The policy handler is the process that qrexec-daemon in dom0 forks to get the policy decision." This is the condition `reap_children()` tests (`response_sent != RESPONSE_PENDING` at lines 826-833 of qrexec-daemon.c in 4.3.15, EVIDENCE-round-2.txt), and the run killed the handler while the call waited at its ask prompt. The proof README has the same sentence.

N1. The script looked up the daemon PID before the call and printed the lookup under step 5 without running it again. Partly fixed: the proof README now says so under step 5, and says that the lookup finds the same process when run at step 5, because `pgrep -o` takes the oldest match and the handler is a younger fork with the same command line (the ps line in the fold shows that command line). Rejected: moving the lookup into step 4 of the issue. The step works as written, and the fold prints the run's own labels, so a moved line would make the steps disagree with the fold.

N2. Two observations joined with "and". Fixed: "The caller's qrexec log got no line about the killed process. The call from step 7 worked." I kept "no line about the killed process" rather than "only notification messages": it is the check that matters, and the fold gives the counts.

N3. The excerpt leaves out the step 6 heading. Fixed: "An excerpt from my run, with the qube renamed:" (one qube name appears in those lines).

N4 to N7. Release and scope, reproduction and Expected, diagnosis and classification, references and disclosure. Kept as advised.

CHOICE: revised A with the full-trace fold. Kept.

## Gemini 4 Neon

B1. Same as GPT B1: the summary omits when the kill must happen; after an allow decision the same child goes on to connect the service. Fixed as in GPT B1 ("before the call is allowed or refused").

N1. "it" changes its referent in Actual sentence 2. Fixed: "One second after the kill the daemon had no child. The call from step 4 still waited until its 60-second `timeout` ended it."

N2. Sentence 3 joins two observations. Fixed as in GPT N2.

N3. The lead-in names "qubes" for one qube and doesn't say it is an excerpt. Fixed as in GPT N3.

N4. "its `policy_pending` slot" changes referent. Fixed: "But the daemon skips a handler that a signal killed. So it neither refuses that call nor frees the slot that the call holds in `policy_pending`:".

N5. The step 5 lookup in the script. Fixed in the proof README as in GPT N1; the body's step works as written.

CHOICE: revised A. Kept.

## Gemini 4 Carbon
Timed out (900 s), no critique. The review list in the model line names only critics with a valid critique in some round (GPT 6.3 Astra, Gemini 4 Neon, and Claude Opus 5.5 in round 1); Gemini 4 Carbon timed out in rounds 2, 3 and 4 and isn't named.

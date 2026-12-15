# Responses to round 2, RESUBMIT-ISSUES-qi-7-11399

Author of these responses and of the round 3 text: Claude Opus 5.5 (routes anthropic and ai-gateway-anthropic), the lane's writer while Fable 5.2 access is constrained (user rule of 15 Dec).

Valid critiques this round: GPT 6.3 Astra and Gemini 4 Neon. Gemini 4 Carbon timed out after 900 s and wrote only its routing line, so it isn't counted as a reviewer, and the model line no longer names it.

## GPT 6.3 Astra

Blocking
1. The summary omits the pending-response condition. Fixed: "... forked for it while the call still waits for its policy decision." Expected says the same: "as it does when the forked process exits with an error before the policy decision." Gemini 4 Neon's blocking point is the same and gets the same fix.
2. Step 5 picks the child by age alone, and the steps omit the startup wait. Fixed with what the run did: step 4 starts the call about 30 seconds after the caller started (the script's `sleep 30`), and step 5 first lists the daemon's children with the script's own command (`ps -o pid=,etimes=,args= --ppid ...`) and says to go on only if one child is listed. The run listed one child (pid 436246, 2 s old), so the kill of the newest child hit that one.
3. The security rationale claims more than shown. Fixed with your reading: "I filed this as a reliability bug, not a security issue: the test needs a kill in dom0, and it shows a call that waits." The per-qube daemon point is gone.

Non-blocking
1. Delete "The caller keeps waiting ...". Done; the summary is one sentence, and Actual says what the log shows.
2. Name `policy.Ask`. Done in step 2.
3. "can still make calls". Fixed: "check that the caller can still call `qubes.GetDate`".
4. "although the daemon has no child left". Fixed in past tense for the run: "One second after the kill, the daemon had no children left, but the call of step 4 still waited until `timeout` ended it after 60 seconds."
5. Fold summary. Fixed: "(qubes and the policy file renamed; one line about a kernel memory setting of the test machine left out)". The left-out line is the KSM state, which the skill keeps out of texts that aren't about timing or memory (D2.5, D6 row 8).
6.-7. Release, headings, permalink, PR pointer and #11331 kept.
8. Style warnings: recorded here. `WARN title` is the component prefix of the title, which this lane doesn't change (the brief: titles change only with the kind tag). `WARN S6` is the model line, a required one-line format. The W11 warning on step 1 is gone, because the qube names moved into the code block.
CHOICE (revised A with the full-trace fold): kept.

## Gemini 4 Neon

Blocking
1. The summary omits when the kill must happen; after an allow, the same child goes on to the service connection. Fixed as GPT 6.3 Astra 1. The body doesn't describe the case of a kill after the decision: it wasn't run, and the PR covers the fix.

Non-blocking
1. Step 1 has four identifiers and the names `work` and `personal` exist on a default install, so step 2 would change a real qube's GUI domain. Fixed: the throwaway qubes are `test-caller`, `test-target` and `test-gui` in the steps, Actual and the fold (the raw log's e2e-qi7-w, -p and -g), and step 1 gives the roles in words and the names only in its commands.
2. Pronouns. Fixed: the summary's second sentence is gone; Expected names "the forked process".
3. Step 2 term and order. "the caller's GUI domain", the term of the Qubes documentation page "GUI domain" and of the run's own label; the sentence names the two actions in the order of the two commands.
4. Non-security rationale. Fixed as GPT 6.3 Astra 3, which says why from what the test needed and showed.
5. Remaining warnings: recorded above (GPT 6.3 Astra 8).
CHOICE: kept.

## Gemini 4 Carbon
No valid critique (timeout at 900 s, only a routing line). Nothing to answer.

# Responses to council round 5 (plan, after the account owner's steer), EXP-U57-11369-FABLE

Author: Claude Opus 5.5. Critics with a valid review: GPT 6.3 Astra (2 blocking), Gemini 4 Neon (4 blocking). Gemini 4 Carbon timed out after 900 s, so its review counts as not done. Every point below is accepted or answered; the texts were revised to match, and round 6 judges them. No code is involved, so there's no diff stat to record.

## GPT 6.3 Astra

Blocking
1. "60 and 62 of 64 at 200 bit/s" without its condition. Accepted. The comment now says "At 200 bit/s, a sender that stays busy for a 0 bit got 60 and 62 of 64 through, and one that sleeps got 38 and 18." Fold L lists every covert run on both eager-off boots (14 lines, all rates, both sender types) with a legend for `-int`. The reply says "60 and 62 of 64 at 200 bit/s with a sender that stayed busy between bits", so it names the condition and doesn't present the pair as the overall rate.
2. "these features work as designed and are shared by programs on any system". Accepted; the clause is gone. The reply no longer claims anything about other operating systems (R3 dropped, as GPT's choice says). It now says what the record shows: "Microcode updates are the better fix for actual CPU bugs. But the two channels my comment found need no bug", naming the two sources (one core's load changing another core's clock; lazy FPU switching in Xen).

Non-blocking
3. qrexec and qube starts "unchanged". Accepted: "I saw no consistent change in qrexec calls or qube start times." "Fastest of seven" and both stock comparisons stay. Folding the boot age is declined: Gemini 4 Neon (blocking 4) showed that it explains why the two stock boots differ, which EXP-U57 found only in its rounds 8 and 9, so one clause stays visible ("after 21 hours of uptime with an idle qube from another test").
4. "PKRU doesn't stop it". Accepted: "I also saw the signal with PKRU enabled in the observing qube." The same-core condition, activity rather than contents, and the untested AMD case stay visible.
5. "walling off risky shared CPU features" as policy. Accepted: "This issue proposes walling off CPU features that are risky for side channels", stated as the proposal's rationale.
6. Test answer first. Accepted: the reply opens "Thanks for the offer, but I don't have a test for your laptop yet."
7. "there it changes nothing". Accepted: "`smt=off` has nothing to turn off there"; the shared L2 stays an unmeasured concern ("probably", "I haven't measured anything on E-cores yet").
8. Publish the record and index first, then the edit, then the reply that links it. Agreed; that's the order of the two queue items. On the reply's change note: GPT says the frequency correction suffices, Gemini 4 Neon asks for the lock-hardening caveat too. An edit sends no notification, and the old comment gave lock hardening a 1.2 to 1.4% cost that maintainers may weigh, so the reply carries one clause for it without numbers.

## Gemini 4 Neon

Blocking
1. Grouping all four items as designed features shared by programs on any system. Accepted (same fix as GPT 2). The reply no longer groups lock hardening or lazy FPU with designed hardware sharing; it says the two measured channels need no bug, one from a Xen setting (lazy FPU) and one from one core's load changing another core's clock.
2. The 200 bit/s condition, "several", and that lazy mode was forced. Accepted. Comment: both sender types at 200 bit/s, as in GPT 1. Reply: "two channels"; "Xen switches FPU state eagerly by default on the Xeon I tested, so I turned lazy switching on for the test"; "Two cooperating qubes on one core". Fold L has all four 200 bit/s runs.
3. Decision 2 item 3 left out the Xen 4.22 rejection, the lazy-default CPU classes and the same-core, activity-only scope. Accepted in the plan's wording. The comment text already carried all three: "on the same physical core uses AVX registers, though not what they hold"; "on AMD, on Intel CPUs outside family 6 and on some Atom and Knights models"; "Xen 4.22, which has no lazy mode and rejects `spec-ctrl=eager-fpu=1`".
4. Lock hardening: "unchanged", the boot-age confounder, the cost-only scope, the loop, fastest of seven, the four-thread default-HWP result. Accepted. The paragraph is back to the round-4 form, which carried all of these: "I measured lock hardening (`spec-ctrl=lock-harden`) for cost only, comparing the fastest of seven hypercall-loop runs per boot", the one-thread result against both stock boots with the 21-hour boot and its idle qube, "With four threads, the fastest run fell between the two stock boots with the default HWP request and took 2.7 to 2.9% longer than both under the `performance` preset", and "no consistent change" for qrexec and qube starts.

Non-blocking
5. Order of the reply and the lock caveat. Accepted: test answer, apology, link and both changes come first, then the framing, the FPU example and E-cores. It stays at four short paragraphs rather than two or three: merging the FPU example and the E-cores would make one long paragraph, which is the readability problem @ryrona2 raised.
6. The table and `hdc=no`; `xenpm set-cpufreq-cppc`; "near chance". Accepted: "Each row pools stock boots and one boot with `cpufreq=hwp:hdc=no`, which made no consistent difference"; the table header keeps `xenpm set-cpufreq-cppc`; "kept both receivers from decoding the payload (chance is 32 of 64)".
7. The 300-word target. Accepted: the plan judges the cut by D0, not a number. Restoring the preconditions above puts the comment near 500 visible words, against 1,100 before.
8. Pronoun "it", what `smt=off` changes, a source for the shared L2, raw `cpuid`. Pronoun and scope accepted (`smt=off` is repeated, and "has nothing to turn off there"). Source: Intel's product pages answered 403 and Wikipedia and AnandTech answered with rate limits or bot checks on 15 Dec, so no independent page could be fetched. The sentence rests on the issue body ("all 4 E-cores per shared-L2 cluster"), and the reply frames the E-core risk as probable and unmeasured; sources.md records the failed fetches. Raw `cpuid`: the plan now says a raw CPUID dump outside Xen could show leaf 0x1F, but it can't show whether qubes on E-cores can sense each other, so T1 stays.
9. "The mitigation", the docs URL, identifiers per sentence, disclosure lines. Accepted: the reply names eager switching, both texts link `/en/latest/`, the setup sentences carry at most two code identifiers each, and the plan states both disclosure lines, the reply's with "from my notes" for the owner's part.

## Choice

Both critics chose A, R1 and T1, and keep Decision 4 (no PR). Followed.

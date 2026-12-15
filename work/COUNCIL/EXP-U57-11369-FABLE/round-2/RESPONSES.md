# Responses to council round 2 (texts), EXP-U57-11369-FABLE

Author: Claude Opus 5.5. Critics: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (the Fable 5.2 slot answered with an empty file at 11:01Z, so the tool ran the spare). The artifacts changed: comment.md, reply.md, the publish README and the tracker fix (both pages), with the claim map updated. No code is involved, so there is no `git diff --shortstat`; sizes are below.

| File | Round 2 input | Round 3 input |
|---|---|---|
| comment.md | 10,085 bytes | 12,210 bytes |
| reply.md | 1,188 bytes | 1,373 bytes |
| tracker-fix.diff | 2 files, 13 insertions, 5 deletions | 2 files, 24 insertions, 15 deletions |

The comment grew because the cost fold now includes boot b1 and the AVX2 sharing counts (Gemini 4 Neon 8), and the visible text gained the untested passive case, the Xen 4.22 option and the four-thread result with the default request. The reply grew by the link and the split sentences. The tracker fix grew because it now scopes every retracted claim on the first record page (Gemini 4 Carbon 2, GPT 3).

## GPT 6.3 Astra

Blocking
1. Pooling sentence. Fixed: "The sleeping receiver ran on two stock boots and one with `cpufreq=hwp:hdc=no`, the busy one on one stock boot and the `hdc=no` boot."
2. Lock-hardening statement in the reply and the index row without the four-thread exception. Fixed: the reply says "With the default HWP settings, I also can't tell the lock-hardening cost apart from differences between boots"; the index row now reads "not separable from differences between boots with the default HWP request, 2.7-2.9% with four threads under EPP=0".
3. "Lower bound" still on the first record page and "all 4 items" in the index. Fixed: the Item 1 row and the section heading say "shared-LLC run", the "conservative lower bound" sentence is replaced by "This run shows an L3 channel between separate P-cores. It says nothing about E-cores that share an L2 cache, which no hybrid CPU here could test."; the index says "no hybrid CPU tested".
4. Causal "is caused by HWP autonomous P-state scaling". Fixed: replaced by "On Rocket Lake Xeon E-2386G, the cross-core clock jump (+359 to +389 MHz) stayed with HDC disabled and with turbo disabled."
5. Laptop and cost claims in the reply joined as if shown on the user's hardware. Fixed: "Going by the source, Xen 4.19.6 already uses eager FPU switching by default on 12th-gen Intel CPUs" and "On the Xeon I tested, eager switching removed the signal without a measurable slowdown".
6. Microcode prediction. Fixed: the "probably wouldn't change it" sentence is gone; the reply says "I didn't test other operating systems or compare microcode versions", which also answers the question about regular operating systems.

Non-blocking
7. Lead with the observable effect. Accepted: "Two cooperating qubes on separate cores could still pass data through CPU clock changes with `cpufreq=hwp:hdc=no` and with the HWP `performance` preset, on an Intel Xeon E-2386G."
8. "runs at a different clock", "hid the signal". Accepted: "the clock speed of the receiver's core changes"; "got only 34 of 64 bits right".
9. "Only the fixed `desired:35` kept both receivers from decoding". Accepted as "With a fixed `desired:35`, neither receiver decoded the payload (chance is 32 of 64)", also in the first record's note. Not taken: "reliably", which hedges a result shown in every run.
10. "The channel needs code in both qubes". Accepted in the form "Both qubes ran cooperating code in this test, so it measured a covert channel", next to the documentation link (Gemini 4 Neon's point too).
11. Hardware limits by subject; setup bookkeeping. Accepted: the E-core sentence stands alone, AMD sits with the FPU defaults, the core count and the one-option-per-boot detail moved to the record.
12. "told AVX2 and OpenSSL SHA-512 bursts from idle time". Accepted: "told the other qube's busy windows from idle ones ... both for AVX2 loops and for OpenSSL SHA-512".
13. Drop the 7,954,615,477 total. Rejected: the count is what makes "none" strong, so the text keeps it rounded ("out of 7.95 billion in 18 runs") and the fold has the exact sum.
14. Name the statistic. Accepted: "The fastest of seven one-thread dom0 `sched_yield` runs took 1.2% longer"; "I measured lock hardening ... for cost only".
15. Evidence placement. Agreed; PROOF_URL is replaced by the commit permalink before posting (queue condition).
16. Answer the offer first and link the comment. Accepted: the reply opens with the answer to the offer and links the rewritten comment.
17. "I have no checked test". Accepted: "I don't have a test for that yet."
18. "which ... says Qubes can't prevent" antecedent. Accepted: "My frequency test used two cooperating qubes, so it measured a covert channel, which the Qubes OS documentation says Qubes OS can't prevent."
19. Tracker wording. Accepted: "its topology detection reads leaf 0xB, not 0x1F"; "strictly" and "consenting" removed.
20. Disclosure consolidation. Accepted in the reply ("reply, re-check and source reading by Claude Opus 5.5"); the comment groups the steps per model. The S6 warnings stay: the line has to name every step and model, and the semicolons keep the steps apart.

## Gemini 4 Neon

Blocking
1. Frequency scope: only the encoded payload needs code in both qubes. Fixed: "Both qubes ran cooperating code in this test, so it measured a covert channel", plus "I didn't test whether a qube can tell this way when a qube on another core is busy without its help." The README's "Not covered" gets the same item.
2. Pooling statement. Fixed (as GPT 1).
3. Lock-hardening qualification. Fixed (as GPT 2).
4. First record: the shared-L3 retraction attributed to the host-B runs; rows that disagree with the note; "3-arm"; "all 4 items"; "has the runs". Fixed: the note now says the re-check "changed two measured conclusions" and "a review on the same day found two inferences that the runs don't support", with four bullets; the Item 1 row says "lists no leaf `0x1F` in `xen-cpuid -p`, which lists no basic leaf above 0xd"; the Item 3 row ends "The re-check couldn't separate the hypercall figures from differences between boots (note at the top)."; "Bare-metal 3-arm" became "Bare-metal, three boots"; the index says "no hybrid CPU tested"; "has the runs" became "holds the new runs and the Xen source reading". The re-check README's "Not covered" now says the L3 run isn't a lower bound for E-cores.

Non-blocking
5. Xen 4.22 rejects `spec-ctrl=eager-fpu=1`. Accepted: "which has no lazy mode and rejects `spec-ctrl=eager-fpu=1`".
6. Untested hardware and "two qubes ran the tests". Accepted: "The cross-qube tests ran between two throwaway PVH qubes"; AMD sits with the FPU paragraph.
7. Statistic, four threads with the default request, uptime, possessive. Accepted: fastest of seven named; "With four threads, the fastest run fell between the two stock boots with the default request and took 2.7 to 2.9% longer than both under the `performance` preset"; "an idle qube from another test". Kept "21 hours": the uptime is 78,682 s (21 h 51 min), and the record uses the same figure.
8. A trace for "Turning eager switching off saved no measurable time". Accepted: the cost fold now includes boot b1 (`spec-ctrl=eager-fpu=0`) and the AVX2 sharing counts.
9. Disclosure semicolons and "first version of this comment". Rejected: the brief asks to name the number check and the first version of the comment with their model, and the semicolons keep the steps apart; the warnings are answered in SUMMARY.md. The repeated Opus credit in the reply is collapsed.
10. D0 cleanups. Accepted: "with `hdc=no` and with `performance`" instead of "under both settings"; "qubes" instead of "guests"; "no read showed AVX state in use, out of 7.95 billion in 18 runs"; "Qubes OS" in both texts; "I don't have a test for that yet"; the cost claim scoped to "the Xeon I tested". The first record's "this receiver was at chance" stays: it describes the 150 ms receiver, which got 32 to 35 of 64 there.

## Gemini 4 Carbon

Carbon reviewed the round-2 inputs, so several of its points match fixes already listed above.

Blocking
1. Tracker fix: "Xen reads leaf 0xB only" is too broad; the index row claims all four items, drops the four-thread exception and doesn't link the re-check. Fixed: the note and the index row now say "its topology detection reads leaf 0xB, not 0x1F"; the row says "no hybrid CPU tested", carries "2.7-2.9% with four threads under EPP=0" and links `[re-check](QubesOS__qubes-issues__11369-recheck/README.md)`. The re-check's own index row is added by `publish_and_push.py` with the row text given in the queue item.
2. Tracker fix leaves retracted claims, "3-arm" and Gemini prose on the first record page; rewrite the whole page. Partly fixed, partly rejected. Fixed in place: "shared-LLC lower-bound runs" (environment table), "Verifies Xen 4.19.6 omits leaf 0x1F" (now "Shows the `xen-cpuid -p` listing and the single flat Credit2 runqueue"), the heading "Shared-LLC Lower Bound", "Live Xen 4.19.6 topology proof" and its "leaf 0x1F is never parsed" inference (now says the listing can't show it and the source does), "bare metal provides the deterministic 3-arm proof", the causal EPP=128 sentence, "near chance"; the top note now also says the single Credit2 runqueue shows nothing about leaf 0x1F, because Credit2 makes one runqueue per socket by default (Xen 4.19.6 `docs/misc/xen-command-line.pandoc`, `credit2_runqueue` "Default: `socket`"). Rejected: rewriting the page into current state. AGENTS.md section 3 says to "publish original traces with their scope and preserve explicit retractions where independent evidence contradicts a claim", so the first record keeps its own runs and numbers under a retraction note. The Claude rewrite of that Gemini page belongs to the DOCS-REFRESH lane and is listed as a follow-up in SUMMARY.md; the Models line now says which parts are Gemini 4 Neon's.

Non-blocking
3. Xen 4.22 rejects the option. Accepted (as Gemini 4 Neon 5).
4. "under both settings". Accepted (as Gemini 4 Neon 10).
5. Four threads with the default request and the statistic. Accepted (as Gemini 4 Neon 7).
6. The reply's lock-hardening clause and the dropped shared-L3 estimate. The clause is qualified (as GPT 2). The shared-L3 estimate isn't mentioned: the reply already says the E-core case wasn't measured, and the rewritten comment no longer carries the estimate.
7. "I have no checked test for it". Accepted: "I don't have a test for that yet."
8. Disclosure lines: semicolons and the reviewer list. The reviewer list now follows the round summaries' actual models (GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon on the texts, Claude Opus 5.5 on the plan); Fable 5.2 is left out because its slot answered empty. The semicolons stay (as Gemini 4 Neon 9).

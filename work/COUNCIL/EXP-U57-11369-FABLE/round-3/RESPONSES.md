# Responses to council round 3 (texts), EXP-U57-11369-FABLE

Author: Claude Opus 5.5. Critics: GPT 6.3 Astra, Gemini 4 Neon, and the spare (Gemini 4 Carbon) for the empty Fable 5.2 slot. Both critics that answered first agreed with the two round-2 rejections (no rewrite of the first record into current state; semicolons kept in the disclosure lines).

## GPT 6.3 Astra

Blocking
1. "stayed with HDC disabled and with turbo disabled" contradicts the +264 MHz turbo-off run. Fixed: "the cross-core clock difference was +359 MHz with the stock settings, +389 MHz with HDC off and +264 MHz with both HDC and turbo off."
2. Qube starts under `performance` don't overlap either stock boot. Fixed in the comment ("I saw no consistent change in qrexec calls or qube start times"), in the README's opening bullet ("no consistent difference") and its comparison row ("qrexec calls within the ranges of both stock boots; qube starts within them with the default HWP request and between them under `performance`", verdict "no consistent change"), and in CLAIMS.md row 25 with the ranges.
3. Index row percentages without a denominator. Fixed: "AVX activity in the other qube visible with lazy FPU switching, absent with eager switching (no measurable cost); frequency channel open with the default HWP request and with hdc=no; ..."

Non-blocking
4. The two sentences before the table repeat it. Accepted: removed; the lead now ends "Bits right out of 64 at 5 bit/s, for two receivers:".
5. Pooling sentence and "without its help". Accepted: two sentences ("The busy receiver ran on one stock boot and the `hdc=no` boot."); "I didn't test whether a qube can see this way when another qube is busy, without that qube cooperating." The README's "Not covered" item says the same.
6. Name the comparison once. Accepted: "I measured lock hardening ... for cost only, comparing the fastest of seven runs per boot."
7. Reply: "overstated" instead of "I've rewritten". Rejected: "I've rewritten my comment above" tells the reader where the current text is, and the next two sentences say what changed. The documentation sentence stays in the reply because it answers @ryrona2's "it sounds odd mitigations like what you suggest would even be needed" for the frequency item.
8. Tracker wording. Accepted: "deterministic" deleted, "report all 8 cores in one ... Runqueue 0", "No hybrid CPU was tested." The note keeps its short lead sentence, then the four corrections.
9. Disclosure semicolons. Agreed, kept.

## Gemini 4 Neon

Blocking
1. The 2.7 to 2.9% figure doesn't name its workload and reads as part of the page's own figures. Fixed: the note says "The re-check found one exception, in a run this page doesn't have. With four threads under the performance preset, the dom0 `sched_yield` loop was 2.7 to 2.9% slower with lock hardening than on both stock boots."; the index row says "2.7-2.9% in the four-thread dom0 sched_yield loop under the performance preset"; the README bullet names the loop too.
2. "EPP=0" for the `performance` preset. Fixed: the Item 4 cell and the index row name "the `performance` preset"; the attribution paragraph says "the `performance` preset (`EPP=0`)".

Non-blocking
3. Heavy subjects. The 11-word subject was in a sentence that round 3 removed; the lock sentence now starts "With the default HWP request, a one-thread dom0 `sched_yield` loop".
4. Name the default HWP request for the 1.2%. Accepted (same sentence).
5. "without its help". Fixed (as GPT 5).
6. Plan review by Claude Opus 5.5 reads like self-review. Accepted: both disclosure lines now say "plan and a source check by Claude Fable 5.2; review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, and of the plan by Claude Opus 5.5".
7. "the previous qube's registers". Accepted: "AVX registers".
8. "a 150 ms-average receiver". Accepted: "a receiver that keeps its core busy through 150 ms windows".
9. Semicolon in the first record's Models line. Accepted: comma.
10. Bullet 4 subject, possessive, pronoun, hex in backticks. Accepted: "The nested `xen-cpuid -p` listing says nothing about leaf `0x1F`, and neither does the single Credit2 runqueue. Xen keeps no basic leaf above `0xd` in its CPUID policy, and Credit2 makes one runqueue per socket by default. In the Xen source, topology detection reads leaf `0xB`, not `0x1F`." The Item 1 paragraph uses the same wording; "flatten" became "report" (GPT 8).

## Gemini 4 Carbon

The Fable 5.2 slot ran (actual model claude-fable-5-2) but returned only an opening line with no verdict, so the tool ran this spare.

Blocking
1. The turbo-off sentence on the first record page. Fixed (as GPT 1).

Non-blocking
2. Use the documentation's own term. Accepted: "so it measured a cooperative covert channel" and "says Qubes OS can't prevent cooperative covert channels" in the comment, "a cooperative covert channel" in the reply.
3. Heavy subjects and "the default request". The first subject went with the removed sentences (GPT 4), the lock sentence starts with "With the default HWP request", and the four-thread sentence now says "the default HWP request".
4. Make the 12th-gen claim checkable on the linked page; light verb in the reply. Accepted: the README's source table says "family-6 models the list doesn't name, such as this Xeon and the 12th-gen hybrid Core models, get eager FPU"; the reply says "no test for that exists yet".
5. "first version of this comment" in the disclosure. Rejected: the brief asks the closing line to name the number check and the first version of the comment with their model, and the line describes who did what, not the text's history. There's no "also" left in the Fable 5.2 clause. The S6 explanation is in SUMMARY.md.
6. Bullet 2 of the note and the DOCS-REFRESH follow-up. Done: the note says the four-thread run is "in a run this page doesn't have"; the full rewrite of the page's 14 Dec text stays a follow-up in SUMMARY.md.

## Changes made after the critiques, beyond their points

- Two sentences this round added on the first record page had three or four code names each (W11), so they were split: "The `xen-cpuid -p` listing goes straight from basic leaf `0xd` to the extended leaves, as on any CPU. Xen keeps no basic leaf above that in its CPUID policy. The source shows the topology point instead: `detect_extended_topology()` reads only leaf 0x0B, in `xen/arch/x86/cpu/common.c`."
- Two double possessives (W12) in the comment and the README were reworded: "I didn't test whether a qube can see this way when another qube is busy, without that qube cooperating."

# PLAN r01: our measurement comment 7690500383 on QubesOS/qubes-issues#11369

The fold and link decision is in PLAN-shared.md: a three-row table (one row per boot option), the E-core item in a
paragraph, one fold of exact commands and their exact output, run over the published logs at the linked commit
(greps-exact.txt has the run). The posted comment was written by Gemini 4 Neon (lane and judge); none of its sentences
is kept. Derived figures show their operands in the fold (674,916,958 is the sum of five GRAND_YMM totals; 1.2% and
1.4% are 2535.9/2505.2 and 623.7/615.3).

Writer: Claude Opus 5.5 (this lane's session after its fallback from Claude Fable 5.2 at about 17:15 UTC on 14 Dec). Round 1 runs with --author anthropic/claude-opus-5-5, so the critics are GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2.

## Claims
| # | Sentence (short) | Where |
|---|---|---|
| 1 | three of four items measured on bare metal: Xeon E-2386G, Rocket Lake, 6 P-cores, smt=off, stock 4.3.2 packages, KSM off in dom0 | README.md "Environments"; fold |
| 2 | unprivileged process in one qube watched another, or received from a cooperating process; no memory contents or keys read; lock hardening cost only | README.md first paragraphs |
| 3 | eager FPU off: 20 of 20 windows (AVX2, SHA-512); on: no signal in five runs; no measurable cost | fold (correct=20/20; five GRAND_YMM=0/...; QREXEC and BOOT means); README.md overhead table (ranges) |
| 4 | hdc=no: 64 of 64 bits at 5 bits/s, HDC on and off | fold (HDC lines; SUMMARY 64/64 with delta 359.13 and 388.72) |
| 5 | lock-harden: 1.2% and 1.4% on the sched_yield loop; other timings within spread | fold (yield_lock lines; QREXEC and BOOT means); README.md overhead table ranges |
| 6 | Xen turns eager FPU on by default only for Family 6 Intel; nested stock boots: off on AMD Family 25 and Intel Family 15 | README.md Item 2 details; fold (Support for PV VMs lines) |
| 7 | channel also worked with PKU enabled (XCR0=0x2e7); the issue text assumed CR4.PKE=0 | fold (XCR0 lines in greps-exact.txt are in the record); README.md Item 2; issue body |
| 8 | performance or fixed desired: 32 to 35 of 64 bits, chance; more power | fold (35/64, 33/64, 32/64); README.md Item 4 "at higher idle/active power" |
| 9 | no hybrid CPU; nested boot with two dies of four cores: no leaf 0x1F, max leaf 0x24; one Credit2 runqueue | README.md Item 1; fold (TOPO) |
| 10 | two P-cores sharing the 12 MiB L3: 64 of 64 at 10 and 20 bits/s; E-core L2 not tested | fold (llc SUMMARY lines); README.md Item 1 |

## Model record for the last line
Measurements: lane EXP-11369-SIDECHAN, Gemini 4 Neon (167 assistant messages, per attribution.json). Number check of
the posted comment: judge JQ-11369, Gemini 4 Neon (82%) and Claude Opus 5.5 (18%). This lane read the logs again: Claude
Fable 5.2 before the session fallback, Claude Opus 5.5 (the greps in the fold). This text: Claude Opus 5.5.

## After the reply of 15 Dec (PLAN-reply.md has the options, trade-offs and evidence)

ryrona2 replied on the issue on 15 Dec 2026 at 08:45 UTC. Choice A of PLAN-reply.md: the round-6 text with the posted
hardware sentence restored word for word ("We do not have a bare-metal Intel 12th-15th Gen hybrid CPU or a bare-metal
AMD Zen 4/5 CPU in this lab."), because the reply answers that point. Claim 9 of the table above (the nested boot with
two dies of four cores) left the text in rounds 3 to 5 and stays out.

Model record, updated: the restored sentence was written by Gemini 4 Neon (judge JQ-11369, whose prose ran on Gemini 4
Neon after Claude Opus 5.5 declined; the sentence first appears in JQ-11369/comment-11369-judged.md and not in the
lane's draft). Revision of 15 Dec: Claude Fable 5.2.

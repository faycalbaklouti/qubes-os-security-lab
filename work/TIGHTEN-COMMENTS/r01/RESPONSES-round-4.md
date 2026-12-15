# Responses, round 4 (reply), TIGHTEN-COMMENTS-r01

Round 4: RESULT blocking (3 valid critiques: Claude Fable 5.2 "ready after the non-blocking changes", Gemini 4 Neon with
2 blocking points, GPT 6.3 Astra with 1). All accepted. Four rounds are done, so round 5 is the council skill's one
arbiter round, run with --question on the revised text. Revision by Claude Opus 5.5 (ai-gateway route). New fold lines
were read from the logs at 99b92ef5 (fold-greps-4.sh); the issue text was read from thread.md.

| Critic, point | Answer |
|---|---|
| Neon B1, Fable N2 row 3 treats `stock-overhead.log` as an equal stock boot for qube starts and qrexec calls, which the record doesn't do (it uses that boot only for the hypercall minima) | Accepted: "Against the clean stock boot, a dom0 loop of `sched_yield` hypercalls ran 1.2% slower with one thread and 1.4% slower with four (fastest of five runs each). Qube starts took 6.96 to 7.08 s against 6.87 to 6.97 s (three each), and qrexec calls averaged 137.1 ms against 136.4 ms." The timing grep in the fold is back to the clean stock and lock-hardening boots; the hypercall grep keeps the second stock boot, as the record does. |
| Neon B2, GPT B1 (second half), Fable N1 the PKU sentence lost its machine, and "there" pointed at AMD | Accepted: "On the second Xeon with eager FPU forced off, the signal appeared even with PKU enabled (`XCR0=0x2e7`). The issue describes the `CR4.PKE=0` case." (GPT N5's wording for the issue; the issue says "A `CR4.PKE=0` guest can read ...".) RESPONSES-round-3 didn't record the round-3 loss of "the Xeon"; it is back. |
| GPT B1 "I have no AMD CPU" and "I have no hybrid Intel CPU" read as a hardware inventory | Accepted, scoped to these tests as the posted comment had it: "I had no bare-metal AMD Zen 4 or Zen 5 machine for these tests, ..." and "I had no bare-metal Intel 12th to 15th generation hybrid CPU for these tests, ...". |
| Fable N3 "side-channel tests" also covers the cooperating-sender runs, which the Qubes docs call covert channels | Accepted: "In the cross-qube tests, ...". |
| Fable N4, Neon N3 the frequency paragraph doesn't name its test or machine | Accepted: "In the frequency test on the second Xeon, with ...". |
| Fable N5, Neon N2 "The record's frequency table shows ..." makes the page the subject; the logs do carry the clock | Accepted, and RESPONSES-round-3 was wrong that the logs have no clock fields (only the SUMMARY lines lack them): "`performance` held the clock near 4.7 GHz and `desired:35` near 3.45 GHz." The fold now greps `PAY_IDLE_MHZ` and `PAY_BUSY_MHZ`: 4743.20/4740.20, 4691.51/4684.77, 3450.17/3455.97. |
| Fable N6, GPT N2 "told ... from idle"; two tests in one sentence | Accepted: "the observing qube distinguished AVX2 and SHA-512 bursts from idle windows, 20 of 20 each. A cooperating sender passed 64 of 64 bits at 20 bits/s." |
| Fable N7 the Family 6 default is a source reading | Accepted: "As the issue says, Xen 4.19.6 turns eager FPU on by default only on Family 6 Intel CPUs." (the issue: "`should_use_eager_fpu()` returns `false` outside Intel Family 6"). |
| GPT N4 the reference boot for the percentages | Accepted: "Against the clean stock boot, ...". |
| Neon N4 the eleven-word subject in the fold caption | Accepted: "on the clean stock boot (`cleanstock-overhead.log`), four of the five runs were slow and uneven, ...". |
| Neon N2 (second half) "Xen's HDC line" | Accepted: "the HDC line from Xen on the second Xeon". |
| GPT N7 the generic link label | Accepted: "[The measurement record]". |
| Neon N1 show the HDC log line in the visible text | Not applied: the fold shows it, and row 2 stays short. |
| GPT N1, Neon N5 lead with the findings | Not applied, as in round 3: the comment adds measurements to the issue's source notes, so it opens with what was measured, and the results follow in the table. |
| Fable N8 cut the shared-L3 sentence | Not applied, as in round 3: a measured result the posted comment gave (RULES.md). |
| GPT N3, N6, N8; Fable N9; Neon N6 | Kept as they ask. |

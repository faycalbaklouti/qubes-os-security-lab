# Responses, round 3 (reply), TIGHTEN-COMMENTS-r01

Round 3: RESULT blocking (3 valid critiques: GPT 6.3 Astra with 3 blocking points, Claude Fable 5.2 with 1, Gemini 4
Neon "ready after the non-blocking changes"). All accepted. Revision by Claude Opus 5.5 (ai-gateway route); round 4
runs with --author anthropic/claude-opus-5-5. New numbers were read from the logs at 99b92ef5 (fold-greps-3.sh).

| Critic, point | Answer |
|---|---|
| GPT B1, Fable B1 "No effect ... with HDC on and with HDC off" compares two machines: the HDC-on run is from the first Xeon (Host A), the `hdc=no` run from the second (Host B) | Accepted: "With the stock settings on the first Xeon and with `cpufreq=hwp:hdc=no` on the second, a cooperating sender passed 64 of 64 bits at 5 bits/s." The fold caption says which machine each line is from. |
| GPT B2 "I expect the first to cost power and the second speed" is a new prediction | Accepted: "The record's frequency table shows `performance` holding the clock near 4.7 GHz and `desired:35` near 3.45 GHz. I didn't measure power use or workload performance." The clock figures are in the README table (4743/4740 and 4692/4685 MHz, 3450/3456 MHz); the log SUMMARY lines carry no clock fields. |
| GPT B3 "the two settings that stop the clock from following load" | Accepted: "the two settings that cut the measured frequency difference to a few MHz" (delta_mhz -3.01, -6.75, +5.80). |
| Fable N3, Neon N4 the qube-start shift is hidden; the second stock boot is left out of the timing grep | Accepted, with the second stock boot, which changes the picture: "Qube starts took 6.96 to 7.08 s with it, between two stock boots (6.87 to 6.97 s and 7.00 to 7.22 s). Qrexec calls averaged 137.1 ms, against 136.4 and 142.7 ms." The fold grep now includes `stock-overhead.log`. |
| Neon N1, Fable N2 row 3's eleven-word subject | Accepted: "A dom0 loop of `sched_yield` hypercalls ran 1.2% slower with one thread and 1.4% slower with four (fastest of five runs each)." |
| Neon N2, Fable N1, GPT N2 "The two machines are ..." | Accepted: "on two Intel Xeon E-2386G machines (Rocket Lake, 6 P-cores). Both ran `xen-hypervisor-4.19.6-7.fc41` from Qubes OS 4.3.2 with `smt=off` and KSM off in dom0." |
| Fable N4, N5, GPT N4 "three covert, two passive"; "20 of 20 windows"; order | Accepted: "(three with a cooperating sender, two watching only)", "in 20 of 20 windows each", and the watching-only result first. |
| Fable N8 the lock-hardening fold caption | Accepted: split, threads named, "The record doesn't say why." |
| GPT N5 scope the default to Xen 4.19.6 | Accepted. |
| GPT N6 "no better than guessing" | Accepted: "consistent with guessing in these runs". |
| GPT N7 the frequency paragraph repeats row 2 | Accepted: the paragraph opens with the two settings. |
| Neon N3 the fold doesn't show the clock figures | Answered by naming the source in the text ("The record's frequency table shows ..."). |
| GPT N1 lead with the findings | Not applied: the comment adds measurements to the issue's source notes, so the first sentence says which items were measured, and the table with the results follows right after. |
| Fable N6 cut the shared-L3 sentence | Not applied: it is a measured result the posted comment gave, and RULES.md keeps the facts a reader may rely on; it now says "the first Xeon". |
| GPT N3, N8 | Kept as they ask. |

# Responses, round 2 (reply), TIGHTEN-COMMENTS-r01

Round 2: RESULT blocking (3 valid critiques: GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2; 13 blocking points). All
accepted; most say the same thing: the text stated inferences as measured facts. Revision by Claude Opus 5.5 (session
fallback; through the ai-gateway route since 18:38 UTC). Every number below was checked against the record at 99b92ef5,
and the new fold commands were run again on an export of logs/ at that commit (fold-greps-2.sh).

| Critic, point | Answer |
|---|---|
| Neon B1, GPT B6, Fable B3 the disclosure lacks GPT 6.3 Astra and Gemini 4 Neon, who answered in round 2 | Accepted: "text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2"; also "log checks by" for the longer step name (GPT N6). |
| GPT B5, Neon B2 the percentages don't say what they compare; timing means without spread | Accepted: "The fastest of five runs of a dom0 `sched_yield` hypercall loop took 1.2% longer with one thread and 1.4% longer with four. Qrexec calls and qube starts overlapped the stock ranges." The fold now prints the whole timing lines (mean, median, min, max): qrexec 123.52-146.80 ms stock against 124.79-146.89 ms, qube start 6.871-6.965 s against 6.956-7.080 s. |
| Fable B1 the fold states "clock dips" as the cause, which the record doesn't hold | Accepted: "four of the five runs of the clean stock boot (...) were slow and uneven, from 2824.6 to 4296.3 ns. The record has no clock reading for them, so the comparison uses the fastest run of each boot: ...". |
| Neon B3 row 1 leaves "five runs" unexplained and drops the forced-off covert result | Accepted: "no signal in five runs (three covert, two passive)" and "a cooperating sender passed 64 of 64 bits at 20 bits/s". The cost sentence names its workloads: "on qrexec calls or qube starts" (GPT N4). |
| Neon B4, GPT B4 the PKU sentence generalizes to every Xen with PKU on | Accepted: "With eager FPU forced off, the Xeon showed the signal even with PKU enabled (`XCR0=0x2e7`), while the issue text assumed `CR4.PKE=0`." The mechanism stays in the record. "the signal" is the one term for the FPU effect (Fable N3). |
| GPT B1, Neon N2, Fable N2 "As a lower bound" is an inference | Accepted: "The closest test I could run used two P-cores that share the 12 MiB L3 of the Xeon: cooperating processes there passed 64 of 64 bits at 10 and 20 bits/s." No claim about E-cores. |
| GPT B2 "The channel closed only when ..." and "which is chance" claim more than three runs show | Accepted: "With `xenpm set-cpufreq-cppc performance` or a fixed `desired` value, the receiver got 32 to 35 of 64 bits right, no better than guessing." |
| GPT B3, Fable B2, Neon N1 "Both settings use more power" wasn't measured | Accepted: "`performance` held the clock near 4.7 GHz in these runs and `desired:35` near 3.45 GHz, so I expect the first to cost power and the second speed. I measured neither." (README table: 4743 and 4692 MHz, 3450 and 3456 MHz.) |
| Fable N1 row 2 doesn't say the bits came from a cooperating sender | Accepted: "No effect: a cooperating sender passed 64 of 64 bits at 5 bits/s, with HDC on and with HDC off." |
| Fable N4 "dom0 pinned" | Accepted: "I pinned both qubes ...". |
| Fable N5, GPT N1, Neon N4 the first sentence carries too much; "identical" | Accepted: two sentences; "identical" is gone (the dom0 kernels differ). |
| Fable N6 the Family 15 line with `EAGER_FPU` has no sentence | Accepted: "`spec-ctrl=eager-fpu=1` turned it on in the Family 15 boot." |
| Neon N5, GPT N5 "The commands below show ..." repeats the fold summary | Accepted: cut. |
| Neon N6 `HWP's`; the Family grep lacks the vendor | Accepted: the possessive is gone with the clock-dip sentence; the grep now prints "CPU Vendor: AMD, Family 25 (0x19)" and "CPU Vendor: Intel, Family 15 (0xf)". |
| GPT N3 parallel labels in the middle column | Accepted: "AVX use seen by a qube on the same core", "clock changes seen by a qube on another core", "cost". |
| GPT N2 name what each test observed | Done through the rows: row 1 names the covert and passive results, rows 2 and 3 their own. |
| Neon N3 the MHz shifts in row 2 | Not added: the fold prints them (`delta_mhz=359.13`, `388.72`), and the row stays readable. |

# Responses, round 1 (reply), TIGHTEN-COMMENTS-r01

Round 1: RESULT blocking (2 valid critiques: Claude Fable 5.2 and Gemini 4 Carbon, which answered for GPT 6.3 Astra and
Gemini 4 Neon; both of those sessions ended without an answer, so they count as not done). 9 blocking points, all
accepted. Revision by Claude Opus 5.5 (session fallback; same model through the ai-gateway route since 18:38 UTC); round
2 runs with --author anthropic/claude-opus-5-5. Every number below was checked against the record at 99b92ef5; the fold
commands were run again on an export of logs/ at that commit, and their output is pasted verbatim.

| Critic, point | Answer |
|---|---|
| Fable B1, Carbon B3 "Without it" hides that the leak needed eager FPU forced off; "on the same CPU" | Accepted: "On by default on this CPU: no signal in five runs. Forced off with `spec-ctrl=eager-fpu=0`: the observing qube told AVX2 and SHA-512 bursts from idle in 20 of 20 windows. Forcing it off saved no measurable time." and "on the same core" (both qubes shared pCPU 2, README "three-arm results"). The cost line rests on cleanstock (on) against boote-eager-fpu0 (off): qrexec 136.41 against 137.18 ms, boot 6.925 against 6.977 s. |
| Fable B2 the nested boots read as real AMD Family 25 and Intel Family 15 CPUs | Accepted: "In nested KVM boots on an Intel host, with the guest CPUID set to AMD Family 25 or Intel Family 15, the stock command line left it off. I have no AMD CPU, so I didn't measure the signal or its cost there." |
| Fable B3 the lock-hardening fold picks the fastest stock run without a reason | Accepted: the reason from the posted comment is back, with the second stock boot as evidence. The fold sentence: "clock dips under HWP's default settings slowed most runs of the clean stock boot (`cleanstock-overhead.log`). Its fastest run, 2505.2 ns and 615.3 ns, matches the second stock boot (`stock-overhead.log`, 2508.5 ns and 617.7 ns at best). With lock hardening, the fastest run is 2535.9 ns and 623.7 ns." The yield and `Other:` greps now include `stock-overhead.log`. |
| Fable B4 the nested leaf-0x1F and runqueue sentences don't show what they were offered for | Accepted, and the posted comment had the same flaw: Xen's guest CPUID policy stops at basic leaf 0xd, and one Credit2 runqueue per socket is the default, so neither observation says anything about E-core clusters. Both sentences and the topology grep are cut. The paragraph is now "I have no hybrid Intel CPU, so I didn't measure the E-core item. As a lower bound, two P-cores sharing the 12 MiB L3 on the Xeon passed 64 of 64 bits at 10 and 20 bits/s." This corrects our posted comment; SUMMARY.md lists it. |
| Carbon B1 the disclosure names critics that didn't answer and omits Gemini 4 Carbon | Accepted: "text review by Gemini 4 Carbon and Claude Fable 5.2", the two that answered. If other critics answer in round 2, the line is corrected and the round run again. |
| Carbon B2, Fable N (row 2) the frequency row misstates the test | Accepted: "whether load in one qube changes the clock speed a qube on another core measures" (the receiver timed its own loop on pCPU 6 while the sender loaded pCPU 2; README "Item 4"). |
| Carbon B4, Fable N (XCR0) the fold doesn't show `XCR0=0x2e7`; PV lines for PVH qubes; spreads | Accepted: `XCR0=0x[0-9a-f]+` is in the first grep (each forced-off log prints `XCR0=0x2e7`); the support grep now reads the "Support for HVM VMs" lines, which apply to PVH qubes; the row gives the qrexec and boot means instead of claiming they were within the spread. |
| Carbon B5 "In each test" contradicts "For lock hardening I measured only the cost" | Accepted: "In the side-channel tests, ...". |
| Fable N (lead), Carbon N1 light verb; one machine against two hosts; the Xen package | Accepted: "I measured three of the four items on bare metal, on two identical Intel Xeon E-2386G machines (...) with `xen-hypervisor-4.19.6-7.fc41` from Qubes OS 4.3.2 and KSM off in dom0." |
| Fable N (pinning) | Accepted: "dom0 pinned both qubes to one core for the FPU test, and to separate cores for the frequency and L3 tests." (README: "sharing pCPU 2"; "pCPU 2 and pCPU 6"). |
| Carbon N3 why PKU didn't help | Accepted, from the posted comment: "With PKU on, Xen restores only PKRU eagerly and leaves the YMM state of the previous qube in place." |
| Carbon N4 passive "No memory contents or keys were read." | Accepted: "The probes read no memory contents or keys." |
| Carbon N5 "So `spec-ctrl=eager-fpu=1` looks cheap." unscoped | Accepted: the sentence is gone; the row says what was measured on this CPU, and the paragraph says AMD wasn't measured. |
| Carbon N6 the E-core limitation twice | Accepted (see Fable B4). |
| Carbon N2 overall shape | Kept as it asks: one table, short paragraphs, one fold, one record link. |

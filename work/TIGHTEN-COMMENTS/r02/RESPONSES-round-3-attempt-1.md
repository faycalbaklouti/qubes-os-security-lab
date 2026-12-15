# Answers to round 3, attempt 1 (stopped), TIGHTEN-COMMENTS-r02

Attempt 1 of round 3 was stopped by mistake after Gemini 4 Neon (no blocking point) and Claude Fable 5.2 (2 blocking points) answered;
GPT 6.3 Astra was still waiting for a critic slot (council.py allows 16 critics on the host at once). Its answers are in round-3-attempt-1-stopped/. The text was revised on them before the
round ran again. Revision by Claude Opus 5.5 (through the ai-gateway route).

| Critic, point | Answer |
|---|---|
| Fable B1 the traces-244.md label claims more than the page holds (no NXDOMAIN-without-SOA case, no merged build, no main run of the regression cases) | Accepted: "[traces-244.md] has the console and capture output for the table's cases and for the regression runs on #244". |
| Fable B2 the point-3 answer blurs harness and code reading | Accepted: "In a harness with mirage-nat 3.1.0, I checked the port lookup, the translation of a reply on that port to the client holding it, and the refusal of a second flow (...). The rest comes from reading the code." (harness lines 2-5 are NAT calls only). |
| Neon N1, Fable N4 "gives no answer" | Accepted: "When DNS doesn't answer for the name ...". |
| Neon N2 "the trailing `drop` rule" | Accepted: "a trailing `drop` rule". |
| Neon N3, Fable N10 paragraph 6 runs too many topics | Accepted: a new paragraph starts at "I built the image from `60482a73`". |
| Neon N4, Fable N7, N2 subjects, repeated rule-change phrase, "gateway" | Accepted: "With default rules, the client could use DNS, HTTP, UDP and ping on both builds in both setups. With the normal netvm, `dsthost=` rules with DNS answering and a rule change while the firewall ran behaved as on main. With the OpenBSD-like netvm, the rule change also worked on #244." |
| Neon N5 the code-reading sentence's subject | Accepted with Fable B2 ("The rest comes from reading the code."). |
| Fable N1, N3 "its", "another qube", "HTTP and UDP" | Accepted: "That reply carries a `dsthost=` name and the address for it. The name may come from the rules of another client."; "HTTP and UDP echo". |
| Fable N5 the test silenced DNS | Accepted: "For point 2 I made the test DNS server stop answering, ...". |
| Fable N6 "all" from three probes; "The rule" | Accepted: "The rule in my test has no `proto=`, so on the normal netvm #244 also dropped HTTP and UDP echo to 198.51.100.7." |
| Fable N8 W12 over-applied | Accepted: "a client's flow", "a client's DNS flow". |
| Fable N9 two propositions in the collision sentence | Accepted: split. |
| Fable N11 the merge conflict was dropped | Accepted: "(only `qubes-firewall.sha256` conflicts)" (README.md). |
| Fable N12-N15 | Kept as they ask. |

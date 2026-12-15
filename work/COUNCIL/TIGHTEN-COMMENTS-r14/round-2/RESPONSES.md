# Responses, round 2 (reply), TIGHTEN-COMMENTS-r14

Round 2: RESULT blocking (2 valid critiques: GPT 6.3 Astra and Gemini 4 Neon, "ready after the non-blocking changes";
Claude Fable 5.2 and the spare Gemini 4 Carbon returned nothing, so they count as not done). 2 blocking points from
GPT, both accepted. Revision by Claude Opus 5.5 (session fallback; same model through the ai-gateway route since 18:38 UTC); round 3 runs with --author anthropic/claude-opus-5-5.

| Critic, point | Answer |
|---|---|
| GPT B1 the capture sentence needs a mode: with `--pass=true`, main forwarded only one spoofed query (original.md line 169) and #14 forwarded the listed `tracker.example.com` (line 374) | Accepted and checked: "In deny mode, the netvm captured the blocked name and both spoofed queries from main, and none of them from #14." (lines 64-67 and 276-279). The rows now carry their mode ("deny mode:", "`--pass=true`:", "both modes:"), and main's cell in the spoofed row uses the record's wording, "processed (`10.137.0.250 does not exist as a client` when the replies came back)", which holds in both modes (lines 141-142, 249). |
| GPT B2 the disclosure names critics that didn't answer | Accepted. Answered so far: GPT 6.3 Astra (rounds 1-2), Gemini 4 Carbon (round 1), Gemini 4 Neon (round 2); Claude Fable 5.2 never did. The line now reads "text review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon"; if another critic answers in round 3, the line is corrected and the round run again. |
| GPT N2, Neon N3 the lead joins two results; "the client's interface" | Accepted: "When the client reuses a UDP source port for a blocked name, dnshole now answers with `127.0.0.1`. It also drops packets with a spoofed source address at the client interface." |
| GPT N3, Neon N4 the hashes twice | Accepted: the run sentence names "main and this branch"; the hashes stay in the table header. |
| GPT N4 "same with `--pass=true`" | Accepted: "`--pass=true`: listed ...". |
| GPT N5, Neon N5 "Everything else matched" | Accepted: "The other checks gave the same results on both builds, in both modes: ...". |
| Neon N2 "[README.md]" reads like palainp's README | Accepted: "[The test record]". |
| Neon N1 row 2 has no capture sentence | Not added: the table gives the result, and the deny-mode capture is the one the original question was about. |
| GPT N6 "net qube" | Not applied: the posted comment and the Mirage projects say netvm. |
| GPT N1 | Kept as it asks. |

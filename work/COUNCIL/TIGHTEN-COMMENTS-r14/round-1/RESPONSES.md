# Responses, round 1 (reply), TIGHTEN-COMMENTS-r14

Round 1: RESULT blocking (2 valid critiques: GPT 6.3 Astra, and Gemini 4 Carbon, which answered for Gemini 4 Neon and
Claude Fable 5.2; Neon's and Fable's sessions ended without an answer, so they count as not done). 5 blocking points,
all accepted. Revision by Claude Opus 5.5 (session fallback); round 2 runs with --author anthropic/claude-opus-5-5.
Checked on 14 Dec from the lab host: #13 (ours) was closed by faycalbaklouti at 2026-12-13T16:56:04Z; #14 is open on
db3cdc8d, the tested head, and has no comment after ours.

| Critic, point | Answer |
|---|---|
| GPT B1 "only the two queries ... reach it" claims more than the excerpt; "it" is unclear | Accepted: the capture blocks are replaced by the record's own result table and one scoped sentence: "The netvm captured the blocked name and both spoofed queries from main, and none of them from #14." (README.md, "What left dnshole"). |
| GPT B2 the passive hides which component acts | Accepted: "dnshole now answers a blocked name sent from a reused source port with `127.0.0.1`, and it drops packets with a spoofed source address at the client's interface." |
| Carbon B1 the disclosure omits Gemini 4 Carbon | Accepted: "text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2". |
| Carbon B2 the record page doesn't hold the commands, raw logs and captures | Accepted: "[README.md] has the versions and each result, and says where the commands, raw logs and packet captures are." |
| Carbon B3 "the two queries" without a referent, cut capture lines, the deny-mode result on main missing | Accepted: no capture excerpt in the text; the three-row table (from README.md) gives each probe's result on both builds, including the deny-mode result on main ("blocked name answered by the netvm"). |
| GPT N4 "its real address" for an offline resolver's answer | Accepted: "answered by the netvm". |
| GPT N5, Carbon N6 "are dropped on both" | Accepted: "Both builds dropped non-DNS UDP and TCP to the resolver address, and #14 now logs these drops." |
| GPT N6, Carbon N7 heavy subject, "the head" | Accepted: "I built the image from `db3cdc8d` with the project's Dockerfile. Its hash matches the `qubes-dnshole.sha256` in this PR." |
| Carbon N5 mixed tenses | Accepted: past tense for what ran ("answered", "captured", "dropped"), present for #14's behaviour. |
| GPT N2, Carbon N3 "net qube" instead of netvm; split the run sentence | Not applied: the posted comment and the Mirage projects say netvm; the run sentence now introduces the table. |
| GPT N3 introduce the excerpts | No excerpts left. |
| GPT N1, N7; Carbon N1, N2, N4 | Kept as they ask. |

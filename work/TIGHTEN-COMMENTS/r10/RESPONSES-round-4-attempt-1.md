# Answers to round 4, attempt 1 (stopped), TIGHTEN-COMMENTS-r10

Attempt 1 of round 4 was stopped by mistake after GPT 6.3 Astra answered (no blocking point); Gemini 4 Neon and Claude Fable 5.2 were
still waiting for a critic slot (council.py allows 16 critics on the host at once). Its answer is in round-4-attempt-1-stopped/. The text was revised on it before the round ran again. Revision by
Claude Opus 5.5 (through the ai-gateway route).

| Critic, point | Answer |
|---|---|
| GPT N1 "the DNS query each rule allowed" leaves the destination open (the UDP capture shows queries to both Qubes DNS addresses) | Accepted: "On both images, the netvm answered the query to 10.139.1.1 over the protocol each rule allowed." |
| GPT N2 "Everything else I ran" is wider than the list; the client's own root queries also differed | Accepted: "The regression checks gave the same results on both images:". |
| GPT N3 "so did" makes the reader recover the comparison | Accepted: "With the normal netvm and DNS answering, rules with host names gave the same results as on main too." |
| GPT N4-N7 | Kept as they ask. |

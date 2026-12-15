# Responses, round 3 (reply), TIGHTEN-COMMENTS-r02

Round 3: RESULT blocking (3 valid critiques: Gemini 4 Neon and Claude Fable 5.2 "ready after the non-blocking
changes", GPT 6.3 Astra with 1 blocking point). Accepted. Revision by Claude Opus 5.5 (ai-gateway route); round 4, the
last regular round, runs with --author anthropic/claude-opus-5-5. The answers to the stopped first attempt of this round
are in RESPONSES-round-3-attempt-1.md.

| Critic, point | Answer |
|---|---|
| GPT B1 "That reply carries a `dsthost=` name and the address for it": a late reply can be a negative answer without an address, and the harness showed the translation, not a live reply | Accepted: "That reply can show the client a `dsthost=` name and, when the name resolves, the address." |
| Fable (disclosure) seven visible sentences are Fable's replacement lines word for word | Accepted: "text by Claude Opus 5.5 and Claude Fable 5.2"; PLAN.md's model record says so. |
| Neon N1, Fable N1, GPT N5 the thirteen-word subject in the regression sentence | Accepted: "With the normal netvm, #244 behaved like main for `dsthost=` rules with DNS answering and for a rule change while the firewall ran." |
| Neon N2, N3, N5 tenses | Accepted: "had no `proto=`"; "In my test, the drop rule then blocked ..."; "after the lookup has released the port". |
| Neon N4 "its" for two antecedents | Accepted: "because the DNS ID of that reply matches no pending query". |
| Fable N2 "the #239 cases I ran" reads as every case above | Accepted: "the #239 cases I reran on it". |
| Fable N3, GPT N6 "README" names two pages; the 244.md pointer after the merge sentence | Accepted: "the setup from this repository's README", and the links are labelled by content: "[The results page] compares main and #244 case by case, and [the traces] have ... [The setup page] describes the setup, the builds and the merge." |
| Fable N4 "that traffic" | Accepted: "blocks what that accept rule would allow". |
| Fable N5, GPT N7 "reply tuple" before it is explained; the claim reads wider than this collision | Accepted: "This collision can't send one client's DNS reply to another client, because mirage-nat refuses to give two flows to the same resolver the same external port." (harness line 5) |
| Fable N6 the mechanism paragraph | Accepted: a new paragraph at "During its own lookup, ...". |
| Fable N7, GPT N8 three action nouns in the harness sentence | Accepted: "the port check passed for a port that a client flow already held, and NAT sent a reply on that port to that client. mirage-nat also refused a second flow with the same reply tuple" (harness lines 2, 4 and 5). |
| Fable N8 "Ignoring the rule relies ..." | Accepted: "This relies on ...". |
| GPT N9 "'very low probability' fits" | Accepted: "So I agree the probability is very low." |
| GPT N1 move the point-3 answer up | Not applied: the posted comment answers the test request first, as palainp asked it first; moving a whole section in the last regular round would need its own check. |
| GPT N2-N4 | Kept as they ask. |

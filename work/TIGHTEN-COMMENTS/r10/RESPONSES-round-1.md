# Responses, round 1 (reply), TIGHTEN-COMMENTS-r10

Round 1: 3 valid critiques (GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2), 6 blocking points. Revision by Claude
Opus 5.5 (session fallback); round 2 runs with --author anthropic/claude-opus-5-5. Two sentences use Claude Fable 5.2's
wording ("the firewall now forwards only DNS ..." and the build sentence), so the disclosure now says "text by Claude
Opus 5.5 and Claude Fable 5.2". Checked on 14 Dec from the lab host: #242 (ours) was closed by faycalbaklouti at
2026-12-13T16:56:01Z, #243 is open on 9a2b99ed and #244 on 60482a73, the tested heads.

| Critic, point | Answer |
|---|---|
| GPT B1, Gemini B1, Fable B1 the merge sentence claims every case ran on the merged build | Accepted; the posted comment overclaimed the same way, and the rewrite corrects it to what README.md "Both PRs together on current main" shows: "On a local merge of main, #243 and #244, both rules still forwarded only DNS." (A-238udp-comb, AT-238tcp-comb) and "The merged build also handled default rules, a rule change and rules with host names as main does." (C-normal-comb with reload, B-dnsup-comb, E-dnsup-comb). The #244 cases are left out on purpose: they differ from main by design. |
| Gemini B2 the table's "the UDP probes" includes the DNS probe; comma splices | Accepted: the table is the posted four-row table again (a row for the DNS probe, a row for the other three probes, "answered", "forwarded", "dropped"), with the commit hashes in the header. |
| Gemini B3 heavy subjects | Accepted: "the firewall now forwards only DNS to the Qubes DNS addresses on port 53"; "Everything else gave the same results on both images: ..." (short subject, list after the colon); "I built the image from the PR head with the project's Dockerfile. Its hash matches the `qubes-firewall.sha256` in this PR." |
| GPT B2 say that point 2 of #238 wasn't tested | Not added. palainp's own opening text leaves point 2 out ("Since this change could alter the user experience, it probably justifies a separate PR."), and the first sentence answers his question for point 1 only, so the sentence would repeat the PR. RULES.md also bars statements the posted comment doesn't make. The plan answer in PLAN-shared.md (GPT N3), which said this text would mention point 2, was wrong for r10 and is corrected here. Fable N7 says the same. |
| Gemini N1 each rule forwarded only its own protocol on main | Accepted: "Current main still forwards UDP to any address and port. With `proto=tcp`, the result is the same for TCP." |
| Gemini N3 tense | Accepted: past tense for the run ("I ran", "had no uplink and recorded"). |
| Gemini N4, GPT N5 four topics in one paragraph, #242 | #242 moved to the first sentence, where it answers palainp's "This PR should supersed #242". The merge stays after the conflict sentence it depends on. |
| Gemini N5, GPT N6, Fable N6 link labels and what each page holds | Accepted: "[243.md] has the result of each case, and [README.md] has the setup, the builds, the merged build and the raw logs." |
| Fable N2 "DNS without `proto=`" names no rule | Accepted in words, because the style checker (W11) flagged five identifiers in one sentence: "a DNS rule without a protocol", "port and ICMP rules", "rules with host names". The cases are on 243.md. |
| Fable N4 "Both builds ran" | Accepted: "I ran both images". |
| GPT N3 "net qube" instead of netvm | Not changed: the posted comment and the Mirage firewall project say netvm. |
| Fable N8 thin evidence for palainp's preference | Recorded in the lane notes; no change to the text. |
| GPT N7, Fable N9-N11 | Kept as they ask. |

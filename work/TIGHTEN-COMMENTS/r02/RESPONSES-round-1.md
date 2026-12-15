# Responses, round 1 (reply), TIGHTEN-COMMENTS-r02

Round 1: RESULT blocking (3 valid critiques: GPT 6.3 Astra, Gemini 4 Neon, and Gemini 4 Carbon, which answered for
Claude Fable 5.2; Fable's session ended on a provider timeout, so it counts as not done). 13 blocking points, all
accepted. The round-1 text cut facts the answer to palainp's question needs; the revision puts them back in shorter
sentences. Revision by Claude Opus 5.5 (session fallback); round 2 runs with --author anthropic/claude-opus-5-5.
Every fact below was checked against 244.md, README.md and question-239-point3.md at 66c4a7f1.

| Critic, point | Answer |
|---|---|
| GPT B1, Gemini B4, Carbon B2 the probes are named by host, but the client probed IP addresses; with DNS silent that reads as impossible | Accepted: the probe column says "TCP to 198.51.100.66:80" and "HTTP and UDP echo to 198.51.100.7", and the setup paragraph, now before the table, gives the mapping ("`evil.example` was 198.51.100.66, `good.example` 198.51.100.7"). The main cells say "SYNs left the firewall", as 244.md does. |
| GPT B2 "Without one, ocaml-dns returns `Msg`" broadens the NXDOMAIN-only observation | Accepted: "For an NXDOMAIN without one, ocaml-dns returns `` `Msg ``". |
| Gemini B1, Carbon B4 the NXDOMAIN sentence follows the `accept dsthost=` sentence, so "the rule" reads as that one; "makes the rule ignored" | Accepted: its own paragraph, "With a `drop dsthost=` rule for a name that doesn't exist (NXDOMAIN) or has no A record, #244 ignores the rule and traffic passes." (244.md tested drop rules). |
| Carbon B4 "blocks the qube's other traffic, because it has no `proto=`" misstates why | Accepted: "While DNS doesn't answer, #244 treats the unresolved rule as matching any destination, which is the 'as a precaution' behaviour you described. Since the rule has no `proto=`, it then dropped all of the qube's traffic, including HTTP and UDP echo to 198.51.100.7." |
| GPT B3, Gemini B3, Carbon B3 the point-3 answer lost whose reply, why it can't cross clients, what leaks, the port being held, and the order | Accepted: the answer is back in the posted order, shorter: why no reply crosses clients (mirage-nat refuses a second flow with the same reply tuple); the check of the outgoing tuple against the stored reply tuple; the reply swallowed during the lookup; the port released on an answer or the 5 s timeout; the late answer going to the client holding the port, with a `dsthost=` name, possibly from another qube's rules, and its address. |
| GPT B4 the harness checked NAT behaviour, not timing or probability | Accepted: "I checked the port check, the late reply and the refusal against mirage-nat 3.1.0 in a harness (...). I didn't try the collision on a live firewall." The timing sentence now says "a reply that arrives after the lookup released the port". |
| GPT B5, Gemini B2 the merge ran a subset; "the head" after the merge sentence points at the merge | Accepted: "On a local merge of main, #243 and #244, the #239 cases I ran gave the same results as #244." The build sentence names the commit and comes first: "I built the image from `60482a73` ...". |
| Carbon B1 the disclosure names Gemini 4 Neon but not Gemini 4 Carbon, which answered | Accepted: "text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2" (Fable is the third critic council.py asks; if it doesn't answer in round 2, the line is corrected and the round run again). |
| Gemini N7 the disclosure omits the code reading behind point 3 | Accepted: "tests, code reading, harness and text by Claude Opus 5.5". |
| Gemini N1, GPT N1 the lead chains both points | Accepted: one sentence per point, active voice. |
| Gemini N2, Carbon N4 "work" beside "dropped" | Accepted: "allowed". |
| Gemini N3, GPT N3 heavy subject, tenses, IPs in the setup | Accepted: "A Fedora qube at 10.137.0.11 stood in for the OpenBSD HVM, with the firewall as its netvm." Past tense for the run. The `kernelopts` line stays: it is palainp's README setup, so he sees exactly what ran. |
| Gemini N4, Carbon N3 "the qube's" / "That depends" | Rewritten in the precaution and NXDOMAIN paragraphs; "Ignoring the rule relies on ...". |
| Gemini N5, GPT N9 link labels; README.md doesn't hold the raw logs | Accepted: "[244.md] has the result of each case. [README.md] describes the setup, the builds and the merge, and says where the raw logs are." |
| Gemini N6, GPT N7 "takes the reply" | Accepted: "every reply on that port goes to the firewall's resolver. `My_dns.read` drops the reply meant for the client, because its DNS ID matches no pending query". The style checker (W11) asked for fewer identifiers, so the tuples are in words: "the outgoing tuple, from the firewall to the resolver" and "the reply tuple, from the resolver to the firewall". |
| Gemini N7 (second part), GPT N8 "'Very low probability' fits" as a bare verdict; the port count | Kept "So 'very low probability' fits", the posted wording, which answers his "Right?"; added "against about 64,500 ports" from question-239-point3.md, which is why 625 entries make a collision rare. |
| GPT N2 the main failure differs between the two DNS-silent setups | Accepted in row 3: "SYNs left the firewall (on the normal netvm after each 5 s lookup timeout)". |
| GPT N5 default rules result implicit | Accepted: "With default rules, the client's DNS, HTTP, UDP and ping worked on both builds in both setups. With the normal netvm, so did `dsthost=` rules with DNS answering and a rule change while the firewall ran." |
| GPT N4 cut "That is the 'as a precaution' behaviour you described" | Not applied: it ties the result to palainp's own design sentence in the PR, which is what he needs to check. |
| GPT N6, N10, N11; Carbon N5 | Kept as they ask: one table of three rows, the five-line harness fold, no trace folds. |

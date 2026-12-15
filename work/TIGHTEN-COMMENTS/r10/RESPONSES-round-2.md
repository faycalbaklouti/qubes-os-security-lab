# Responses, round 2 (reply), TIGHTEN-COMMENTS-r10

Round 2: RESULT blocking (GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2; 5 blocking points from GPT and Gemini,
Fable "ready after the non-blocking changes"). All blocking points accepted. Revision by Claude Opus 5.5 (session
fallback); round 3 runs with --author anthropic/claude-opus-5-5. Two sentences use Fable's suggested wording (the
netvm sentence, which is also the posted one, and "#243 conflicts with main"), so the disclosure keeps "text by Claude
Opus 5.5 and Claude Fable 5.2".

| Critic, point | Answer |
|---|---|
| GPT B1, Gemini B1 "rules with host names as main does" on the merge is wrong: with #244 they differ when DNS doesn't answer or behind the OpenBSD-like netvm | Accepted: "It also matched main with default rules, a rule change, and host name rules while DNS answered." (C-normal-comb with reload, B-dnsup-comb, E-dnsup-comb in README.md). |
| GPT B2 four data rows where D1.3 allows three | Accepted, and it also settles Gemini's round-1 point: the table keeps only the other probes, two rows, column "Other probes". The DNS control is one sentence: "DNS to 10.139.1.1 was answered on both images". Fable would have kept four rows; the rule and the clearer cells decide. |
| Gemini B2, GPT N6, Fable N1 README.md doesn't hold the raw logs | Accepted: "[README.md] describes the setup, the builds and the merge, and says where the raw logs are." |
| Gemini B3, Fable N2 "both rules" two paragraphs away; rules don't forward | Accepted: "I also merged main, #243 and #244 locally. With both `specialtarget=dns` rules, the merged firewall still forwarded only DNS." |
| Gemini N1 under the UDP rule, TCP DNS was dropped too | Accepted: "forwards only DNS over UDP"; "With `proto=tcp`, it forwards only DNS over TCP." |
| Gemini N2, GPT N4, Fable N5 "Everything else" is wider than the list | Accepted: "Everything else I ran ..."; the paragraph now opens with it, as Fable suggests. |
| Gemini N3 "images" against "builds" | "images" for the two tested images, "the merged firewall" for the merge, "builds" only for the build steps in README.md. |
| GPT N1 "it" after three references in sentence 1 | Accepted: two sentences; "I closed #242 in favour of this PR." |
| GPT N2 "Current main still forwards UDP to any address and port" claims more than the probes | Accepted: "current main still forwards the other probes:" before the table. |
| Fable N3 three names for #243 | Accepted in the conflict sentence ("#243 conflicts with main"); "the PR head" and "this PR" stay where they read naturally. |
| Fable N4 who answered | Accepted: the netvm sentence from the posted comment is back. |
| GPT N3, N5, N7; Fable N6-N10 | Kept as they ask. |

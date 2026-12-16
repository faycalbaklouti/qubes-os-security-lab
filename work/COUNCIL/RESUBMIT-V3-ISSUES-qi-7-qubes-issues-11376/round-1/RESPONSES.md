# Responses to round 1 (plan), RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11376 (claude-opus-5-5, 16 Dec 2026)

Critic: GPT 6.3 Astra (2 blocking). Choice: B, as the critic chose.

## Blocking
- "keeps forwarding DNS packets ... to the old DNS server": fixed by naming the evidence for each part. The 15 Dec step run shows the existing conntrack entry still pointing to 192.0.2.53 after both changes (rule and entry lines). The packets reaching the old server are shown on the fix PR's published record: with stand-in servers at both addresses, stock 4.3.48 logged 21 queries at the old server after the switch and 20 in drop mode (proofs/QubesOS__qubes-core-agent-linux__711/README.md at 45bb8ffe, table rows B and C). FACTS now attributes each claim to its run, and the body says the entry "still points to" the old server for the step run.
- "tracked (offloaded) connections": fixed. The text says "existing conntrack entries"; [OFFLOAD] appears only inside the quoted trace line.

## Non-blocking
- Symptom apart from cause, socket reuse explicit, script and permalink under Additional information: accepted.
- Release entry: accepted, "R4.3, qubes-core-agent-networking 4.3.48".
- Starting state, which qube runs each command, socket held open across both changes: accepted; all steps run in dom0 through qvm-run with the target qube named, step 3 runs in the background across steps 4 and 5.
- No output printed twice: accepted; Actual states the difference in words, the fold holds the rule and conntrack lines once.
- Repository-qualified PR link, permanent source link, direct link to the published 15 Dec run: accepted (PROOF_URL is replaced by the permalink at publication; no internal terms in the text).
- Size comparison as a criterion: accepted; C is rejected because its stale numbers and repeated explanations obscure the result.
- Title without script prefix, keep [bug:mid]: accepted.
- Disclosure last, models on the proof page: accepted.
- Unlinked maintainer quotes: the quotes come from the standing instructions (AGENTS.md 7d and 7c); they are labelled as such in PLAN.md. The example issues are linked.

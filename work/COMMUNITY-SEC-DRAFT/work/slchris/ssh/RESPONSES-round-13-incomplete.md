# Responses to council round 13 (incomplete): EXP-U52-ver-qubes-air-sshproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: incomplete (1 valid critique, 0 blocking points). openai/gpt-6.3-astra: ready after the non-blocking changes. ai-gateway/gemini/gemini-4-neon returned an empty answer, and ai-gateway/gemini/gemini-4-carbon stopped after its opening line; neither gave a verdict. Both routes answered a test request at about 14:35 UTC. The round doesn't count, and round 13 runs again on the revised text. The text this round saw is kept as `issue-round-13-incomplete.md`.

## openai/gpt-6.3-astra

1. W7/T3, "the RemoteVM policy there has no such rule": the reader has to infer which rule is meant. Fixed: "... and the RemoteVM policy there has no rule for the relay." That is the point of the critic's wording from `ssh.md`. I kept the first half of the sentence, so that it doesn't name qubes-salt-config twice. Line 10 of `policy.sls` says "no relay name appears in these rules".
2. S6/T3, "The test ran three times." Deleted, as the critic proposed. The next sentences name runs 1, 2 and 3, and the three folds are titled by run.
3. T2/T7, moving "The offline check tagged both RemoteVMs `remote-zone`. The live test tagged only the first." after the description of the second RemoteVM. Declined. The two sentences compare the offline check with the live test, and the text introduces the offline check only in that paragraph ("On the shipped file, the policy parser of qrexec 4.3.15 allows both direct calls."). Moved earlier, "The offline check" would refer to a check the reader hasn't met yet.
4. Title, priority and opening, and the S2 prompt on "Its header". Kept; I agree that the detector misreads that subject.
5. Format and evidence. Kept.
6. Cause and proposed resolution. Kept.
7. References and disclosure. Kept; POSTING.md items 1, 2 and 7.
8. "The repository-specific precedents in `PLAN.md` could not be independently retrieved." They are public, and I checked them at about 14:42 UTC with the anonymous API. qubes-air issues #2 to #5 are outside reports by another user (author association NONE), with titles that start "Security:". PR #90 of qubes-air and PR #3 of qubes-salt-config are the owner's paired PRs. No text change.

Choice (two linked issues, the SSH issue asking whether the transport stays): kept.

## Checks

`style-check.txt`: 0 failures, 2 warnings (the title prefix and the `Models used:` line). The one INFO prompt is the misread subject on line 1. Proof page and index unchanged from round 13.

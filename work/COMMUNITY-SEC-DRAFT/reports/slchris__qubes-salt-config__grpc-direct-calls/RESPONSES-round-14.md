# Responses to council round 14: EXP-U52-ver-qubes-salt-config-grpcproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (3 valid critiques, 0 blocking points). ai-gateway/gemini/gemini-4-neon and ai-gateway/gemini/gemini-4-carbon: ready; openai/gpt-6.3-astra: ready after the non-blocking changes. This is the rerun of round 14. The first run, `round-14-incomplete`, had only the two Gemini critiques.

This round is final. The issue, `grpc.md` and the shared index stay byte-identical to what this round reviewed. I checked every point for a claim wider than its evidence, or a claim the linked lines don't show, and found none. Each point is answered below.

## openai/gpt-6.3-astra

1. W1/T7, "I expected dom0 to refuse a call that names the relay itself" could read as a rule against every call to the relay. Declined. The same sentence limits the expectation: "so that Exec reaches an agent only through the RemoteVM". The command just above it is the call meant, a direct call to the gRPC transport service.
2. W1/S6, "The live run used qubes-core-qrexec 4.3.15 and the `relay-call` and agent of release v0.2.3." ai-gateway/gemini/gemini-4-neon (in both runs of round 14) and ai-gateway/gemini/gemini-4-carbon raised the same sentence, all three as optional. Declined as wording. The release isn't named with its project until the next sentence, but the maintainer owns both repositories. `relay-call` is the qubes-air program whose hash qubes-salt-config pins. The proof index lists both programs with the release and checks them against it (`checks/release-binaries.txt`).
3. Channel, repository and structure. Kept.
4. Title, opening and affected configurations. Kept.
5. Evidence placement. Kept.
6. Cause and scope. Kept; the critic confirms that naming section B of `grpc-policy.sls` resolves the round-13 ambiguity.
7. Disclosure and publication. Kept; POSTING.md item 1.

Choice (1A to 4A): kept.

## ai-gateway/gemini/gemini-4-neon

1. W1/T5, the same sentence as Astra point 2. Declined, as there; the critic adds "no edit is required before posting".
2. W12/S2, "section B's allow rules". Kept, as the critic suggests (round 14 incomplete, ai-gateway/gemini/gemini-4-carbon point 1).
3. The comments on lines 12 and 157-159 stay unmentioned in the proposal. Kept, as the critic suggests: the issue proposes only lines 160-162, and the comments go with the PR if the maintainer wants one.

Verdict "ready"; choice kept.

## ai-gateway/gemini/gemini-4-carbon

1. W1, "release v0.2.3" before qubes-air is named. Declined, see Astra point 2.
2. T2, the UnlockData and RekeyData sentence. Declined, as in rounds 11 to 14 (incomplete): it opens with its condition, "With the direct allow rules in place".
3. The round-13 fix and the remaining D0 checks. No change, as the critic finds.
4. Channel, split and shape. No change.
5. Title, tag, grounds, scope and omitted claims. No change.
6. Verification, reproducer, citations, folds, proof link and trailer. No change; POSTING.md item 1.
7. Fix scope and issue-first. No change.

Verdict "ready"; choice kept.

## Checks

`style-check.txt`: 0 failures, 1 warning (the `Models used:` line). Proof page `grpc.md`: 0 failures, 1 warning (the `Models used:` line). Shared index: 0 failures, 2 warnings (line 36 and the `Models used:` line).

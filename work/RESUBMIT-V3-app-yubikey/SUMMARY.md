# RESUBMIT-V3-app-yubikey: SUMMARY

Lane model: Claude Opus 5.5 (`claude-opus-5-5`) for every assistant message, 200+ in the transcript, with no refusal fallback (/srv/lanes/RESUBMIT-V3-app-yubikey/out.jsonl on aws2). Fable was unavailable at start (lane `family.note`).
skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-16T05:55Z. guide read: qubes-app-yubikey 2026-12-16T05:55Z.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-app-yubikey#25](https://github.com/QubesOS/qubes-app-yubikey/pull/25) `[bug:mid]` | keep the code, new body (pr-keep) | 1 fix commit, unchanged (`429312e`, tree `3e48ad9f`). The repository has no unit tests or fixtures, so there is no test commit to split. | 1 file, +4 / +4 (unchanged) | shellcheck 0.9.0 clean on base and head (CI's only check). End-to-end run of 12 Dec on real Qubes OS 4.3.2 hardware reused: the proof's patch builds the same tree `3e48ad9f` | [tracker proof c8e93807](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c8e9380799b9b9636e563e3f0e7e6114e2964d9e/proofs/QubesOS__qubes-app-yubikey__empty-key-login/README.md) (already published, unchanged) | `JUDGE-QUEUE/items/RESUBMIT-V3-app-yubikey-PR-25.json` (pr-keep) |

## PR #25

- No duplicate. docs/submissions.md lists only #25 itself for this repository from us. #23 (user report) and marmarek's #24 deal with a different problem, the renamed password file. The PR has 0 comments and 0 reviews (snapshot 16 Dec 05:11Z), so there is no reply.
- Decision (PR-25/DECISION.md): keep. Claude Opus 5.5 wrote the code (DEEP-ATTRIB: session K1a-sub ses_d95900172ffeSdqiebyM0cr8uA, transcript evidence). The owner is `bin/yk-auth`, one guard after each path computes its expected value. Guard duplication: 0 on base, 2 on head, and they check different values. Upstream main is still `da8f9e3`.
- Council, code item `RESUBMIT-V3-app-yubikey-PR-25`:
  - Round 1, plan (GPT 6.3 Astra): 5 blocking points, all answered. The `alternate_response` point was rejected with evidence: same key, same openssl call, so both values are empty or neither is. The other four were accepted for the text and the reasoning: NitroKey3 wording, separate before and after folds with the regression rows, kind reasoning (the missing ground is the precondition), and the disclosure.
  - Round 2, shape on tree `3e48ad9fe616c628a8219cf43c0a499038790912`: ship, 0 blocking. Its "drop the comment at line 90" point was rejected: the comment is accurate, and dropping it would mean re-signing and force-pushing for a comment.
- Council, body item `RESUBMIT-V3-app-yubikey-PR-25-body`: round 1 cut and reader clean, round 2 cut and reader clean (both GPT 6.3 Astra). After the round-2 cut, four recorded changes: the limitation sentence restored, the word "real" restored, the opening condition moved after the main clause, and two testing sentences joined to keep the fold at five sentences. Each is one line in round-2/RESPONSES.md.
- Kind stays `[bug:mid]`, the same as SEC-KIND-SWEEP-20261214 (GPT 6.3 Astra / Gemini 4 Neon) and SEC-KIND-XFAM (Claude Opus 5.5). The fail open needs an unfinished or mistyped key file that nothing outside dom0 can write, and a set login password still applies.

## Style-check WARNs

- body.md (`--kind pr-body`): 0 failures, 0 warnings (logs/style-pr-body.txt).
- Branch (`--kind shape`): 0 failures, 0 warnings (logs/style-shape.txt).
- Commit message (`--kind commit-msg`): 1 WARN, `prefix`: 12% of subjects here use a prefix. Kept. The maintainer's own subjects use `rpm:` and `ci:`, and the commit is already signed, so rewording would need a force push for no reader gain.

## Model record

| Step | Model |
|---|---|
| Finding | unknown (RESUBMIT-ATTRIB: no lane or queue record names the finder) |
| Verification, 12 Dec end-to-end run | Claude Fable 5.2 per RESUBMIT-ATTRIB (the review field of tracker advisory 41-MEDIUM, document evidence). The run itself was done by the K1a lane (qube names `e2e-k1a-*` in run.log), whose model RESUBMIT-ATTRIB doesn't record separately. This lane re-checked the unchanged tree and shellcheck (Claude Opus 5.5) |
| Patch, 12 Dec | Claude Opus 5.5 (K1a-sub, DEEP-ATTRIB transcript); kept unchanged |
| Earlier reviews | unknown (RESUBMIT-ATTRIB: no pre-posting review recorded) |
| Kind judgement | SEC-KIND-SWEEP-20261214 (GPT 6.3 Astra with Gemini 4 Neon fallback), SEC-KIND-XFAM (Claude Opus 5.5): stays bug:mid; re-checked here by Claude Opus 5.5 with the plan critic (GPT 6.3 Astra) |
| Decision, owner note, PLAN, FACTS, RESPONSES, shellcheck and style checks, tree comparison | Claude Opus 5.5 (this lane) |
| Plan, shape and prose critiques | GPT 6.3 Astra (council rounds) |
| PR body | Claude Opus 5.5 through prose_writer.py (clean context, MODEL.txt `claude-opus-5-5`), cuts by GPT 6.3 Astra, the recorded changes after the cut by this lane (Claude Opus 5.5) |

## Follow-ups (not done here)

- None for this PR. The proof README names the tested commit `f4dd1e1`, while the PR head is `429312e`: they have the same tree (checked here), so nothing needs correcting.

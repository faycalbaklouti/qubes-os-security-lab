# Responses to round 2, RESUBMIT-ISSUES-qi-4-11374 (QubesOS/qubes-issues#11374)

Answers and the round-3 text by Claude Opus 5.5 (15 Dec). Valid critiques: GPT 6.3 Astra, Gemini 4 Neon. Gemini 4 Carbon timed out and isn't counted or named.

## Blocking points

GPT 6.3 Astra:
1. "the calls raise no error" claimed both calls; the run stops at the first failed assertion. Fixed. Actual now says the test fails at its first unknown option, where `admin.vm.feature.CheckWithTemplate` raises no error for `test-feature+unknown` (run.log, the loop over both methods and the four bad arguments; the first failure ends the test). The summary still names both calls, because both share the parser (SOURCES.md).
2. "I ran the steps in a Fedora 41 container" was wrong for the git commands. Fixed: "I ran `./run-tests` in a Fedora 41 container with the test dependencies installed" (README.md says the git commands ran on the host).
3. "only on `main`" while `main-staging` and `master` also contain the commit. Fixed: "The bug is in the development version of `qubes-core-admin` (4.4.1). R4.3 doesn't have the code that parses these options". The introducing commit stays.
4. "The shipped policy has no rule that denies a single feature" had no source. Fixed by dropping the claim. The text now says that the policy example assumes a custom rule for single features, and that the unit test doesn't exercise qrexec policy. (A grep of the policy files on `main` finds no rule naming `CheckWithTemplate`, but the shipped rules for these calls come from generated includes, so I don't state a claim I can't link.)

Gemini 4 Neon:
1. Mutable PR hash and three identifiers in one sentence. Fixed. The PR-branch hash is gone from the text (it will change with the pending force-push). Only the immutable `main` commit stays, repository-qualified (QubesOS/qubes-core-admin@a9419362). The proof folder lists all three revisions. This also keeps the revision record that GPT asked for.
2. Heavy subject and inverted ordinals. Fixed: "If a custom policy denies `+secret` but allows other arguments, it will still allow `+secret+x`." (GPT's non-blocking wording, nearly verbatim.)

## Non-blocking points

GPT 6.3 Astra:
- The policy sentence. Fixed, see Neon point 2.
- "this folder" as link text. Fixed: "The [full output of my test run](PROOF_URL) also shows the run with the fix."
- Keep the issue, headings, title and tag; affects-4.3 goes to the judge. Kept; SUMMARY.md and the queue notes carry the label point.
- Symptom first, parser permalink, the Shutdown precedent in Expected, no fold. Kept.
- Model line: add only confirmed later reviewers. Round 2's valid critics (GPT 6.3 Astra, Gemini 4 Neon) are already named.

Gemini 4 Neon:
- "the option code" without antecedent. Fixed: "the code that parses these options".
- "the fix branch" before #1017 is named. Fixed: step 1 names QubesOS/qubes-core-admin#1017.
- Expected modality. Fixed: "Both calls should reject an unknown option, so the test should pass."
- Subject and link text in the last sentence. Fixed, see GPT's link-text point.
- Title, label and kind gate for the orchestrator and judge. Recorded in SUMMARY.md and the queue notes.

## Choice

Both critics chose A. Kept: no fold, because the visible block is a unit-test result.

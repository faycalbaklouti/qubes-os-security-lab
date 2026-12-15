# Responses, council RCW2B-1017 round 1 (plan)

Written by Claude Fable 5.2 on 2026-12-14T16:07:13Z. Result of the round: blocking, 3 valid critiques (OpenAI, Google,
Anthropic), 6 blocking points. All three chose option A. Diff after the round: 2 files, +25 -2 (the PR today:
+35 -2).

## openai/gpt-6.3-astra

- BLOCKING, the `+deferred` check doesn't show which template answered: **accepted.** The test gives the two
  templates different values and leaves the qube without the feature. `+deferred` has to return the deferred
  template's value on both methods. With `active = False` changed to `True` the test fails with
  `'active' != 'deferred'` (logs/unit-arms.txt, mutation 1).
- Same point, "put this existing-behavior test first, as Ben requested in #1006": **rejected.** Ben asked for
  that split on #1006, a PR with large test suites. The rule since 14 Dec is one commit unless a maintainer asks
  (code skill C4.7), and 73% of merged PRs here are one commit (guide, section 5). The `+deferred` assertion
  and the rejection are 19 lines in one test.
- BLOCKING, the sentence about the policy misstates the decision: **accepted.** The commit body says: a rule
  that denies `+secret` doesn't match that argument, and a later allow rule lets it through. The live run uses
  a deny rule followed by an allow rule, so the text claims what is shown.
- NON-BLOCKING, keep `self.enforce()`: **accepted** (option A).
- NON-BLOCKING, omit `_validate_feature_name()` and the empty-name assertion: **accepted.**
- NON-BLOCKING, seed the feature, three arms, check empty and compound suffixes and a missing feature on the
  rebuilt packages: **accepted.** On `main` the call with `+invalid` returns `active`, so the test fails
  there with "ProtocolError not raised". Three arms and two mutations are in logs/unit-arms.txt. The live run
  covers `+`, `+deferred+x` and a missing feature.
- NON-BLOCKING, "median fix" and "the smallest change gets read" overstate: **accepted**, removed from the plan.
- NON-BLOCKING, "Only main has this parser" is too broad: **accepted.** The plan says the parser is absent from
  `release4.3` (d092db8b).
- NON-BLOCKING, the subject names one method: **accepted in part.** New subject: "Reject unknown
  CheckWithTemplate options". Both method names start with CheckWithTemplate, and the body names both. No
  `api/admin:` prefix: 33 of 43 commits by people to this file since Dec 2024 have none (Gemini 4 Neon's
  count, and the guide's section 8). `Fixes QubesOS/qubes-issues#11374` is last.

## anthropic/claude-opus-5-5

- BLOCKING, the commit text has to say that `+deferred` stays: **accepted.** Second paragraph of the body: a
  feature is then readable only as `+NAME` and `+NAME+deferred`, so a policy can deny both.
- NON-BLOCKING, seed the feature in the test: **accepted** (see above).
- NON-BLOCKING, reason text in the file's rule style: **accepted**, `reason="Option must match: deferred"`,
  after `vm_shutdown` ("Argument must match: ...", Ben Grande's 0843cf91).
- NON-BLOCKING, cite the handlers' comment and the argument check in `AbstractQubesAPI.__init__()` instead of
  #999 and c2201b7a: **accepted** in the plan.
- NON-BLOCKING, "+options" in the subject: **accepted**, gone.
- NON-BLOCKING, say how `main`'s parser gets onto the 4.3.2 dom0: **accepted.** Plan, "Verification".
- NON-BLOCKING, the PR text: **accepted.** FACTS.md carries "Qubes OS 4.3 isn't affected", the two-form clause,
  the verification and the models; the text is written by the prose step.
- In CHOICE, "accept one uncovered line": no longer needed, the test runs `active = False`.

## ai-gateway/gemini/gemini-4-neon

- BLOCKING, an empty feature name before `+` is accepted: **rejected.** `+deferred` answers
  `QubesFeatureNotFoundError` for the empty name on `main` and with the fix (logs/scratch-forms.txt). No
  feature can be stored under an empty name, so nothing is read. Turning that answer into `ProtocolError` is a
  second behaviour change (code skill C3.3); GPT 6.3 Astra and Opus 5.5 both say to leave it. The half of the
  point about the plan's wording is **accepted**: the trade-offs say that `__init__()` already limits the
  characters.
- BLOCKING, one test leaves `active = False` uncovered, fails on `main` for the wrong reason and skips the
  second method and the boundary forms: **accepted, except the boundary forms as unit cases.** The test runs
  `+deferred` and `+invalid` on both methods. `+` and `+deferred+x` take the same comparison; they are
  in the scratch run and in the live run (code skill C4.3: tests sized to the behaviour).
- BLOCKING, the plan names neither the CI commands nor how the live run tests a parser that only `main` has:
  **accepted.** Plan, "Verification".
- NON-BLOCKING, subject without the prefix, both methods in the body: **accepted.**
- NON-BLOCKING, body wording, no backticks, no test notes, the right exception: **accepted**, except "an empty
  feature name raises ProtocolError", which the change doesn't do (first point).
- NON-BLOCKING, option B misdescribes the current PR: **accepted**, corrected in the plan.
- NON-BLOCKING, revision mechanics and the 4.3 note: **accepted.** One commit on current `main` replaces
  fc22566c in one force-push (push.md); FACTS.md says 4.3 isn't affected.

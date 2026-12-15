# Round 1 responses (draft): RESUBMIT-PROSE-core-admin-w2d-1026-plan

Author: Claude Opus 5.5 (transcript: claude-opus-5-5, ai-gateway-anthropic). Draft until GPT 6.3 Astra and
Gemini 4 Carbon answer; then it goes into the round folder as RESPONSES.md. This plan round is retrospective (it
ran after the first draft); its points go into body-next.md, the artifact of the next prose round.

## Gemini 4 Neon

Blocking:

- The model line. Rejected for the first version's credits, with the form changed, as for #1025 (see
  COUNCIL/RESUBMIT-PROSE-core-admin-w2d-1025-plan/round-1/RESPONSES.md). For #1026, attribution.json matches 6
  of the 7 added lines of the first commit (08850ae9fd) to a Claude Opus 5.5 session, and the first body cites
  the proof folder the record names for the first version's verification. The two rule lines are character for
  character those of the first version (FACTS.md), so the patch credit names Claude Opus 5.5 too. The line now
  reads: "patch by Claude Opus 5.5 and Claude Fable 5.2, verification by Claude Fable 5.2, review by GPT 6.3
  Astra, Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5. Claude Opus 5.5 also
  verified the first version, whose review isn't recorded and whose text was by Gemini 4 Carbon and an unknown
  model." The PR's entry from attribution.json goes to the next prose round as context.
- The closing disclosure and the order of folds and trailer. Already in the text: the folds sit between the
  visible prose and the trailer, which ends with `Fixes QubesOS/qubes-issues#8481`, the model line and
  "Written with AI assistance." The plan didn't say it, the body does it.
- The test's runtime. Accepted: "about five minutes on my test system" is gone. Those times come from QEMU/KVM
  guests and aren't openQA's. The text keeps the cost that holds anywhere: "It adds one paranoid restore per
  tested template."
- The `default_dispvm` coverage. Accepted: "The test covers the missing template, and I checked the missing
  disposable template only in the live runs." That is the one untested item in the visible text.
- The stale comment on qubes-issues#8481. Out of scope for this text. The code lane's queue item already tells
  the judge that issuecomment-7659648635 needs an edit in place; SUMMARY.md lists it as a follow-up.

Non-blocking:

- The named-disposable sentence. Accepted: "With the `default_dispvm` rule, the restore no longer stops when a named
  disposable's disposable template is missing. The named disposable is skipped, because the policy doesn't allow
  creating disposables, and the rest of the backup is restored."
- Duplicate safety point and the regression result. The safety point is said once in the explanation ("the
  reads only tell it which ones are the defaults") and shown once in the verification (other global properties
  stay refused); those are a reason and its evidence. The regression result is added: "Restores that need no
  replacement worked with both packages, and so did a normal restore in dom0."
- The example of who hits it. Kept: the issue is labelled `P: major`, and the example (app qubes restored on a
  new installation whose templates have other names) tells a maintainer how common the failure is. It is the
  one example D1.3 allows.
- Fold scrubbing and size. Checked: no cut marker names KSM or lock internals, and the body is 60,179
  characters, under GitHub's 65,536 limit.
- Title suffix and `P: major`. The title is the policy commit's subject with `[bug:mid]`, set by the code lane's
  push.md. Whether the tag follows the issue's `P: major` label is the priority judge's call (FACTS.md); noted
  in SUMMARY.md.
- The proof permalink. f8afe7f9 is on the tracker's origin/main (checked 13:55 UTC).
- D0 traps in the plan's own phrasing. Checked against the text: no semicolons, no inanimate possessive on a
  program or file, at most two identifiers per sentence, glossary terms.

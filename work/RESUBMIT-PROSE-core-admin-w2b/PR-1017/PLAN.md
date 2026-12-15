# Plan: new body for QubesOS/qubes-core-admin#1017 [bug:low]

Author of the text: Claude Opus 5.5 (writer gate; Fable unavailable). Inputs: code lane FACTS.md, DECISION.md, the final
commit fa0f7488 (tree f2dd29ee), the proof folder for publication.

## Problem

admin.vm.feature.CheckWithTemplate and CheckWithTemplateAndAdminVM ignore any text after "+NAME+" other than
"deferred", so "+secret+x" returns the feature "secret" and a policy rule that denies "+secret" doesn't match it. The
body of 12 Dec describes the old commit (feature-name check, "Invalid feature option", an allow-only policy).

## What the reader needs first

The behaviour in one sentence without code names, who can hit it (only a custom policy that denies single features by
argument; only main, since c62902d2; no release), the fix in behaviour terms (only +NAME and +NAME+deferred are
accepted; anything else is a ProtocolError, through self.enforce() as vm_shutdown does), and the verification.

## Options

A. Commit body plus verification sentence and folds. About 80 visible words.
B. As A plus a three-row table (test-secret refused in both; test-secret+x returns the secret without the commit and
   ProtocolError with it; test-public+deferred unchanged) and the by-design note that +NAME+deferred still reads the
   feature, so a deny rule has to name both forms. About 130 visible words.
C. The full 9-row table of the proof README. About 200 visible words.

## Trade-offs

- A is closest to the norm but leaves the reviewer to open a fold to see that normal use is unchanged.
- B shows the behaviour change and the unchanged path in one table.
- C repeats the proof README.

## Maintainers' preference (evidence)

- Guide section 6 (short), section 7 ("The design that fits the system"; reuse self.enforce, as vm_shutdown does).
- Issue #11374 carries affects-4.3 but 4.3 doesn't have the parser (FACTS.md): one clause says 4.3 isn't affected, so
  a maintainer can drop the label without asking.
- Kind stays [bug:low] (no SEC-KIND-XFAM change for #1017 or #11374): the text states the policy behaviour factually
  and makes no security claim; the summary asks the kind judge to look again.

Preferred: B.

## Folds

Setup (policy, features, caller), run 1 without the commit, run 2 with it, run 3 without it again (traces.md), and one
fold with the unit arms and CI (raw/unit-arms.txt, raw/ci.txt). Link: PROOF_URL.

## Trailer

`Fixes QubesOS/qubes-issues#11374`, the model line, `Written with AI assistance.`

## Decision (after round 1)

Option B, trimmed: no self.enforce() narration and no prose example; the table is the one example (my judgment, as
GPT 6.3 Astra put it, not a repository habit). Added: the allow-rule condition, the exact rejection, the base caveat,
the both-forms requirement and "Only main is affected". Kind stays [bug:low]. Answers: council/round-1-RESPONSES.md.

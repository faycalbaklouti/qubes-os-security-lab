# Plan: new body for QubesOS/qubes-core-admin#1015 [sec:mid]

Author of the text: Claude Opus 5.5 (writer gate; Fable unavailable). Inputs: code lane FACTS.md, DECISION.md, the final
commit cc29073e (tree e5f5982c), the proof folder for publication, the kind verdict SEC-KIND-XFAM (confirmed
[sec:mid], applied on 14 Dec).

## Problem

After the firewall rules of a disposable template are tightened, the next disposable can still be a preloaded one that
copied the old rules, and code in it can reach what the new rules block. The body of 12 Dec (plus the grounds
paragraph of 14 Dec) describes the old commit (tags, refresh on change); the revision only compares the firewall when
a preloaded disposable is handed out (3 changed lines outside tests).

## What the reader needs first

What the user sees, then the security grounds in the project's own form (D4.1, QSB Impact style): the attacker
(untrusted code or content in the disposable), the boundary (the disposable template's firewall rules, enforced by the
net qube), the precondition and how common it is (preloading is preselected by the 4.3 initial setup on machines with
at least 15 GB; a rule change while one waits; one request per waiting disposable), and what was shown (3 of 3 pings
answered on stock 4.3.53, none with the commit).

## Options

A. Short form: symptom, grounds paragraph, cause and fix in two sentences, one verification sentence, the tag limit,
   folds. About 200 visible words.
B. As A plus the "why not refresh on change" reason (the stock refresh path discards starting disposables; a waiting
   request stalled for 333 s) and the qubesd-restart behaviour change. About 260 visible words.
C. QSB-like full text with sections. Over 400 visible words, with headings.

## Trade-offs

- A is shortest, but a maintainer who compares it with the property handler will ask why the firewall isn't refreshed
  on change; Ben wrote that handler, so the answer belongs in the text.
- B adds the one design reason a maintainer would ask for and the one user-visible behaviour change beyond the fix
  (after a qubesd restart the next request starts a normal disposable once, because copied rules aren't saved, our
  #1000). Both are D2.3 facts.
- C breaks the repository's shape (no headings in PR bodies, guide section 6).

## Maintainers' preference (evidence)

- D4.1 and the user's rule of 14 Dec: the first lines say on what grounds this is a security issue, before code names.
- QSB wording (references/security-writing.md): attacker as subject, "can" only for what was shown, limits as precise
  as the impact, no severity words.
- Guide section 6 and #905: plain paragraphs, short. #1029 rewrite example in examples.md: symptom, "Security grounds:"
  paragraph, cause/fix and test in one paragraph.

Preferred: B, with the grounds paragraph second and every number taken from the proof README or the folds. One
limitation sentence: tags aren't compared (the other half of #11372 stays open, so the trailer is "Related to").
The expiry case (#999) stays in the proof README.

## Folds

Run 1 stock, run 2 with the commit, run 3 stock again, the unit test arms, the integration test in dom0 (three arms),
the qubesd restart case (two arms), each from traces.md as published. Link: PROOF_URL.

## Trailer

`Related to QubesOS/qubes-issues#11372`, the model line, `Written with AI assistance.`

## Decision (after round 1)

Option B without the 333 s figure: symptom, then the four grounds (with "controls what the disposable sends"), the
cause and the hand-out-time check with its reason, the tag limit and the restart behaviour narrowed to templates with
their own rules, then verification naming 4.3.53 and the unit-only main. One fold per run, plus unit and CI. No word
targets. Answers: council/round-1-RESPONSES.md.

# Plan: PR body, title and reply for the revision of QubesOS/qubes-core-admin#999

Writer: this lane started on Claude Fable 5.2. Provider failures moved it to the gateway route of Fable 5.2 and then
to Claude Opus 5.5, which writes this plan and the texts unless the session returns to Fable (SUMMARY.md records the
model of every step from the transcript).

## Problem

The PR's commit will be replaced by b9dea620 (one commit, +111 -14 against main instead of +589 -26). The body on the
PR describes code the commit no longer has (`_on_expire_timer()`, a returned tuple, five cancel sites), so it has to be
written again from the final diff. Marek named this PR for "the amount of duplication" (status room, 14 Dec); he needs
one short answer. A first draft by the code lane got 10 blocking points (COUNCIL/REV-999-TEXT round 1); every point is
answered below or in the drafts.

## Body: options

A. Plain paragraphs: what breaks (no code names), security grounds, cause and fix with the two changes beyond the fix
   (qubesd loads every firewall at start, `test_006_auto_expire_rules` changes), verification in prose with one
   untested item and the proof link, 4.3 line; then one fold per run; then `Fixes`, model line, disclosure.
B. A with a two-row before/after table instead of the verification prose.
C. "See commit message", then grounds, one result sentence, trailers.

Trade-offs: B shows both cases at a glance, but its rows repeat the same cells and no human PR in this repository uses
a table (guide qubes-core-admin.md section 6: plain paragraphs, headings 2%, bullets 14%). C is the maintainers' own
form for one-commit PRs (#972), but round 1 found it fails D2.1 and T6 for a security fix: the reader can't see why
the fix is right without opening the commit, and the two changes beyond the fix aren't stated anywhere visible.

Choice: A. Maintainers' evidence: #915 (fepitre) states what leaked and the fix in terms of existing calls, in plain
prose; ben-grande on #905 objects to repetition, not to explanation. Round-1 critics (GPT 6.3 Astra, Gemini 4 Neon,
Opus 5.5) all chose a tightened A. Measured (style_check.py): about 460 visible words, of which about 85 are the
`Fixes`, model and disclosure lines; the repository's reference is 90 typical and 180 long, so every sentence must
carry one fact D2.1, D2.3 or D4.1 requires.

Answers to round 1 that shape A:
- Grounds name a compromised qube that keeps the access an expired allow rule gave, the net qube as the boundary,
  both triggers (qubesd restart before expiry, which every `qubes-core-dom0` update does through
  `%systemd_postun_with_restart`; a disposable created from a template with the rule), opt-in (Qube Settings,
  "Allow full access for N min", qubes-manager `firewall.py`), and what was shown; no frequency guess.
- One term, net qube, in text and fold summaries. Present tense for behaviour; `would` for the reload consequence;
  qubesd (not the file) logs the warning. Verification says "the same firewall code as a 4.3.53 RPM" and "within 0.1 s
  of its expiry" (polled every 0.2 s), never "at its expiry time".
- Before and after are each stated once: before in the grounds' last sentence, after in the verification.

## Folds

One per run, each the complete raw log: Before (stock run 1, the 10-minute run, qubesd's firewall lines from the
journal, which show all three "Exception in callback" lines the run's own grep cut short), After (package swap record
and the run with the commit), Stock again (third arm), Unit tests and lint (base and fix output of the two modules, the
nine single-piece reverts, whole suite compared with main, lint, release4.3). The real commands from run.sh replace the
old `<qube>` placeholders. Each run's first line also carries the KSM state, which D2.5 keeps out of a PR whose claim is
not about timing (style-check fails on it), so that one line is left out with a comment naming the versions it holds.
Every fold ends with its raw-log link (`<PROOF_BASE>/logs/...`), and the visible text links the README (`<PROOF_URL>`).
The proof folder is not published yet: the judge publishes it and substitutes both, as push.md step 8 says.

## Title

`firewall: schedule rule expiry on load and clone [sec:mid]`: the commit subject plus the tag (D2.1). The current title
names a resync step the commit no longer has. The tag stays: issue #11319 carries `[sec:mid]`, and all four grounds come
from the live evidence; denial of service is not the effect.

## Reply: options

R1. Two short paragraphs: the rewrite with the size (+111 -14 instead of +589 -26) and what it removed (the callback
    that redid `save()`, the timer handle cancelled from five places, the 438-line second test class); then one
    sentence on why the removal sits in `save()` instead of `_expire_rules()` as his review sketched.
R2. R1 without the numbers (round-1 critics: D5.2, "nothing the diff already shows").
R3. One sentence.

Choice: R1. The brief for this lane asks for the size numbers and what was removed. After the force-push the PR page
no longer shows the old diff, so +589 -26 is not something the diff shows, and his remark was about an amount. The
design part answers his inline review (r4892618763). C6.3 says "implement theirs or withdraw"; his comment was a
suggestion ("I think this could be improved by ..."), and the commit removes both defects he named (three passes,
code copied from `save()`), so the reply gives the one reason and asks (D5.3, S5). If he says yes, the code lane
implements his shape without arguing.

Placement (decided after round 1): in Marek's review thread r4892618763, which the design question answers and where
our 11 Dec reply describes deleted code (Ben on desktop-linux-manager#338: a reply outside the thread "makes it
difficult to find"). The executor posts only top-level comments, so SUMMARY.md gives the judge the thread endpoint
and names top-level as the fallback; the text reads correctly in either place. The `domain-load` thread needs no
reply: our 11 Dec reply there still matches the commit.

## Decisions after round 1 (RESPONSES-round-1.md has every point)

- Body: A, with the grounds' effect sentence led by the compromised qube, before and after numbers together in the
  verification paragraph, the changes beyond the fix in their own paragraph (start-time loading with the fail-closed
  error path, the removed-qube skip, the test change), and the exact files tested.
- Reply: R1 cut to the size pair, one clause on what is gone, his suggestion in his terms, one reason, one question.
- Kind: `sec:mid` stays. The grounds claim only that the user's time limit on the qube's network access fails; the
  data-leaks page ("not intended to be a leak-prevention mechanism") is flagged to the judge, who owns the kind.

## Disclosure (from records, not memory)

Finding Gemini 4 Carbon (RESUBMIT-ATTRIB, transcript); verification Kimi K3 (1 Dec verifier), Claude Opus 5.5 (old-head
proof), Claude Fable 5.2 (this revision); patch Claude Fable 5.2 after a Claude Opus 5.5 draft, keeping three test lines
from the earlier revision, whose model was not recorded; review GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (shape
rounds 1-3) plus the critics of this lane's rounds; text by the model that writes the final texts.

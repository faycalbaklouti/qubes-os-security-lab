# Round 1 responses: RESUBMIT-PROSE-core-admin-w2d-1025-plan

Author of the responses: Claude Opus 5.5 (transcript: claude-opus-5-5, ai-gateway-anthropic), the writer of the
plan and the text. This plan round is retrospective: it ran after the first draft (body-round-1.md), because the
lane's earlier run skipped it. Its points went into the revision, body-next.md, which is the artifact of the
next prose round (RESUBMIT-PROSE-core-admin-w2d-1025, round 2).

All three critics chose option B. Evidence used: FACTS.md, the commit 0d9fbc20, the proof README and logs at
tracker commit 36a89112, the PR's entry in RESUBMIT-ATTRIB/attribution.json, qubes-issues#9256 as it reads now.

## GPT 6.3 Astra

Blocking:

- The check that only unit tests cover. Accepted. The text now says: "Only dom0 may add `created-by-*` tags, and
  that check doesn't change. The existing `test_000_tags_permission` covers it, but I didn't test it live."
- The cut of the KSM check and the "package-lock block". Accepted in principle, and the cut already keeps all
  package and regression evidence. The 7 cut lines are a `tail` of the test system's swap log and a
  device-mapper listing, and the published log itself already shortens both ("(bookkeeping lines of the test
  system cut)"). The 8 lines with `rpm -Uvh`, `rpm -V`, the qubesd restart and `sha256sum` stay in the folds.
  The KSM state stays on the proof page.
- The scope of the three `Fixes` lines. Checked; they stay. qubes-issues#9256 reports exactly this failure:
  `admin.vm.tag.Set` of `created-by-disp-backup-restore` raising `KeyError: 'disp-backup-restore'` in
  `set_guivm_on_created_by`, the path the commit guards. The other half, restore copying the tag, is already
  handled by the client (`5856be34fb`, in 4.3.36), as FACTS.md item 8 says. #8618 and #9963 are the
  disposable-creation failure. The commit message, which the shape round reviewed, has the same three lines.

Non-blocking:

- Lead sentence. Accepted: "You can't create a disposable from a disposable template whose creator qube no
  longer exists". Paranoid mode restore is the first example, and removing a management qube is the second.
- The `qvm-tags` case. Kept visible, as the command failure ("`qvm-tags` fails the same way"): it is the
  failure qubes-issues#9256 reports, and the PR says it fixes that issue.
- What the handlers skip. Accepted: "two qubesd handlers look up the creator to apply its features ... Both
  handlers now skip the creator's features in that case."
- The policy sentence. Accepted in substance: "Disposables still copy the tag, so policy rules on
  `@tag:created-by-*` still apply to them." It no longer says "match as before", which sounded like a tested
  policy result.
- The tested builds and the failing tests. Accepted: Qubes OS 4.3.2, `qubes-core-dom0` 4.3.53 "rebuilt with the
  commit's two guards", and "The two new unit tests fail on `main` and pass with the commit."
- The 4.3 sentence. Accepted in substance: "Qubes OS 4.3 is affected. The cherry-pick onto `release4.3` will
  conflict in the surrounding lines, but the guarded line is the same there." "needs a manual backport" isn't
  used: FACTS.md shows the conflict, not how much work it is.
- The stock rerun is no regression run. Agreed; the text doesn't call it one, and the existing-creator and
  default-disposable checks are in the before and after folds.
- The omissions. Kept. The three stale issue comments are outside this text: they are listed as a follow-up in
  the lane's SUMMARY.md (no queue item covers them).
- Title and disclosure. Agreed: the title stays the commit subject with `[bug:mid]`, and the model line now
  keeps the first version apart from this revision and names its unknown parts.

## Gemini 4 Neon

Blocking:

- Remove the first version from the model line. Rejected, with the form changed. The brief for this text
  says to take the earlier steps from attribution.json, and the user's standing rule asks for every model of
  every step. attribution.json, written after FACTS.md, matches 25 of the 41 added lines of the first commit
  (95f0680a0d) to a Claude Opus 5.5 session, and that session's title says it also ran the end-to-end test.
  "No record says which model wrote that first version" in FACTS.md and the proof README predates that match.
  The line now keeps the versions apart: "patch and verification by Claude Fable 5.2, review by ..., text by
  Claude Opus 5.5. The first version's patch and verification were by Claude Opus 5.5, its review isn't
  recorded, and its text was by Gemini 4 Carbon and an unknown model." The review list has every critic of
  the code council and of this prose council.
- The three stale comments on qubes-issues#8618, #9963 and #9256. Out of scope for this text, which is the PR
  body. Recorded as a follow-up in SUMMARY.md: FACTS.md lists them, and no queue item covers them.
- Release, package and backport in the visible verification. Accepted (see Astra above).
- The untested check. Accepted (see Astra above).

Non-blocking:

- The 4.3 sentence. Accepted (see Astra above).
- Verification in one or two sentences. Partly: the verification is now short sentences, but it needs the
  runs, the regression check, the unit tests, the one untested check and the link.
- The policy sentence. Accepted (see Astra above).
- The second group of users. Accepted: "The same happens when you remove a management qube that created
  disposable templates through the Admin API."
- Fold markers and raw-log links. The markers name no KSM or lock internals ("1 check of the test system cut").
  The text now links the proof folder ("the files named in the folds are in [its folder](...)"). Tracker
  commit 36a89112 is on origin/main.
- `Fixes` syntax and #9256. Checked (see Astra above).
- Drafting guardrails. Sentence 1 has no code identifier, no sentence has more than two, and the text uses
  "qube" and the glossary's "disposable".

## Gemini 4 Carbon

Blocking:

- The model line. Answered as for Neon above. On the basis of the first version's verification and text
  entries: the verification entry for #1025 points at a queue item for another issue, but the session that
  wrote the first patch is titled "Opus 5.5 rework+E2E+publish Track B #9963", so the model holds. The text
  entry is a later edit drafted by Gemini 4 Carbon; the line says "its text was by Gemini 4 Carbon and an
  unknown model", not that Gemini wrote this body. The doubtful basis is noted for the attribution lane.
- Verification scope and the untested check. Accepted (see Astra above).
- Fold editing and raw-log links. The package-swap commands stay (see Astra above), and the proof folder is now
  linked from the text.

Non-blocking:

- Title, `Fixes` lines, policy sentence and omissions. Kept; the stale comments are the follow-up above.
- The second group of users. Accepted (see Neon above).
- "template" for a disposable template. The text says "disposable template" throughout.
- The 4.3 sentence. Accepted in substance (see Astra above). The conflicting file names stay on the proof page.
- Semicolons, run narration, possessives. The verification uses short sentences without semicolons; the unit
  fold's summary no longer has "main's code".

## Choice

Option B, as all three critics chose. Recorded at the end of PLAN.md.

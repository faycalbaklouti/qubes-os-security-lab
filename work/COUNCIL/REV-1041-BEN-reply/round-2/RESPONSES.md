# RESPONSES, REV-1041-BEN-reply round 2 (reply; author Claude Opus 5.5)

RESULT clean: three valid critiques (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon), no blocking point, all three choose option A. The non-blocking points of the three critics converge, so the texts are revised and go through round 3; only round 3's exact texts get queued. Only text, no code (`git diff --shortstat` n/a).

## GPT 6.3 Astra (no blocking points)
- W7/T1 "the qube gets that access at its next start anyway" points into ben's review: fixed. "Agreed: the qube gets the new template's policy at its next start anyway, so this is mostly usability." It names what the qube gets and uses the same words as the #11418 edit. The suggested `qubes.GetDate` example is not used: it covers only the Whonix to Fedora direction.
- W1/T2 "the deferral belongs in the two add-ons" could mean deferring the template: fixed. "I think the Whonix and Kicksecure extensions should defer their tag update themselves." The next sentence says "defers the template change" for core-admin's part, so the two deferrals have different words.
- S6/T3 ", and core-admin stays as it is": fixed, removed (also raised by Neon and Carbon).
- The Whonix `pre-set` sentence obscures the check and its scope: fixed. "If the Whonix developers want to forbid switching a running Whonix-Workstation to a template without the `whonix-ws` feature, the Whonix extension could still refuse that change in `pre-set`." It stays conditional on the Whonix developers' answer.
- S3/W4/T7 "so nothing is written in `pre-set`" is present tense while the head still writes there, and gives no reason: fixed. "Agreed. Another `pre-set` handler could refuse the change after this one has set `active_template`. Deferring the tag update in the extensions would avoid that write." The reason is the handler order (extension `pre-set` handlers run after AppVM's, qubes/events.py `_get_event_funcs`).
- Thread placement and disclosure: kept (design question top level, one answer in thread 4933002020, none on the cross-link 4933012306; the disclosure names Opus 5.5 as writer and the three critics, all of which returned valid critiques in this round).
- Scope and evidence: kept (no prototype results, tag gap, disposable-template case or policy redesign in the replies; no proof link).

## Gemini 4 Neon (no blocking points)
- "the deferral" has no antecedent, and the action has three names: fixed. The posts now say "tag update" everywhere ("defer their tag update", "Deferring the tag update", "leave the tag update to the extensions"), and "template change" for core-admin's deferral.
- "add-ons" versus the thread's "extensions" (W9): fixed. Both posts say "extensions", as ben and the PR body do; Whonix and Kicksecure are named together on first mention.
- ", and core-admin stays as it is": fixed, removed.
- "refuse in `pre-set` to switch" splits the verb from its complement: fixed (the `pre-set` phrase moved to the end).

## Gemini 4 Carbon (no blocking points, verdict ready)
- Drop the trailing clause about core-admin: fixed.
- Keep the verb next to its infinitive: fixed (see above).

Style check of the revised texts (spaCy detectors on): comment.md 0 failures, 0 warnings; reply-inline.md 0 failures, 0 warnings.

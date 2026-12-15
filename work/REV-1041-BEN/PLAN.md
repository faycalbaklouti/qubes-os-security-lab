# PLAN: answer ben-grande's review of QubesOS/qubes-core-admin#1041

Problem: #1041 records `active_template` in a `property-pre-set:template` handler so that the Whonix and Kicksecure add-ons, whose `property-set:template` handler runs before core-admin's, keep a running qube's tags until its deferred template change applies. ben-grande (review 6355605085, inline 4933002020) says the effect is mostly usability, favours deferring the tags to the next boot, but doesn't want anything written in `pre-set`, because another `pre-set` handler can still refuse the change.

## Facts that decide it (main fb2b66d8, add-ons cc2b3689 and a889f199)
- Post events run handlers of base classes first; add-on handlers sit on `LocalVM`, so they run before AppVM's and DispVM's `property-set:template` handler (qubes/events.py `_get_event_funcs`, qubes/ext/__init__.py `handler`). Pre events run AppVM's handler first, then the add-ons'.
- So a refusing `pre-set` in the Whonix add-on, which ben suggests, would run after #1041's write and leave `active_template` set on a refused change. His inline point holds.
- Both add-ons already recompute tags on `property-reset:active_template` (ben's d37c4d1 and a889f19, "Query active template instead of deferred one"). core-admin fires it when the deferred change is applied at shutdown or load (`apply_deferred_template()`) and when the template in use comes back.
- core-admin defers exactly when the qube isn't halted (`template_changed()`).
- Scratch unit check with the real add-on handlers on core-admin's AppVM fixtures: with an early return in the add-ons' handler for `property-set:template` while the qube isn't halted, tags stay during the run and follow the new template at shutdown for Fedora to Whonix-Workstation, Whonix-Workstation to Fedora, Kicksecure to Whonix-Workstation and Fedora to Kicksecure; halted changes still apply at once.

## Options
A. Reply only. Agree on both points; propose moving the fix to the two add-ons (one early return each, no core-admin change, nothing written in `pre-set`, covers Kicksecure to Whonix-Workstation); leave the Whonix to non-Whonix case to the Whonix developers he asked; ask whether he agrees, and close #1041 if so. Retitle #1041 and #11418 to `[bug:low]` if the kind judge agrees.
B. Revise #1041 in core-admin without a `pre-set` write. No mechanism found: the add-on handlers run first for post events; a property setter runs even before `pre-set`; a temporary attribute set in `pre-set` is still a `pre-set` write (ben in #870, r4247641187); recovering the template in use from storage is what marmarek called messy (#870, r4243553793).
C. Keep #1041 and cite marmarek's "ensure `active_template` is set before `template`" (#870, r4243553793). He accepted the `property-set` placement two comments later (r4247854531), and the case ben raises is real, so this would be arguing on a misread.

## Maintainers' preference, with evidence
- ben, this review: "I'd rather avoid writing on `pre-set`"; "I am in favor for a fix in that direction"; "There is a use case for making a Kicksecure into Whonix-Workstation"; asks @ArrayBolt3 and @adrelanos whether Whonix to non-Whonix should be supported. That question is theirs to answer, so the reply doesn't answer it.
- The add-ons' tags follow `active_template` by ben's design (d37c4d1, a889f19), so the deferral belongs where the tags are computed.
- ben on a desktop PR: a single post outside the threads "makes it difficult to find" the answers (qubes-desktop-linux-manager#338), so the inline point gets its own short reply.
- Revision replies are one or two sentences; replies maintainers approve have a median of 13 words (qubes-description-quality D5.1, D5.2).
Chosen: A.

## What gets posted
1. Reply in thread 4933002020 (1-2 sentences): agreed, and why the write in `pre-set` is wrong here (a later refusing handler such as the Whonix one); the fix moves to the add-ons instead.
2. Top-level comment (about 80 words): agreed it's mostly usability; the concrete add-on design in two or three sentences; ben's Whonix `pre-set` refusal still fits on top, depending on the Whonix developers; one direct question: does he agree the fix belongs in the add-ons, so this PR can be closed?
3. Retag, paired, if the kind judge agrees: #1041 title only (`[sec:low]` to `[bug:low]`, body untouched because ben quoted it); #11418 new title and a two-sentence body edit so it makes no security claim. The reply doesn't depend on the retag.
Left out: the scratch result (no public page for it), the policy-by-features idea (ben called it a major change), the older Whonix to Kicksecure tag gap (others' code, not live-verified; tracker note).
No add-on PRs now: non-security work is stopped (user, 14 Dec); if ben agrees, the orchestrator decides.

## Decision (after round 1 of REV-1041-BEN-reply and REV-1041-BEN-kind)
Option A. Round 1 of the reply plan was incomplete (one valid critique, GPT 6.3 Astra, which also chose A); round 2 critiques the decision again with the exact texts. The kind council chose `[bug:low]` (three valid critiques), so the retag goes ahead: #11418 as an issue-edit with the new title "Whonix and Kicksecure tags follow a running qube's new template at once [bug:low]" and the two-sentence body edit, #1041 as a title-only retitle while its head is 452403495fdd. The comment claims only the direct case (a qube whose own template changes); the disposable-template case goes to the tracker note.

# REV-1041-BEN lane note

Lane host: qubes-lab-aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Session model: anthropic/claude-opus-5-5 (writer gate: Fable 5.2 unavailable at start, family.note 2026-12-15T21:24:27Z).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review (header read) 2026-12-15T21:27Z
guide read: qubes-core-admin 2026-12-15T21:28Z
guide read: qubes-core-admin-addon-whonix 2026-12-15T21:28Z
family guide read: core-admin 2026-12-15T21:28Z
lane rules read: REVIEW-RULES.md, JUDGE-QUEUE/README.md 2026-12-15T21:29Z

## State check (21:30-21:39Z)
- PR head: git ls-remote refs/pull/1041/head = 452403495fddb4c46c5c7d771faad1281c508740 (unchanged). main = fb2b66d8a11b8d11ded97decce978ce9b18c6f28, the PR's base.
- Add-ons: qubes-core-admin-addon-whonix main cc2b3689c8e0, qubes-core-admin-addon-kicksecure main a889f1999fff.
- GITHUB-SNAPSHOT taken_at 2026-12-15T20:39:32Z: #1041 has one review (ben-grande, COMMENTED, 17:02:44Z, two inline comments 4933002020 and 4933012306), no issue comments; #11418 has no comments, labels C: core, P: default, needs diagnosis, pr submitted, affects-4.4 (no security label).
- Live re-check after the snapshot: anonymous API rate-limited (21:39Z), not retried; the judge re-reads the live thread before posting.
- Queue: no REV-1041 item in items/claimed/done/held; only EXP-U36-01-FABLE-pr and -issue in done/ (the original posts). EXP-U41-02-FABLE matched the grep only by a hash (an igb mail), unrelated.
- submissions.md: #11418 and #1041 listed with sec:low.

## Maintainer view (21:40-22:05Z)
Code read on main fb2b66d8 (fresh shallow clone) and the add-ons' main:
- qubes/events.py _get_event_funcs: post events run base classes first (reversed MRO), then the instance; pre events the instance first, then the MRO. Extension handlers are registered on qubes.vm.LocalVM by default (qubes/ext/__init__.py handler()), so on property-set:template both add-on handlers run before AppVM.on_property_set_template / DispVM.on_property_set_template, and on property-pre-set:template every add-on pre-set handler runs after AppVM's.
- qubes/vm/appvm.py template_changed(): records active_template = oldvalue for a running qube, deletes it when the template in use comes back; apply_deferred_template() (AppVM and DispVM domain-shutdown, domain-load) deletes it, which fires property-reset:active_template.
- Add-ons: one handler for property-set:template and property-reset:active_template (ben's d37c4d1 / a889f19, "Query active template instead of deferred one"), computing tags from features.check_with_template(), which follows active_template (qubes/features.py).
- qubes/vm/mix/net.py on_property_pre_set_netvm writes a feature only for a paused qube (the case ben cites).
- DVMTemplateMixin property-pre-set:template returns in every branch; DispVM's raises only for running auto_cleanup disposables, before #1041's call. So on main today nothing refuses after #1041's write, but the Whonix pre-set ben suggests would: it runs after AppVM's handler and would leave active_template written on a refused change (ben's inline point).
- #870 review (gh/out/pr870-reviewcomments-1.json of EXP-U36-01-FABLE): marmarek r4243553793 suggested "ensure active_template is set before template" for crash safety; after ben's r4247641187 he concluded in r4247854531 that setting it in property-set is fine ("you either have both saved, or none"). So #870 does not support a pre-set write now.

Owner note (C1.2):
1. Owner: the tags belong to the add-ons (apply_tags_and_features, apply_tags); the deferral state belongs to core-admin's template_changed() / apply_deferred_template().
2. Existing pieces: the add-ons' property-reset:active_template handling (fires when the deferred change is applied), vm.is_halted(), the same condition template_changed() uses to defer.
3. Siblings: both add-ons have the same handler shape; DispVM shares template_changed(); auto_cleanup disposables refuse the change while running.
4. Places a fix would change: qubeswhonix/__init__.py and qubeskicksecure/__init__.py, one early return each in on_property_set_template. core-admin: none.

Options considered:
- A. Reply only: propose the add-on change (skip property-set:template while the qube isn't halted; property-reset:active_template applies the tags at shutdown), leave the Whonix to non-Whonix refusal to the Whonix developers' answer, ask whether to close #1041.
- B. Revise #1041 in core-admin without a pre-set write: no mechanism found. The extension handlers run before AppVM's for post events; a property setter runs before pre-set; a transient attribute in pre-set is still a pre-set write; recovering the template in use from storage is what marmarek called messy in #870 (r4243553793).
- C. Keep #1041 and cite #870: misreads #870 and ignores the case ben raises.
Decision: A (reply only). It needs a design decision from ben (core-admin vs add-ons) and an answer from the Whonix developers (Whonix to non-Whonix).

Scratch unit check (evidence tier: unit-level model with the real add-on handlers on core-admin's AppVM fixtures, not a live test), tmp/scratch on aws2, copied to evidence/scratch/:
- stock add-ons: a running qube's tags change at once in all four running cases (Fedora to Whonix-WS, Whonix-WS to Fedora, Kicksecure to Whonix-WS, Fedora to Kicksecure).
- add-ons with the early return: the tags stay during the run and follow the new template at apply_deferred_template(); halted changes still apply at once; changing back keeps the tags.
- Both arms: a halted Whonix-WS switched to a Kicksecure template keeps anon-vm (Whonix add-on returns early for kicksecure). Older gap in code we didn't write, not live-verified: tracker note only, not posted.

## Councils (22:00-22:25Z)
- REV-1041-BEN-kind r1 (plan, kind judgement): blocking, 3 valid; all three judges chose [bug:low]. r2 (prose, issue edit + titles): blocking, 3 valid (GPT: "Until then" wrong per trace F/C2b; Neon: unanchored "the same access" sentence, leftover Tor/code-execution line). r3 started 22:22Z on the rewritten sentences and the 69-character title.
- REV-1041-BEN-reply r1 (plan): incomplete (Neon empty after 479 s, Carbon timeout 900 s; GPT valid, chose A). r2 (reply texts): clean, 3 valid, converging non-blocking wording points (extensions not add-ons, tag update vs template change, drop the core-admin clause, reason in the inline reply). Texts revised; r3 started 22:23Z.
- Issue retitle replaced by an issue-edit item (title + two-sentence body edit), because a bug item makes no security claim (D6 row 10) and nobody quoted the issue body. PR #1041: title tag only, body untouched (ben quoted it).

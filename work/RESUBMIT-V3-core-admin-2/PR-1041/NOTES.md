# RESUBMIT-V3-core-admin-2 lane note (PR #1041)

Model: anthropic/claude-opus-5-5 (lane.conf; writer gate, Fable 5.2 constrained). Transcript /srv/lanes/RESUBMIT-V3-core-admin-2/out.jsonl.
skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-16T04:46:23Z
guide read: qubes-core-admin 2026-12-16T04:46:23Z

Owner note (C1.2), for the record of the kept code:
1. Owner: the AppVM/DispVM template deferral (`active_template`, qubes/vm/appvm.py `template_changed`).
2. Existing pattern: the netvm deferral in qubes/vm/mix/net.py.
3. Sibling entry points: DispVM's `property-pre-set:template` (auto_cleanup refusal), the extensions' `property-set:template` and `property-reset:active_template` handlers.
4. Places this patch changes: appvm.py (helper + pre-set handler, set branch removed from template_changed), dispvm.py (one call), tests/vm/appvm.py (defer_tpl helper).
Duplication (C3.7): `vm.active_template = oldvalue`: 1 place on base (template_changed), 1 on head (defer_template_change); moved, not copied.

State read: PR head 452403495fdd, parent fb2b66d8 == origin/main at 2026-12-16T04:46:23Z; snapshot 2026-12-16T04:07:35Z. Decision in DECISION.md.

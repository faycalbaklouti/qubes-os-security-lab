# Responses, RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11416 round 2 (plan, author Claude Opus 5.5)

Choice: B (critic's choice too).

## BLOCKING

- The plan follows the prose round. Accepted. This round counts as the plan review: its decisions are applied to body.md below, and round 3 is a prose round on the revised body (the last allowed round). PLAN.md says so in its Choice section.

## NON-BLOCKING

- Title and priority: accepted, unchanged ("sys-gui keeps global write access after its permissions are lowered to ro [sec:low]").
- Scope (W4, T7): accepted in part. The proof page says the state for sys-gui and its two variants has the same flaw, and that sys-gui-gpu and sys-gui-vnc were rendered, not set up ("Not covered"). The new sentence names the variants as sharing the state without claiming they were shown: "This affects only users who opted into sys-gui (its GPU and VNC variants use the same state) and then lowered its permissions or removed the key for the limited setup described in #11323." I kept the #11323 key-removal case, which the critic's rewrite dropped, because it is the second way into the precondition.
- Release and summary (W8, S6, T2, T7): accepted. Release field is now "R4.3.2 (qubes-mgmt-salt-dom0-virtual-machines 4.3.19-1.fc41)". The lead keeps the observed result without repeating the version: "Tested with the stock package: after I changed the value to `ro`, sys-gui created a qube with `admin.vm.Create.AppVM`." The global-property call is on the proof page (linked), so the lead's "set global properties" is visible there. A double space before "This affects" is gone too.
- Template and evidence: accepted, unchanged (six headings, one plain fold).
- Cause and fix (W7, T3): accepted with other wording. "Obsolete policy entries" is vaguer than the facts allow, so the cause line now reads "the state appends the policy lines for the current `admin-global-permissions` value and never removes the lines left from an earlier value", and the fix line "The fix removes those leftover lines."
- Editing and disclosure: accepted. Snapshot of 16 Dec 03:03 UTC: issue last updated 15 Dec 15:14 UTC, no comments, so nothing quoted. The item notes ask the judge for a fresh live read before applying. No mention, no title change.
- Option C and attribution: accepted. PLAN.md drops the wrong objection to C and cites ISSUES.md rule 8 for the placement, and the user's rule and D3.7 for the fold, not a maintainer preference.

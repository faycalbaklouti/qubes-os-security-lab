# Facts: closing comment on QubesOS/qubes-core-admin#1010

Written by Claude Opus 5.5 on 16 Dec 2026 from PLAN.md and the w2a decision. The text is one short closing
comment on our own PR "ext/admin: skip protected tags in tag-created-vm-with [bug:low]". No PR body is written
and no code is pushed.

Background for the writer (the reader knows the code): when a qube creates another qube, qubesd copies the tags
listed in the creator's `tag-created-vm-with` feature to the new qube. The PR skips tags with the prefixes the
Admin API reserves for dom0, unless dom0 is the creator.

Visible, in this order:
1. The decision, first, as a main clause: I'm closing this.
2. Reason: the filter checks which qube creates the new qube, not who set the feature. So for a creator other
   than dom0 it also drops protected tags that dom0 put into that creator's feature. The test of 12 Dec showed
   it: dom0 set four protected tags in a management qube's feature, and the filter dropped all four.
3. The one link, to the test record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d07a6fff5845e1643a8eeefe3cc0a09d43544d24/proofs/QubesOS__qubes-core-admin__1010/README.md
4. Limit: I confirmed that qubesd copied the protected tags. I didn't demonstrate any additional access.

Leave out: how the bug was found, #1032, #11358, QubesOS/qubes-issues#11317, any other design, maintainer quotes,
any offer to reopen or rework, "let me know", thanks, apologies.

The disclosure line is added after the writer by the lane, not written by the writer.

# Responses to council round 2

The round passed the reader test. Six cuts applied to the review copy;
three did not match diff prefixes or line breaks. Those cuts are advice,
not a shippable patch.

I removed the repeated source-only sentence and shortened the policy
references. I kept the explicit Step 1 and Step 3 distinctions in the
soft-reset note and explained each. The task requires the 88-of-88
independent Claude record, so that number stays in the disclosure fold.
The pre-XSM and reserved-memory sections no longer repeat an evidence
tier or end with a generic caveat. I removed the whitespace artifacts by
editing the source, not the diff.

The reader asked about sources. I added the packaging revisions, named
the relevant soft-reset function and reserved-memory operation, and
linked the public MSI fix with the branch check dated to the audit.
The MSI note now expressly separates the nested observations from the
source inference about existing interrupts. The SSBD wording describes
the tested CPU-online case rather than making a statement about every
normal CPU bring-up. The pre-XSM note explains its relationship to the
existing hardening issue. The page uses topic names rather than batch
codes in the model table.

The base-pinned tracker link plus record topics and line numbers are
less direct than file permalinks. The exact file permalinks contain
internal audit IDs that fail the required checker. The handoff summary
records the exact paths for the publisher. The new page stands alone
because the requested patch changes one file. Adding index or old-record
back-links would edit additional files and is recorded as a follow-up.

I kept the named build and real-hardware limits, the count of forms
checked only in source, the lack of a host run for Credit2, the unmeasured
soft-reset leak size, and the disclosure. They are required context, not
extra narration. I did not add commands, harness links, or procedural
details about the withheld B4 finding. This page supplies the evidence
tier, not a standalone reconstruction of each run.

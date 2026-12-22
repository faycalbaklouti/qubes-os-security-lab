# Xen HVM save/restore proof page

The shared proof covers nine fixes, so a reader has to find the MTRR run among unrelated results. Its date-bearing path also fails the mail style checker; existing links must stay valid.

Options:

1. Add a focused page and the six unchanged logs under the requested path. Put the affected guest state, cause, and results up front; fold one short pair of debug excerpts. Link the full local logs and label the weaker release observation. This duplicates 237,150 bytes but makes the evidence self-contained.
2. Add only a page that links to the shared logs. This avoids duplication but makes a second directory and an older tree necessary to follow the proof, and omits requested local copies.
3. Rename or edit the shared folder. This would affect existing links or mix one finding with unrelated tests, and is out of scope.

Prefer option 1. The description-quality guide puts exact output behind a short result and links the full evidence. The Xen guide favors source-level precision; the pinned upstream history and guest verdicts support the cause and scope without claims about bare metal, live migration, or shipped Qubes packages. The held RFC and the mail are outside this handoff.

Review the command sequence, guest-versus-dom0 distinction, release caveat, environment, fold, and model provenance. Use the original tree only as a source; do not author or ship any Xen code.

Skills loaded on 2026-12-22 UTC: clear-human-communication, qubes-code-quality, qubes-description-quality, qubes-submission-council. Xen guide read; no source edits.

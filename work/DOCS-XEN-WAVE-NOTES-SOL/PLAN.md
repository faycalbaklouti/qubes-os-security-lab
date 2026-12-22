# Xen audit notes

Readers need one place to find the accepted non-security notes, with clear
limits on what the old tests showed. They also need the corrected record
of an upstream fix without a new claim about affected Qubes deployments.

## Options

1. Keep a two-column index and a short subsection for each distinct note.
   Combine duplicate leads. Name each affected source snapshot and keep
   the verification tier next to the result. Put the record correction
   in its own section. This makes the page usable without opening logs.
2. Put the evidence in a single table. Side-by-side branch and test
   columns aid comparison on desktop but wrap poorly on phones.
3. Add the findings to several existing Xen audit pages. This would give
   each topic a closer home, but make the accepted set hard to find and
   change files beyond the requested page.

## Decision after plan review

Use option 1 in `docs/audits/xen-per-file-2026-12-notes.md`. The
existing audit directory has related Xen pages but no page for these
notes. Readers can find the file under `docs/audits/`. Adding an index
link and back-links from the two old records would be separate edits.
This patch changes only the requested file. The council cites
qubes-doc PRs #1589 and #1677 on tables that wrap badly on phones.

Use linked topic names and short evidence labels as the two columns.
Put the boot tests and emulated observations first. State the behavior,
the non-security rationale, the source locations, and the proof limit
for each item. Label code-only evidence as source inspection. For a run,
name its tested build or modeled CPU and keep other branches source-only.
Do not include triggers, test procedures or harness links.

Use a separate correction section and lead to it from the opening.
Link the exact old lines at the recorded base and the numbered public
advisory. Distinguish the contents of the audited Qubes OS snapshots
from any claim about impact on installed releases.

Keep internal item and host names out of visible prose. End with a
model table and standard disclosure based on the actual records.
Render in both themes at desktop and phone widths. Run the renderer,
style check and cross-family prose council on the patch before handoff.

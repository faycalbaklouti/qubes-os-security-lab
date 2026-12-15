# Excerpt of the brief for this work (verbatim lines)

The orchestrator's brief fixes where each page goes. These two lines are copied from it unchanged:

> - Non-security findings and refuted or downgraded claims of the same audit go on one audit notes page, docs/audits/exp-u46-2026-12-14.md: what was audited (components, versions, commits), how (live lab tier, bare metal, source, fuzzing), a table of every finding with its verdict, kind:priority and where it went, and a section of what was checked and found clean.

> - Don't edit README.md, advisories/README.md or other existing index pages: the documentation lanes add the links. Don't rename or move existing files.

Every parallel lane that publishes an audit got the same scheme. Audit pages in their working trees right now:

```text
FINDINGS-EXP-U34: docs/audits/exp-u34-2026-12-14.md
FINDINGS-EXP-U35: docs/audits/exp-u35-2026-12-14.md
FINDINGS-EXP-U38: docs/audits/exp-u38-2026-12-14.md
FINDINGS-EXP-U41: docs/audits/exp-u41-2026-12-14.md
FINDINGS-EXP-U42: docs/audits/exp-u42-2026-12-14.md
FINDINGS-EXP-U43: docs/audits/exp-u43-2026-12-14.md
FINDINGS-EXP-U44: docs/audits/exp-u44-2026-12-14.md
FINDINGS-EXP-U46: docs/audits/exp-u46-2026-12-14.md
FINDINGS-EXP-U47: docs/audits/exp-u47-2026-12-14.md
FINDINGS-EXP-U49: docs/audits/exp-u49-2026-12-14.md
```

So the file name `docs/audits/exp-u46-2026-12-14.md` is given, not chosen by the author of these pages. The
text of the page does not use that identifier. The index pages are out of scope here for the same reason.

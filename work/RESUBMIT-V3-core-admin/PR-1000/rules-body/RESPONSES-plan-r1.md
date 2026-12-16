# RESPONSES: RESUBMIT-V3-core-admin-PR-1000-rules-body-plan round 1 (critic GPT 6.3 Astra)

Author: Claude Opus 5.5.

## Blocking

1. Trace folds lack the commands and regression evidence. Fixed: FACTS.md now asks for three plain folds below the Testing fold: before and after, normal use (decisive lines from r2 logs/run1/s1000-patched.log, with the trimming said in the caption), and CI on each commit (the three test-suite summaries from ci.md). The ping-probe lines of the log are left out, because the r2 page says their second counter always prints 0.
2. Text changed after review. Fixed: the permalink and the disclosure sentence go in before the cut-only round (PLAN.md, round 2 changes); the disclosure comes from the item's models record and names Claude Fable 5.1 as the writer, as prose_writer.py reported (writer.log: model=claude-fable-5-1).

## Non-blocking

- Shown clause: taken ("could send pings despite the restriction"), pings only.
- Limit: taken, as "Existing disposables without a saved firewall.xml need their rules set again." Not "named" only: any disposable from before the fix that lacks the file is affected.
- Equivalence: taken, naming Firewall.__eq__, and saying the live run was not repeated with the shipped line.
- Normal use vs CI: split into separate sentences, "a disposable inheriting the default rules", ceiling dropped.
- Cause, fix and design trade-off: kept as in FACTS.md.
- Title, references, scope: unchanged; the title goes into the prose round as an artifact.

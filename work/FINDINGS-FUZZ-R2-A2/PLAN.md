# PLAN: publish the 13 December fuzzing round in the tracker (FINDINGS-FUZZ-R2-A2)

Problem: three fuzzing campaigns of 13 December (stubdomain QEMU devices; qrexec, qubesdb and libvchan parsers; GUI daemon and agent) found seven non-security bugs and large clean coverage, and none of it is in the public tracker yet. The 14 December QEMU audit page already refers to "the 13 December round" whose results "aren't in this tracker yet". The user asked that every finding be published in the tracker regardless of what goes upstream.

## Options

1. One audit notes page only (`docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md`) that links the lane directories. Rejected: the lane directories aren't public, so no claim would be checkable.
2. One audit notes page plus one proof folder per campaign (3 folders) with the findings inside them. Workable, but the tracker's pattern (14 December round) is one folder per finding plus one per campaign, and finding folders are what other pages link to.
3. One audit notes page, three campaign proof folders and seven finding proof folders, each with a README written by this lane from the raw logs, the raw logs and scripts verbatim apart from a documented scrub table, small reproducer inputs as hex dumps, binaries left out. Chosen: it matches the tracker's existing pattern (`proofs/QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-14`, `proofs/qemu-project__qemu__ide-trim-reset-abort`), keeps every number next to its log, and lets the audit page stay a table of verdicts.

## Decisions inside option 3

- IDs F1 to F7 on the audit page, grouped by campaign, since the lane IDs (`EXP-U2x-0N`) are internal.
- No independent verifier exists for any of the seven, so every verdict is labelled as the campaign's own harness result (F3 also the campaign's own live runs), and the page says so in its second paragraph.
- Advisory 23 already covers the stale `_NET_FRAME_EXTENTS` bug; F5 is presented as two more effects of it, with the advisory's patch as the fix (the replay table shows it clears all 22 artifacts) and the lane's patch as an alternative. Advisory 09 is linked for the GUI agent, not repeated.
- Claims in the lane summaries that the logs don't support are listed under "Claims that didn't hold up" on the audit page (seven rows).
- Model disclosure per step from the lane files; this lane runs on Claude Fable 5.1 (writer gate), named as the text author everywhere.
- Scrub table: host names to `build-host-1`, `kvm-host-1`, `kvm-host-2`, `baremetal-host-1`; internal work paths to `/srv/audit/<campaign>`; lane labels to `qemu-fuzz`, `qrexec-fuzz`, `gui-fuzz`; test qubes to role names; one AWS internal host name to `<host>`. Qubes-internal qube IPs (10.137.x.x) stay. Patch files keep their `Co-authored-by` trailer (757 other tracker patches carry it), with a note.
- No edits to existing index pages or files; the documentation lanes add the links.

## What the critic should judge

The audit page and the ten proof READMEs (`docs-pages.patch`): are the verdicts and evidence tiers stated honestly, does every number match the logs the page links, is anything a security claim in disguise, and is the prose plain enough for an outside reader. The raw logs are in `docs.patch` and aren't text to judge.

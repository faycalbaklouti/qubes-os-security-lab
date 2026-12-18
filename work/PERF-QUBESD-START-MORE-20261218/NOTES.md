# PERF-QUBESD-START-MORE-20261218 notes

Writer: Claude Opus 5.5 (anthropic/claude-opus-5-5, lane.conf; Fable unavailable at start, family.note).
Request: ben-grande on QubesOS/qubes-core-admin#1046 (18 Dec 10:14 UTC): "Find other such cases that could speed up
qubesd start and add them to separate PRs. Even if the mehtod is not slow, also consider that it may be called several
times, as it was done for `__lt__` in this case." Resume note (orchestrator, 10:35 UTC): ben on #855 (10:19 UTC) wants
two of them as separate PRs first: the one-time entry point scan (about 0.1 s counts as worthwhile) and a sort key for
`vms()` with tests that pin the order admin.vm.List and other callers rely on. Maintainer priority.

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-18T10:30Z
guide read: qubes-core-admin 2026-12-18T10:31Z (repos/qubes-core-admin.md and families/core-admin.md)
rules read: BRIEF, PROOF-RULES, EXP-RULES, REVIEW-RULES, ISSUE-FIX-RULES, CLARITY-RULES 2026-12-18T10:31Z

## Base
- Upstream main fb2b66d8a11b8d11ded97decce978ce9b18c6f28 (clone 10:32 UTC, same as the earlier lane's base);
  release4.3 d092db8bd99f77b08eefa6e63e39b3313c26db34 (version 4.3.55).
- Not to touch: #1046 (REV-1046-BEN revises its text), #1047's scope (qubes/ext/block.py and qubes/ext/pci.py listings,
  including the block extension's domain-load cost).

## Duplicate check (10:33-10:36 UTC): logs/dup-check.log
No PR or issue, ours or anyone's, on the entry point scans, a sort key in vms(), or the netvm and guivm loop checks at
load. Related: #827 (marmarek asked about the sort in VMCollection.vms, Jul), #849 (ben, merged: memoize API methods),
#165 (qubesuser 2017, open, stale: property_list caching and other property-path changes; a property-path candidate
must be checked against it). The last qubes-issues query hit the search rate limit; rerun later.

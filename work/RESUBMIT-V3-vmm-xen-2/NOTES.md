# Lane notes: RESUBMIT-V3-vmm-xen-2

Session model: Claude Opus 5.5 (anthropic/claude-opus-5-5, PI_MODEL=claude-opus-5-5). family.note: "Fable unavailable at start (state=up writer=anthropic/claude-opus-5-5)", so the writer gate ran this Fable lane on Opus 5.5. Transcript: /srv/lanes/RESUBMIT-V3-vmm-xen-2/out.jsonl on aws2.

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication 2026-12-16T07:49Z
guide read: qubes-vmm-xen (qubes-code-quality/references/repos/qubes-vmm-xen.md) 2026-12-16T07:49Z, before the first edit (07:52Z)

## Duplicates (checked 2026-12-16 07:50 UTC)
- tracker docs/submissions.md lists QubesOS/qubes-vmm-xen#226 once (line 166). JUDGE-QUEUE has no item for #226 in items, claimed, done, held, held-archive, held-released, prejudge or verdicts; the only #226 mention is the issue-edit item for QubesOS/qubes-issues#11354, whose fix this PR is. Work continues on the open PR.
- The 15 Dec rework RESUBMIT-CODE-vmm-xen-w2 left a decision, a plan, a revision and a proof for #226 but no queue item. Its transcript was on the lane host then reached as aws4; aws4 doesn't answer ssh today (connection timed out, 07:51Z), so its code is not reused: the commit was written again in this lane (see PR-226/DECISION.md).

## PR state read (07:49Z, GitHub snapshot)
- #226 open, head efc337f0f399a4e03fb4512f8fa8554d9cdbcef3 on release4.3, base 9a0e6ec386ae; one commit; no comments, reviews or labels; updatedAt 2026-12-12T17:24:04Z.
- release4.3 is now 60777e8 (version 4.19.6-9, XSA-552). b65c59e (4.19.6-8) and 60777e8 add 0513/0514-xsa552 (they touch domain.c, x86 domain.c and vcpu.h, not domctl.c) and the rel bump; patch 1011 is unchanged since 735109b/46f1b56.

## One place per idea (C3.7)
- "+ return -E..." exits inside the createdomain case of patch 1011: 3 on base (b65c59e), 0 on head.
- "+ ret = -E...; if ( cond ) break;" exits: 0 on base, 3 on head. This is do_domctl()'s own idiom (the upstream lines 1011 removes use it), not a copy of logic.

## Size (C3.1, C6.4)
- PR head: git diff --shortstat 9a0e6ec efc337f: 1 file changed, 15 insertions(+), 12 deletions(-).
- Revision: git diff --shortstat b65c59e HEAD: 1 file changed, 7 insertions(+), 4 deletions(-). Effective source change: 3 lines added, 3 changed.

## Tree
- New commit on b65c59e, tree 4e0ce03140b6cd7158336905a6c688f6b7093753: the same tree the w2 lane built as "merge8" and booted (its README: "Branch tested: tree 4e0ce031..."), and its 1011 file is byte-identical (cmp) to proof build/1011-*.patch.
- git merge-tree --write-tree origin/release4.3 HEAD: clean (81c33506), so it merges into 4.19.6-9 without conflict.

# PR 226: decision

QubesOS/qubes-vmm-xen#226, "Fix domctl lock leak in sequential domid patch [bug:mid]", head efc337f0f399 on release4.3 (base 9a0e6ec386ae, 4.19.6-7). Read 16 Dec 07:49 UTC from the GitHub snapshot: one commit, no review, no comment, no label. Fixes QubesOS/qubes-issues#11354.

Decision: rewrite, smaller (pr-revision). The fix is right, but the PR also restyles two of Marek's lines in patch 1011 and rewrites its diffstat. The bug doesn't need either.

## Owner note (C1.2)

1. Owner: do_domctl() takes domctl_lock (and the caller's hypercall_deadlock_mutex) before its main switch and releases both once after it. Every case must leave the switch with break for that release to run.
2. Existing idiom: "ret = <error>; if ( cond ) break;", used throughout do_domctl() and in the very upstream lines 1011 replaces ("ret = -EEXIST; if ( !is_free_domid(dom) ) break;").
3. Sibling: on main, Marek's 4.22 version of 1011 moved the logic into domid_alloc(), and do_domctl() handles its failure with "ret = -EEXIST; break;". main is not affected.
4. Places this patch will change: 1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch only: its inner hunk header (22 -> 25 new lines) and the three error exits.

## What changes against the PR

- Kept: "ret = <error>;" before each of the three checks and "break" instead of "return"; the in-place edit of 1011 (Marek fixes Qubes patches in place, d648b55 "Two more places to extend IGD check"); release4.3 only.
- Dropped: the rover check's "{" moved to its own line and "! is_free_domid" changed to "!is_free_domid". Both restyle Marek's lines (reviewers ask to keep cleanups separate, #127).
- Dropped: the rewritten diffstat lines. patch(1) and git am ignore them, and Marek doesn't regenerate them when he edits a patch in place (d648b55 left 0654's diffstat).
- Base: b65c59ed05bc (4.19.6-8), not the PR's old 9a0e6ec. The resulting tree is 4e0ce031, the tree that was built and booted on 15 Dec, so its proof holds without a new run. release4.3 has since moved to 60777e8 (4.19.6-9): it only adds the XSA-552 patches 0513/0514, which don't touch domctl.c, and the branch merges into it cleanly.
- Commit message written again in this lane, no trailers.

## Who wrote the code

Every changed line of the commit and its message was written in this lane by Claude Opus 5.5 (transcript /srv/lanes/RESUBMIT-V3-vmm-xen-2/out.jsonl on aws2). The w2 rework (15 Dec, Claude Opus 5.5 per its notes) reached the same change, but its transcript can't be read from here, so none of its code is taken over; only its proof runs are reused. The proof tests the tree, and the trees are identical.

## Tests

The repository has no unit tests (guide: "verify by building every target in .qubesbuilder and checking the installed package"), so there is no test commit to split. The end-to-end runs on tree 4e0ce031 (proof-for-publish/QubesOS__qubes-vmm-xen__226/) are before (shipped 4.19.6-7), reverted (rebuilt b65c59e), after (b65c59e plus this commit) and normal use (qube lifecycle).

## Kind and priority

[bug:low], from the skeptical priority judge (PRIORITY-qubes-issues-11354/VERDICT.md, 16 Dec). Both triggers came from root in dom0. The effect is a hang of dom0's own toolstack (availability only), and neither trigger occurs in common setups. The title changes from [bug:mid] to [bug:low], together with the issue. The body has no security-grounds part.

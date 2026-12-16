# PLAN: QubesOS/qubes-vmm-xen#226 revision (code and text; author Claude Opus 5.5)

## Problem
On R4.3, Qubes patch 1011 ("Always allocate domid sequentially") makes XEN_DOMCTL_createdomain leave do_domctl() with `return` on three errors (explicit domid, domids used up, domid not free). That skips domctl_lock_release(), so every later locked domctl is retried forever and the toolstack hangs until reboot (QubesOS/qubes-issues#11354). The open PR fixes it but also restyles two of Marek's lines; this plan picks the revision's code and its body.

## Code options
A. Edit 1011 in place, minimally: `ret = <error>;` before each check, `break` instead of `return`, the inner hunk header updated (patch(1) needs it), Marek's other lines and the diffstat lines left as they are. +7 -4, effective source change 3 added, 3 changed. Base b65c59e (4.19.6-8): the tree (4e0ce031) is the one built and booted on 15 Dec.
B. Keep the PR's commit (efc337f): A plus `{` on its own line, `! is_free_domid` -> `!is_free_domid`, a rewritten diffstat. +15 -12; same compiled code as A.
C. A, rebased on today's release4.3 tip 60777e8 (4.19.6-9, XSA-552). Same domctl.c, but a new tree that was never built, so the end-to-end proof would need a new build and boot.
D. Leave 1011 alone and add a new patch after it. Leaves the bug in 1011 and adds a file and a spec line Marek must keep in step.

## Code trade-offs
- A changes only what the bug needs and keeps the maintainer's style in his own patch. A stale diffstat is harmless to patch(1) and git am.
- B makes a reviewer check two unrelated style edits.
- C gains nothing for review: the 4.19.6-9 patches 0513/0514 touch domain.c, x86 domain.c and vcpu.h, not domctl.c, and A merges into 60777e8 cleanly (git merge-tree). It costs a new unproven tree.
- D spreads one fix over two files.

## Maintainers' preference (evidence)
- Marek edits Qubes patches in place and leaves their diffstat: d648b55 "Two more places to extend IGD check" (https://github.com/QubesOS/qubes-vmm-xen/commit/d648b554af41880b401e5195d5891f4189c43c98).
- Cleanups separate from fixes: "This is fine, but should be a separate patch." (https://github.com/QubesOS/qubes-vmm-xen/pull/127).
- The idiom: upstream do_domctl() uses `ret = <error>; if ( cond ) break;`, including the lines 1011 replaced. Marek's 4.22 version on main ends its failure path with `ret = -EEXIST; break;`.
- Qubes merges PRs with merge commits, so a branch on an older release4.3 commit is normal when it merges cleanly.

## Text options
T1. Body regenerated from FACTS.md by prose_writer.py: two or three visible sentences (what hangs and when, cause, the change); the bold Testing and verification fold with three to five sentences and the proof link; one plain fold with the decisive probe lines (reverted vs after, both triggers); `Fixes QubesOS/qubes-issues#11354`; one disclosure sentence.
T2. Keep today's body with edits. It has a test table and a numbered how-it-was-tested list in the visible text, and was last edited by Gemini 4 Carbon (attribution.json), so it can't be kept.
Title: `Fix domctl lock leak in sequential domid patch [bug:low]`, which is the commit subject plus the priority judge's tag (was [bug:mid]).

## Text maintainers' preference (evidence)
- Merged bodies in this repository are one to three plain sentences plus the issue line (ex203, ex213, ex218; guide: median 8 words).
- marmarek 15 Dec: testing info goes in its own bold collapsed fold, not in the description.

## Choice
Code A on b65c59e. A prototype commit exists (cf50c2ba, tree 4e0ce031), written in this lane so that the tree could be compared with the tested one; it stays only if this round agrees. Text T1 with the new title.

## Verification plan
Reuse the 15 Dec runs on tree 4e0ce031, published from proof-for-publish/QubesOS__qubes-vmm-xen__226/ (it replaces the 12 Dec tracker pages, which tested efc337f). Runs: shipped 4.19.6-7 before, rebuilt b65c59e reverted, b65c59e plus this commit after, and qvm-start plus the qube lifecycle as the normal-use check. Each trigger ran on a fresh boot of a Qubes OS 4.3.2 dom0 in a VM. Pass after the explicit trigger: -22, then a locked createdomain returns 0 and destroydomain returns 0. Pass after exhaustion: -12, then a locked createdomain returns -12 at once. Fail: the locked call doesn't return within 20 s. No new run, since the tree is unchanged. Not covered: bare metal, 32,751 qubes through qubesd, the -EEXIST path, and a build of the 4.19.6-9 merge.

## Decision after round 1
Code A on b65c59e (round-1/RESPONSES.md point 1: C rejected, since the pushed tree must be the booted one and no lab had room). Commit message corrected (point 5). Text T1, with one plain fold for the reverted run and one for the after run (point 4).

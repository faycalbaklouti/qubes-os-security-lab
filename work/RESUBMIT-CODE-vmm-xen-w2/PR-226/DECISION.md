# PR 226: decision

QubesOS/qubes-vmm-xen#226, "Fix domctl lock leak in sequential domid patch [bug:mid]", head efc337f0f399a4e03fb4512f8fa8554d9cdbcef3 on release4.3 9a0e6ec386ae (read 2026-12-15 from the GitHub snapshot taken 14:13 UTC and from git; no review, no comment; Fixes QubesOS/qubes-issues#11354). release4.3 moved to b65c59ed05bc (version 4.19.6-8, XSA-537/538) today; patch 1011 is unchanged there and the PR still merges cleanly.

Decision: rewrite, smaller. The fix is right; the diff also restyles two of Marek's lines in patch 1011.

## Owner note (C1.2)

1. Owner: do_domctl() takes domctl_lock (and the caller's hypercall_deadlock_mutex) before its main switch and releases them once after it; every case must leave the switch with break so that release runs.
2. Existing idiom: "ret = <error>; if ( cond ) break;", used across do_domctl() and in the upstream code that 1011 replaces ("ret = -EEXIST; if ( !is_free_domid(dom) ) break;", "ret = -ENOMEM; if ( dom == rover ) break;").
3. Sibling: on main, Marek's 4.22 version of 1011 moved the logic into domid_alloc(), and do_domctl() handles its failure with "ret = -EEXIST; break;".
4. Places this patch will change: 1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch only: its hunk header and the three error exits.

## What changes against the PR

- Kept: "ret = <error>;" before each of the three checks and "break" instead of "return", the commit message (minus the trailer), the in-place edit of 1011 (Marek fixes Qubes patches in place, for example d648b55 "Two more places to extend IGD check").
- Dropped: moving the rover check's "{" to its own line and "! is_free_domid" to "!is_free_domid". Both are style changes to Marek's lines that the bug doesn't need.
- Dropped: rewriting the patch's diffstat lines. patch(1) ignores them, and Marek doesn't regenerate them when he edits a patch in place (d648b55 added a whole file section to 0654 and left its diffstat).
- Effective source change against stock 1011: 3 lines added, 3 changed (PR: 9 added, 6 removed, including the two style changes). The preprocessed code is the same as the PR's apart from whitespace.

## Duplication and size (C3.7, C3.1)

- error exits of the createdomain case that skip the unlock ("return" inside the switch): 3 on base, 0 on head.
- git diff --shortstat 9a0e6ec386ae: PR head 1 file changed, 15 insertions(+), 12 deletions(-); revision 1 file changed, 7 insertions(+), 4 deletions(-).

## Kept from the PR

- Target release4.3 only (main has no such code).
- New base: the revision is one commit on today's release4.3 tip b65c59ed05bc (4.19.6-8), not on the PR's old base 9a0e6ec386ae, so the tree that ships (4e0ce031) is exactly the tree that was built and booted (the merge8 build). The diff against the base is the same +7 -4.
- Commit message: the PR's, without the Co-authored-by trailer, and with "the 32752nd domain created since boot" replaced (a failed creation also uses up a domid, since dom = rover++ runs before is_free_domid() and domain_create(); council round 1, GPT 6.3 Astra, accepted).
- No Co-authored-by trailer (user, 14 Dec).

Kind and priority stay [bug:mid]: only dom0's toolstack issues domctls, and the effect is that later domctls hang (denial of service, which the Qubes security policy doesn't count as a security issue).

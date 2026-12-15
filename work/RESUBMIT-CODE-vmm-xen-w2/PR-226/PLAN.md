# PLAN: QubesOS/qubes-vmm-xen#226 revision (code author: Claude Opus 5.5)

## Problem
On R4.3, patch 1011 (Marek's "Always allocate domid sequentially") makes XEN_DOMCTL_createdomain leave do_domctl() with return on three errors (explicit domid, domid space used up, domid not free). That skips domctl_lock_release(), so every later locked domctl, from xl and qubesd alike, is retried forever (QubesOS/qubes-issues#11354). The open PR fixes it; this plan picks the shape of the revision.

## Options
A. Edit 1011 in place, minimally: "ret = <error>;" before each of the three checks and "break" instead of "return"; Marek's other lines unchanged; the inner hunk header updated (patch(1) needs it); the diffstat lines left as they are. Effective source change: 3 lines added, 3 changed. Outer diff: +7 -4.
B. The PR as it is: A plus moving the rover check's "{" to its own line, "! is_free_domid" to "!is_free_domid", and a rewritten diffstat. Same preprocessed code as A apart from whitespace. Outer diff: +15 -12.
C. Keep 1011 as is and add a new patch after it that fixes the three exits. Leaves the bug in 1011, adds a file and a spec line, and Marek would have to keep two patches in step.
D. Backport main's domid_alloc() rework from 4.22. Far beyond the bug for a stable branch.

## Trade-offs
- A changes only what the bug needs and keeps Marek's style in his patch; B also brings two of his lines to Xen style, which a reviewer must check as unrelated changes. C and D are bigger and spread the fix.
- Leaving the diffstat stale is harmless to patch(1) and git am, but it no longer counts the lines exactly. Updating it costs two more changed lines.

## What the maintainers would prefer (evidence)
- Marek fixes Qubes patches by editing them in place and doesn't regenerate their headers: d648b55 "Two more places to extend IGD check" added a whole file section to 0654 and left its diffstat (https://github.com/QubesOS/qubes-vmm-xen/commit/d648b554af41880b401e5195d5891f4189c43c98).
- The idiom: upstream do_domctl() uses "ret = <error>; if ( cond ) break;" throughout, including the lines 1011 replaced ("ret = -EEXIST; if ( !is_free_domid(dom) ) break;"); Marek's 4.22 version on main ends its failure path with "ret = -EEXIST; break;".
- Separate cleanups from fixes: https://github.com/QubesOS/qubes-vmm-xen/pull/127.

## Choice
A, with the diffstat left as is. Base stays 9a0e6ec386ae (4.19.6-7, the PR's base); the branch merges cleanly into today's release4.3 (4.19.6-8, b65c59ed). Patch stacks: 80 patches apply with fuzz 0 on the PR base, 82 after merging into release4.3; in both, only xen/common/domctl.c differs from the stock tree. A prototype of A exists (branch rev226, tree 9dc1c0de).

The commit message stays the PR's, with two changes: no Co-authored-by trailer, and no "32752nd domain created since boot" (dom = rover++ runs before is_free_domid() and domain_create(), so a failed attempt also uses up a domid); it says "when Xen runs out of domids" and why. The -EEXIST path is unreachable in normal use (rover never hands out a used domid) and is covered by source review only.

## Verification plan (pass and fail conditions fixed before the runs)
- One probe (domctl-probe, from the issue's proof) for both triggers, each on a fresh dom0 boot: explicit domid 5, and creating plus destroying domains until createdomain fails. After the trigger it runs a locked XEN_DOMCTL_createdomain in a child process. Pass: that call returns within 20 s (a new domain after the explicit trigger, -ENOMEM again after exhaustion). Fail: it doesn't return, the lock is leaked.
- Private nested Qubes OS 4.3.2 lab (dom0 kernel 6.18.64, KSM on at L0), RPM sets built from the official xen-4.19.6-7.fc41 source RPM (its 80 patches and config are byte-identical to release4.3 at 9a0e6ec): the shipped xen-hypervisor-4.19.6-7.fc41 (before), the revision (after), a stock rebuild (reverted).
- The branch as it merges: release4.3 b65c59ed (4.19.6-8) built as is and with the revision merged in, both booted; stock8 must fail and merge8 must pass both triggers.
- Normal use: create, start, qvm-run, shut down and remove a test qube on the revision's boots, and normal qrexec calls on a stock boot before its trigger.

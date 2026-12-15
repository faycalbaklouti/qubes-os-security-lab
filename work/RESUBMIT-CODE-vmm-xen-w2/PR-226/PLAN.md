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
A, with the diffstat left as is (open question for this round: update it or not). The commit message stays as on the PR without the Co-authored-by trailer: it describes the revised diff exactly. Base stays 9a0e6ec386ae (4.19.6-7, the PR's base); the branch merges cleanly into today's release4.3 (4.19.6-8) and all 82 patches still apply. A prototype of A exists (branch rev226, tree 9dc1c0de).

## Verification plan
- Patch stack: all 80 patches of the branch apply with fuzz 0; against its base only xen/common/domctl.c differs (done).
- Build xen-hypervisor and its RPM set from the official xen-4.19.6-7.fc41 source RPM with 1011 replaced, and a stock rebuild.
- Three arms in a throwaway QEMU/KVM guest with a minimal PV dom0 (the probe of the issue's proof): explicit domid and 32,752-domain exhaustion on the shipped binary (stock), the revised build, and the stock rebuild (reverted).
- Qubes OS 4.3.2 private nested lab booted on the revised RPM: probe (explicit domid, then a locked createdomain and destroydomain), then create, start, qvm-run, shut down and remove a test qube; then the stock hypervisor again, where the locked call hangs.

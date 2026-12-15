# PLAN: QubesOS/qubes-vmm-xen#224 revision (code author: Claude Opus 5.5)

## Problem
When libxenvchan_server_init() fails at its event channel or its first shared page (for example when dom0 can't share more grant pages), libxenvchan_close() runs on a structure from malloc() that was only partly filled: it frees a never-set xs_path and unmaps never-set ring buffers, so the caller (qrexec-client in dom0) crashes instead of getting NULL. The open PR fixes it with three hunks; this plan picks what the revision keeps.

## Options
A. calloc() in libxenvchan_server_init() only (patch 0630, one changed line). xs_path and the buffers start NULL; close_xs_srv() already returns on a NULL xs_path, and unmapping a NULL buffer is munmap(NULL, n) with no effect on Linux and FreeBSD (tools/libs/gnttab/linux.c, freebsd.c). The patch no longer depends on 0602 and applies to plain upstream.
B. A plus "buffer &&" guards in libxenvchan_close() (the PR's io.c hunk). close() then never calls unmap for a buffer that wasn't set. Two more lines, on the lines that patch 0602 rewrites, so they must be rebased with 0602.
C. The PR as it is: B plus calloc() in libxenvchan_client_init(). The client's error path is already safe (it sets ring, event, gnttab, both orders and is_server before its first goto); the hunk only zeroes "blocking", which no init sets for either side. That is another latent issue (vchan-socket-proxy and node-select never set it), with no report or test.
D. Set ctrl->xs_path = NULL next to the function's existing NULL assignments. Fixes the observed crash only and leaves garbage buffer pointers on the same error path.

## Trade-offs
- A is the smallest change that removes both bad reads on the failure path; it relies on munmap(NULL) being a no-op. B removes that reliance at the price of carrying a hunk on 0602's lines. C mixes a second, unreported issue into the fix. D is smaller in spirit but leaves half of the same bug.
- Upstream is closed for patches from us: Xen takes no patch without a real-name Signed-off-by (Stefano Stabellini on xen-devel, 15 Dec), so Qubes carries this patch for as long as it exists; less code to carry favours A.

## What the maintainers would prefer (evidence)
- Smallest fix, cleanups apart: "This is fine, but should be a separate patch." (https://github.com/QubesOS/qubes-vmm-xen/pull/127).
- Marek's own libvchan patch 0602 is dom0-only (not in archlinux/PKGBUILD.in _patches); this one follows it.
- Upstream first: "This should be sent to xen-devel mailing list first." (https://github.com/QubesOS/qubes-vmm-xen/pull/172). Not possible for us (above); A also keeps the patch upstreamable as is if a maintainer wants to take it over.

## Choice
A. The client-side "blocking" issue becomes a tracker note, not part of this PR. Kept from the PR: number 0630, file name, spec line, dom0 RPM only, no Signed-off-by. New commit subject "Fix libxenvchan crash when server init fails" (the repository uses no "libxenvchan:" prefix); the PR title follows it. A prototype of A exists (branch rev224, tree 77f198e6); it changes if this round finds a better option.

## Verification plan (pass and fail conditions fixed before the runs)
- The target package: main (Xen 4.22.0) with patch 0630, built for fc41 with rpmbuild from the rendered xen.spec.in and a tarball of the signed RELEASE-4.22.0 tag (signature checked with the repository's xen.org-key.asc); the build log shows 0630 applied. No R4.4 dom0 exists to run it on.
- End to end on Qubes OS 4.3.2 dom0 (Xen 4.19.6): tools/libs/vchan and libxenvchan.h are byte-identical between the 4.19.6-7 patch stack and main's 4.22.0 stack, and the patch applies there with fuzz 0. RPM sets built from the official xen-4.19.6-7.fc41 source RPM: the shipped xen-libs (before), the source RPM plus this patch as Patch0640, because 0630 is taken on release4.3 (after), a stock rebuild (reverted).
- Failure forced for one qrexec-client process only (private mount namespace with /dev/null over /dev/xen/gntalloc), three runs each, without and with MALLOC_PERTURB_=165. Pass: exit 125, "Failed to start data vchan server". Fail: exit 139 (SIGSEGV).
- Normal use through each installed library: three dom0-to-qube qvm-run calls and a 5 MB transfer, before and after the failure runs.

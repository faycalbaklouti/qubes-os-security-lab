# PR 224: decision

QubesOS/qubes-vmm-xen#224, "libxenvchan: fix use of uninitialized fields on init failure [bug:mid]", head dcfefe003d03213ad9b07398bd94eebd921cbf50 on main 9b0525df4bcc (read 16 Dec 2026 from the GitHub snapshot taken 04:07 UTC and from git). No review, no comment, no linked issue. The branch is fix/libxenvchan-init-failure, based on main.

Decision: rewrite. The fix keeps the PR's server-side hunks (calloc() in libxenvchan_server_init() and a buffer test after each ring-order test in libxenvchan_close()) and drops calloc() in libxenvchan_client_init(). All lines are written again in this lane (Claude Opus 5.5). The earlier rework, RESUBMIT-CODE-vmm-xen-w2 (Claude Opus 5.5, 15 Dec), ran on the host reached as aws4, which didn't answer on 16 Dec, so its transcript can't be checked; its one-line calloc() version was my first draft too, until council round 1 (GPT 6.3 Astra) showed why it isn't enough (see "Why the guards stay").

## Owner note (C1.2)

1. Owner: libxenvchan_server_init() (tools/libs/vchan/init.c) allocates struct libxenvchan with malloc() and fills it step by step. libxenvchan_close() is the one teardown its error path calls, so every field close() reads must be defined from the allocation on.
2. Existing pieces: calloc(). close_xs_srv() already returns early on a NULL xs_path (init.c:309). libxenvchan_close() already decides by the ring order whether a buffer is a separate shared mapping; the guard adds the pointer test next to it. xengntshr_unshare() is munmap() on Linux (tools/libs/gnttab/linux.c:508-512).
3. Sibling entry point: libxenvchan_client_init() sets every field close() reads for a client (ring, event, gnttab, both orders, is_server) before its first goto, so its error path is already safe.
4. Places this patch will change: the malloc() in libxenvchan_server_init() and the two order checks in libxenvchan_close() (new patch 0630, applied after 0602), and one Patch0630 line in xen.spec.in.

## Cause, checked in the source (RELEASE-4.22.0, plus 0602 for close())

- init_gnt_srv() returns at "if (!ring) goto out;" without resetting read.order and write.order, so close() unmaps read.buffer and write.buffer, which were never set, whenever a ring is bigger than a page (the 1 MiB qrexec data rings are).
- close() then calls close_xs_srv(), which frees xs_path. Only init_xs_srv() sets xs_path, and it runs last. A reused heap chunk holds an old pointer there, so free() crashes.
- calloc() makes both NULL, and every check close() already has handles them.

## Why the guards stay (council round 1)

- With calloc() alone, libxenvchan_close() still calls xengntshr_unshare(), that is munmap(NULL, ring size), for buffers the server never shared. munmap() removes whatever is mapped in that range, and a 1 MiB ring reaches above vm.mmap_min_addr (65536). So close() must test the pointer it unshares, after the order test: libxenvchan_client_init() still uses malloc() and sets the orders, not the buffers, before its first failure exit, so testing the buffer first would read an uninitialized pointer there (council round 2). In-page rings (order 10 and 11) stay skipped by the order test; init_gnt_srv()'s own error path resets the orders after unsharing.
- The guards sit on the lines patch 0602 changes, so 0630 applies after 0602 (its number is higher), and an update of 0602 may need 0630 rebased.

## Why the client hunk goes

- calloc() in libxenvchan_client_init() fixes no crash: the client sets every field close() reads before its first goto. The PR's commit text named "blocking" and "server_persist"; "blocking" is set by neither init function, a separate issue with no report and no test (tracker note by RESUBMIT-CODE-vmm-xen-w2: tracker-notes/libxenvchan-blocking-unset.md).

## Upstream

Upstream Xen master (c80dd26f48, 15 Dec 2026) still allocates with malloc() and unmaps by order only. We can't send Xen a patch (no real-name Signed-off-by; Stefano Stabellini, xen-devel, 15 Dec), and non-security Xen bug reports stay in our tracker by the user's rule. No user report exists; the PR has been open since 7 Dec and is reworked here, not newly submitted.

## Duplication and size (C3.7, C3.1)

- malloc()/calloc() of struct libxenvchan: 2 places on base, 2 on head.
- buffer tests before unsharing in libxenvchan_close(): 0 on base, 2 on head (one per ring, as the order tests already are).
- Changed code lines inside the patch: PR 4 (2 files), revision 3 (2 files).
- git diff --shortstat origin/main: PR head "2 files changed, 82 insertions(+)"; revision "2 files changed, 57 insertions(+)" (branch commit 680c61734bc8, tree d2559619c6bf).

## Commit layout (C4.7)

One commit. This repository has no unit tests (guide: "Fixtures: none"); it is verified by building the package and running it installed. So there is no test commit to split off.

## Proof

The code changed from what earlier proofs tested (12 Dec: three hunks; 15 Dec: calloc() only), so the arms run again: the official xen-4.19.6-7.fc41 source RPM (signature checked) plus this patch as Patch0640 (0630 is taken on 4.19.6-7), and a stock rebuild, built in a Fedora 41 container on aws2; shipped, patched and rebuilt packages installed in turn in a nested Qubes OS 4.3.2 dom0 (KSM on at the lab's host, off in dom0) under its LOCK, with the official packages restored at the end (xen-libs rpm -V clean; the other packages' rpm -V lines were the same before and after). perf3bm was the first choice, but its LOCK was held by another lane's idle hold for 6.5 hours. Failures forced through /dev/xen/gntalloc and /dev/xen/evtchn, with and without MALLOC_PERTURB_=165, munmap() calls logged by a test-only LD_PRELOAD shim, normal calls and a 5 MB transfer before and after.

## Kept from the PR

Patch number 0630 in the 06xx "upstreamable" band, the spec line's place, dom0 RPM only (like 0602, not in archlinux/PKGBUILD.in; Arch qubes built from this package also use libxenvchan as a server, so that is a stated limit and a tracker note), no Signed-off-by in the patch file (AGENTS.md section 7).

## Changed besides the code

- Commit subject: "Fix libxenvchan crash when server init fails" (the repository's subjects are unprefixed sentence case). The PR title follows it. The patch file is renamed after its new subject, "libvchan: fix cleanup after server init failure" ("libvchan:" as in Marek's 0602).
- No Co-authored-by trailer (user, 14 Dec).

Kind and priority stay [bug:mid]: the effect is a crash of the calling dom0 process when a vchan server can't be set up; no security impact was shown.

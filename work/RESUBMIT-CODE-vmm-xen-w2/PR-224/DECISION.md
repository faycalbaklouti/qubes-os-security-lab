# PR 224: decision

QubesOS/qubes-vmm-xen#224, "libxenvchan: fix use of uninitialized fields on init failure [bug:mid]", head dcfefe003d03213ad9b07398bd94eebd921cbf50 on main 9b0525df4bcc (read 2026-12-15 from the GitHub snapshot taken 14:13 UTC and from git; no review, no comment, no linked issue).

Decision: rewrite, smaller. The PR changes three things; only one of them is needed for the crash it reports.

## Owner note (C1.2)

1. Owner: libxenvchan_server_init() allocates struct libxenvchan with malloc() and fills it step by step; libxenvchan_close() is the one teardown its error paths call, so every field close() reads must be defined from the start.
2. Existing pieces: calloc(); close_xs_srv() already returns early on a NULL xs_path; xengntshr_unshare() of a NULL buffer is munmap(NULL, n pages), which has no effect (tools/libs/gnttab/linux.c and freebsd.c; other platforms fail in xengntshr_open() before close() can run).
3. Sibling entry point: libxenvchan_client_init() sets every field close() reads for a client (ring, event, gnttab, both orders, is_server) before its first goto, so its error path is already safe.
4. Places this patch will change: tools/libs/vchan/init.c, the malloc() in libxenvchan_server_init() (new patch 0630), and one Patch line in xen.spec.in.

## Why the other two hunks go

- calloc() in libxenvchan_client_init(): fixes no crash. Its commit text names "blocking" and "server_persist", which a client init never sets; that's a separate latent issue (vchan-socket-proxy and node-select never set "blocking"), not reported and not tested. It becomes a tracker note (tracker-notes/libxenvchan-blocking-unset.md).
- "buffer &&" guards in libxenvchan_close(): with the structure zeroed, a never-set buffer is NULL and its unmap has no effect, so the guard changes nothing the tests can see. It also sits on the lines that patch 0602 changes, so every rebase of 0602 would have to carry it.
- With only the init.c hunk left, patch 0630 no longer depends on 0602 and applies to plain upstream Xen.

## Duplication and size (C3.7, C3.1)

- malloc()/calloc() of struct libxenvchan: 2 places on base, 2 on head (no new place).
- unmap guards in libxenvchan_close(): 0 on base, 0 on head (the PR had 2).
- git diff --shortstat origin/main: PR head 2 files changed, 82 insertions(+); revision 2 files changed, 48 insertions(+). The patch file is a format-patch file whose code change is one line; the other lines are its header and the upstream-style message.

## Kept from the PR

- Patch number 0630 in the 06xx "upstreamable" band, file name unchanged, spec line unchanged.
- Dom0 RPM only, as for patch 0602 (Marek's own libvchan patch, also not in archlinux/PKGBUILD.in). The Arch VM package builds the same library without either patch; FACTS.md lists that as a limitation.
- No Signed-off-by in the patch file (AGENTS.md section 7: no pseudonym certifies the DCO; Xen takes no patch without a real-name Signed-off-by, Stefano Stabellini on xen-devel, 15 Dec).

## Changed besides the code

- Commit subject: "Fix libxenvchan crash when server init fails" (style-check: the "libxenvchan:" prefix is not one this repository uses; its subjects are unprefixed sentence case). The PR title follows the subject.
- No Co-authored-by trailer (user, 14 Dec).

Kind and priority stay [bug:mid]: the failure is a crash of the calling process when the domain can't share more pages; no security impact was demonstrated.

# PLAN: QubesOS/qubes-vmm-xen#224 revision (code and text by Claude Opus 5.5)

## Problem
When libxenvchan_server_init() fails at its event channel or its first shared page (for example when dom0 can't share more grant pages), libxenvchan_close() runs on a structure from malloc() that was only partly set: it unmaps never-set ring buffers and frees a never-set xs_path, so the caller (qrexec-client in dom0) can crash with SIGSEGV instead of getting NULL. The open PR fixes it with four changed lines in two files; this plan picks what the revision keeps.

## Options (code)
A. calloc() in libxenvchan_server_init() only (patch 0630, one changed line). xs_path and the buffers start NULL; close_xs_srv() already returns on a NULL xs_path; unmapping a NULL buffer is munmap(NULL, n), which does nothing on Linux. The patch no longer depends on 0602 and applies to plain upstream.
B. A plus "buffer &&" guards in libxenvchan_close() (the PR's io.c hunk). Two more lines, on the lines patch 0602 rewrites, so they're rebased with 0602 forever.
C. The PR as it is: B plus calloc() in libxenvchan_client_init(). The client's error path is already safe; the hunk only zeroes "blocking", a separate issue with no report or test.
D. Set ctrl->xs_path = NULL next to the existing NULL assignments. Fixes the observed crash only and leaves garbage buffer pointers on the same path.

## Trade-offs
- A is the smallest change that removes both bad reads; it relies on munmap(NULL) doing nothing, which holds for every platform where xengntshr_open() works (Linux, FreeBSD). B removes that reliance at the price of a hunk on 0602's lines. C mixes in a second, unreported issue. D leaves half of the bug.
- Xen takes no patch without a real-name Signed-off-by (Stefano Stabellini on xen-devel, 15 Dec), so Qubes carries this patch as long as it exists; less code to carry favours A.

## Options (text)
- T1: the repository's usual body: two or three plain sentences (what crashes, why, the fix), then the testing fold, then the disclosure sentence. No headings beyond the fold, no packaging notes section.
- T2: keep the current long body with headings and five trace folds. Too long for this repository (median 8 visible words, p90 42; 0 headings in 154 merged PRs).

## What the maintainers would prefer (evidence)
- Smallest fix, cleanups apart: "This is fine, but should be a separate patch." (https://github.com/QubesOS/qubes-vmm-xen/pull/127).
- Marek's own libvchan patch 0602 is dom0 only (not in archlinux/PKGBUILD.in _patches); this one follows it.
- Short bodies: #225 and #203 by marmarek are one or two sentences; marmarek on 15 Dec wants testing info in its own bold fold, separate from the description.

## Choice (after round 1)
B and T1 with the bold testing fold. Round 1 (GPT 6.3 Astra) showed that A leaves libxenvchan_close() calling munmap() on a NULL address for the ring size, which for a 1 MiB ring covers addresses above vm.mmap_min_addr; B makes close() skip buffers that were never shared. The client calloc() stays out. No test commit (no unit tests in this repository). The "after" arm runs again on perf3bm (bare metal, KSM off) with the B patch; before and reverted arms run there too, with an event-channel failure added and munmap() calls logged. Commit subject "Fix libxenvchan crash when server init fails"; the PR title follows it with [bug:mid].

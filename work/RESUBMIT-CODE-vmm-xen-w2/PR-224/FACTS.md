# FACTS: QubesOS/qubes-vmm-xen#224 (revision of 15 Dec 2026)

For the prose step (Claude Opus 5.5 or Fable): write the PR body again from these facts and the final diff, not from the current body (D2.9). Place: V visible, F fold, P proof folder only, X leave out.

## Title
V: `Fix libxenvchan crash when server init fails [bug:mid]` (commit subject plus the tag; the current title "libxenvchan: fix use of uninitialized fields on init failure [bug:mid]" changes because the repository's commits carry no "libxenvchan:" prefix).

## Symptom
V: When dom0 can't set up a vchan server, for example because it can't share more grant pages, qrexec-client crashes with SIGSEGV instead of failing with "Failed to start data vchan server". dom0-to-qube qrexec calls and `qvm-run` go through it.
V: The crash needs old heap data in the new structure; in the test, MALLOC_PERTURB_=165 stands in for it, and without it the same runs fail cleanly.

## Who and when
V: dom0 only: this package's libxenvchan. A domain hits the case when it reached its gntalloc page limit (kernel default 1024 pages) or its event channels run out.
X: The original report scenario in a Fedora qube (distribution libxenvchan, not this package).

## Cause
V: libxenvchan_server_init() allocates its structure with malloc() and sets only some fields before setting up the event channel and the shared pages. If one of them fails, libxenvchan_close() runs on the partly set structure: it frees xs_path, which only a later step sets (since upstream 3ab6ea992b0e), and it unmaps ring buffers that were never set, because the ring orders are already set.

## Change
V: One line in new patch 0630: allocate the structure with calloc(). xs_path and the buffers then start NULL; close_xs_srv() already returns on a NULL xs_path, and the unmap of a NULL buffer has no effect.
F/P: the PR's earlier version also zeroed the client structure and added NULL checks in libxenvchan_close(). Both were dropped: the client's error path already sets every field close() reads, and with calloc() the checks change nothing. Say this only if a reader of the old version would ask; never as "Changes in v2" (D2.9).
P: tracker note on the separate, unreported issue that neither init function sets the "blocking" flag.

## Why this design
V (one clause): the smallest change that leaves libxenvchan_close() as the one teardown for every partial state; it applies to plain upstream Xen too, and no longer depends on patch 0602.
X: upstream status beyond one clause. Fact if needed: the fix is not in upstream Xen, and Xen takes no patch without a real-name Signed-off-by, so it is not sent there by us.

## Verification (one or two visible sentences, folds per run)
V: Built as shipped: the official xen-4.19.6-7.fc41 source RPM plus this patch (as Patch0640, since 0630 is taken on release4.3; libxenvchan source is byte-identical between that stack and main), installed in a Qubes OS 4.3.2 dom0, with the failure forced for one qrexec-client process: shipped library SIGSEGV 3/3, patched clean failure 3/3, rebuilt without the patch SIGSEGV 3/3 again. Normal dom0-to-qube calls and a 5 MB transfer worked with each library.
V or F: main itself (Xen 4.22.0 with patch 0630) builds with rpmbuild in Fedora 41.
F: one fold per arm with the complete trace: PROOF_URL traces/run-before.log, run-after.log, run-reverted.log (each is about 15 lines).
P: environment details: nested QEMU/KVM lab, KSM on at L0 (irrelevant for a crash test), dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6; package hashes; scripts; build log lines; the namespace trick (/dev/null over /dev/xen/gntalloc gives ENOTTY, a real limit gives ENOSPC on the same path).
X: lab names, lane names, boot ids, the earlier proof from 12 Dec (superseded; it tested the old three-hunk version).

## Limitations
V (at most one sentence): the failure was forced for one process; dom0 was not driven to its real gntalloc limit.
P: the 4.22 package was built but not installed (no Qubes release runs Xen 4.22); Arch qubes build the same library without this patch, as with 0602.

## Kind and priority
V: tag stays [bug:mid]. Fact for the judge: no security impact demonstrated; the effect is a crash of the calling dom0 process when vchan setup fails.

## References
V: none required (no linked issue). X: QubesOS/qubes-core-qrexec#257 (ours, open, [bug:low]; a fallback that needs this fix to see NULL instead of a crash), unless the prose step decides one clause helps.

## Trailer
V: `Models used: finding by an unrecorded model, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by <council critics from the council record>, text by <the prose model>.` then `Written with AI assistance.` last.

## Proof
PROOF_URL: aws:/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-vmm-xen-w2/proof-for-publish/QubesOS__qubes-vmm-xen__224/ (README.md by Claude Opus 5.5; replaces proofs/QubesOS__qubes-vmm-xen__224 of 12 Dec, which describes the old three-hunk version).

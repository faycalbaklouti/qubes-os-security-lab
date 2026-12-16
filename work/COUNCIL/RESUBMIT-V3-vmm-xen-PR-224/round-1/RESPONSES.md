# Round 1 (plan) responses, author Claude Opus 5.5

Critic: GPT 6.3 Astra (1 valid critique, 4 blocking points). Second critic: none answered; the decision below rests on the source, not the vote.

## BLOCKING

1. munmap(NULL, n) is not "nothing" for a 1 MiB range. Accepted. On Linux munmap() unmaps whatever lies in [addr, addr+len); for the 64 KiB qrexec rings that range is below vm.mmap_min_addr (65536 on perf3bm), but a 1 MiB ring reaches above it, so option A's correctness depends on the process's address space. The fix moves to option B: calloc() in libxenvchan_server_init() and "buffer &&" in front of the two order checks in libxenvchan_close(), so close() unshares only buffers that were shared. In-page rings (order 10 and 11, below PAGE_SHIFT) stay skipped by the order check, and init_gnt_srv()'s out_ring path still resets the orders. The client calloc() stays out (unrelated "blocking" issue, tracker note).
2. The proof must cover the chosen revision. Accepted. B changes code, so the "after" arm runs again: the official xen-4.19.6-7.fc41 source RPM plus B as Patch0640, built in a Fedora 41 container, installed in the bare-metal Qubes OS 4.3.2 dom0 perf3bm (KSM off) under its LOCK. Arms: shipped (before), patched (after), stock rebuild (reverted); each with the gntalloc failure and an event-channel failure (/dev/null over /dev/xen/evtchn), 3 runs with and without MALLOC_PERTURB_=165, normal dom0-to-qube calls and a 5 MB transfer. A test-only LD_PRELOAD shim logs munmap() calls in the failing runs, to show that the patched close() no longer unshares buffers it never shared. Builds and runtime results are recorded separately. Arch: not built; see NON-BLOCKING 3.
3. Upstream first. Answered, not changed. Upstream Xen master (c80dd26f48, 15 Dec) still allocates with malloc() and still unmaps by order only, so there is nothing to backport. We can't send a patch (no real-name Signed-off-by, Stefano Stabellini on xen-devel, 15 Dec), and the user's standing rule keeps non-security Xen bug reports in our tracker. This PR was opened on 7 Dec and is being reworked, not newly submitted; patch 0630 sits in the "upstreamable" band so a maintainer can forward it. No user report exists; recorded in DECISION.md.
4. T1 omits the trace folds and proof link. Accepted: the body gets the bold "Testing and verification" fold with 3-5 sentences, the proof link and the decisive lines, per the 15 Dec standard.

## NON-BLOCKING

1. Keep init in libxenvchan_server_init(), drop the client hunk. Accepted (that's B).
2. "rebased with 0602 forever" overstated. Accepted; wording dropped from the plan. The guard lines can't be merged into one condition without changing the order check that in-page rings need.
3. Arch package. Checked the claim: Arch qubes built from this package's vm-archlinux target also run libxenvchan as a vchan server, and archlinux/PKGBUILD.in applies neither 0602 nor this patch. B's io.c hunk applies only on top of 0602, so adding it to Arch would need a second patch file. The PR's scope stays dom0, like 0602; the body states the limit, and Arch is a tracker note.
4. No test commit. Accepted.
5. Lead with the symptom. Accepted for the body.
6. Internal comparisons out of the text. Accepted.
7. Subject and [bug:mid] kept; no issue reference exists. Accepted. With B the subject stays "Fix libxenvchan crash when server init fails".

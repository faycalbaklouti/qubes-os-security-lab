# qubes-vmm-xen#224: libxenvchan crashes when a vchan server can't start

When dom0's qrexec-client can't get an event channel or its first shared page for a vchan server, it crashes with SIGSEGV instead of failing cleanly. Patch 0630 zeroes the vchan structure and skips unset ring buffers during cleanup. On 16 December 2026 the patch was built the way it ships and installed in a Qubes OS 4.3.2 dom0. The shipped library and a rebuild without the patch crashed, and the patched library failed cleanly. The full output is in [traces/](traces/).

The pull request is [QubesOS/qubes-vmm-xen#224](https://github.com/QubesOS/qubes-vmm-xen/pull/224). The branch tested is one commit on `main` `9b0525df4bcc`, tree `d2559619c6bf6a5df135fbdef484d079b324d393`. On 16 December it went on the PR as the signed commit `c37f36cf`, with that tree. On 18 December the PR was open, with no review.

## Result

Each failing cell is three runs of `qrexec-client -d work user:true`, with one Xen device made unusable for that process only.

| Check | stock | fix | revert |
|---|---|---|---|
| no gntalloc, heap filled | exit 139 x3 | exit 125 x3 | exit 139 x3 |
| no evtchn, heap filled | exit 139 x3 | exit 125 x3 | exit 139 x3 |
| either device, heap not filled | exit 125 x3 | exit 125 x3 | exit 125 x3 |
| cleanup unmaps 64 KiB rings | yes | no | yes |
| normal calls and a 5 MB transfer | ok, before and after | ok, before and after | ok before; see below |

The columns are the xen-libs package in dom0: "stock" is the shipped `4.19.6-7.fc41`, "fix" is the same source RPM with the patch, and "revert" is the same source RPM rebuilt without it. Exit 125 is qrexec-client reporting "Failed to start data vchan server", and exit 139 is the crash.

"Heap filled" means the runs set `MALLOC_PERTURB_=165`. It fills fresh heap memory with the byte 0x5a, as old data would in a process that has run for a while. Without it, the new structure comes from zeroed pages, and the crash stays hidden.

"Cleanup unmaps 64 KiB rings" is what a test-only LD_PRELOAD library logged: every munmap() call of the ring size made by qrexec-client in one more failing run. The shipped and rebuilt libraries call `munmap(0x5a5a5a5a5a5a5a5a, 65536)` twice for rings that were never shared, or `munmap((nil), 65536)` twice without `MALLOC_PERTURB_`. The patched library makes no such call.

`munmap((nil), 65536)` happens to do no harm for these 64 KiB rings: it covers only addresses below `vm.mmap_min_addr` (65536 in this dom0), where nothing can be mapped. For a ring of 1 MiB, the same call from a zeroed structure would cover addresses a process can map. So the patch tests the buffer pointer in cleanup as well as zeroing the structure.

In the reverted arm, the three closing qvm-run calls and the transfer hit "vchan connection timeout". Repeating the reverted run with fresh packages and a fresh qube reproduced the crashes, but the closing calls and transfer worked ([traces/run-reverted-rerun.log](traces/run-reverted-rerun.log)). The before arm, which ran the same crashes, also ended with working calls.

## What was built

All packages were built on 16 December 2026 with rpmbuild in a Fedora 41 container, from the official xen-4.19.6-7.fc41 source RPM. Its signature was checked with the Qubes OS 4.3 release key ([build/rpmK.txt](build/rpmK.txt)). The "after" build adds the patch file of the branch unchanged, as Patch0640, because the number 0630 is taken on 4.19.6-7. It applied with `--fuzz=0` after patch 0602.

The vchan library source and its header are the same blobs in Xen 4.19.6 and 4.22.0, and patch 0602 is the only patch in either stack that touches them. So the library code tested is the library code that `main` builds.

`main` was built in the same container. Its xen.spec.in was rendered for 4.22.0 with the source tarball from the RELEASE-4.22.0 tag, whose signature was checked with the repository's xen.org-key.asc. The result is in [build/main-build.txt](build/main-build.txt).

## How it was run

Qubes OS 4.3.2 ran in QEMU/KVM, with KSM on in the host and off in dom0. KSM doesn't matter here: a crash test depends on neither timing nor memory sharing. Its dom0 runs kernel 6.18.64-1.qubes.fc41 and Xen 4.19.6. The target is a throwaway qube named `work`, an AppVM of fedora-44-xfce with no net qube.

Each package set replaced the installed xen, xen-hypervisor, xen-libs, xen-licenses, xen-runtime and python3-xen packages. `rpm -V xen-libs` was clean in every arm. The official packages were put back at the end. `rpm -V` of the other packages shows the same six lines (a locally edited /etc/xen/xl.conf and directory modes) before the first swap and after the restore.

[scripts/t224.sh](scripts/t224.sh) runs each arm. It starts qrexec-client in a private mount namespace, with /dev/null mounted over one of the two Xen devices. The grant-sharing or event-channel call then fails. A domain that reached its gntalloc limit or ran out of event channels takes the same error path. Normal use is three `qvm-run --pass-io work 'echo ok'` calls and 5 MB piped through qvm-run, before and after the failing runs.

## Not covered

- No Qubes OS release runs Xen 4.22 yet, so the `main` package was built but not installed.
- The test made the devices unusable for one process, and didn't drive dom0 to its real gntalloc or event-channel limit.
- The client side of libxenvchan isn't changed. Fedora and Debian qubes use the libxenvchan of their distribution, and the Arch VM package applies neither this patch nor 0602.

## Files

| Folder | What it holds |
|---|---|
| [traces/](traces/) | the complete output of each arm, and of the second reverted run |
| [scripts/](scripts/) | the arm script, the swap script, the rerun, the munmap logger and both container builds |
| [build/](build/) | the patch file as built, the spec lines, RPM hashes, signature checks and build log lines |

These copies use short names for the qube and the test directory.

<!-- models: QubesOS/qubes-vmm-xen#224 -->
## Models used for each step of QubesOS/qubes-vmm-xen#224

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json after DEEP-ATTRIB: opened 7 Dec before session records exist; the earliest write-up is a Gemini review session, not the finder) |
| verification | Claude Opus 5.5 (L3-e2e-ipc, 12 Dec: the first version); Claude Opus 5.5 (this lane, 16 Dec: container builds of 4.19.6-7 patched and stock and of main 4.22.0, three arms plus a reverted rerun in a Qubes OS 4.3.2 dom0, munmap logging; transcript /srv/lanes/RESUBMIT-V3-vmm-xen/out.jsonl on aws2) |
| code | Claude Opus 5.5 (this lane, 16 Dec: patch 0630, its upstream-style message, the spec line and the commit message written again; writer gate pick while Fable 5.2 access is constrained; transcript /srv/lanes/RESUBMIT-V3-vmm-xen/out.jsonl on aws2). The PR's first version was by Claude Opus 5.5 (session 'PR for qrexec performance report', 7 Dec); nothing of it is reused verbatim except the PR's two server-side ideas |
| tests | none added: the repository has no unit tests; verified by building and installing the package |
| review | unknown: pre-posting review of the first version (attribution.json), GPT 6.3 Astra: plan round 1, 16 Dec (blocking, 4 points answered; option A replaced by B), GPT 6.3 Astra: patch round 2, 16 Dec (blocking, 3 points answered; guard order fixed), GPT 6.3 Astra: shape round 3, 16 Dec, VERDICT ship, tree d2559619, GPT 6.3 Astra: prose round (cut and reader), 16 Dec, clean |
| text | Claude Opus 5.5 (prose_writer.py, clean context, MODEL.txt claude-opus-5-5), cut-only edits by GPT 6.3 Astra, one run-count correction before the cut and the disclosure sentence by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 (this lane, 16 Dec: [bug:mid] kept; crash of the calling dom0 process, no security impact shown; the council critic GPT 6.3 Astra agreed with bug in rounds 1 and 2) |
<!-- /models: QubesOS/qubes-vmm-xen#224 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance: AI models found the bug, wrote the patch and this page, and ran the builds and dom0 tests, and no person checked a step by hand.

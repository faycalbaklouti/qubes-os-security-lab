# QubesOS/qubes-vmm-xen#224: libxenvchan crash when vchan server init fails

When dom0's qrexec-client can't get an event channel or its first shared page for a vchan server, it crashes with SIGSEGV instead of failing cleanly. The fix zeroes the vchan structure at allocation and skips unset ring buffers during cleanup.

On 16 Dec 2026 we built the fix as a separate patch, 0630, and installed the resulting package in a Qubes OS 4.3.2 dom0. On 24 Dec, at a maintainer's request, the same three lines moved into the existing patch 0602. We built and tested that version only on a build host.

The branch is one commit on `main` `9b0525df4bcc`, tree `b2f61ddb66776a95cb69c0ad196d1ad2f7fe89d1`. The 16 Dec record tested tree `d2559619c6bf6a5df135fbdef484d079b324d393`.

## The fix inside patch 0602 (24 Dec)

These tests ran on a Linux build host without Xen, not on Qubes OS.

| Check | main | this branch |
|---|---|---|
| The 64 patches of xen.spec.in on Xen 4.22.0, with rpm's flags and no fuzz | 64 apply | 64 apply |
| Patched Xen source compared with the 16 Dec branch | differs in init.c and io.c | no file differs |
| Package build in a Fedora 41 container | builds | builds |
| Built libxenvchan.so, server setup failing, perturbed heap, 3 runs | exit 139 x3 | exit 0 x3 |
| The same with a plain heap, 3 runs | exit 0 x3 | exit 0 x3 |
| Sanitizer test, 8 failing server setups | 5 crash in free() | 8 return NULL |
| Sanitizer test, 3 working server setups | all shared regions released | all shared regions released |
| Sanitizer test, 3 failing client setups | 3 return NULL | 3 return NULL |

 `diff -rq` found identical patched Xen 4.22.0 sources on this branch and the 16 Dec branch. The library that ran in dom0 on 16 Dec was built on Xen 4.19.6. Its `tools/libs/vchan` directory and `libxenvchan.h`, rebuilt here from the 4.19.6-7 release commit's patches plus the 16 Dec patch file, are byte for byte what this branch produces (`fold-20261224/source-identity.txt`).

Both package sets built, 16 RPMs each, from the tag RELEASE-4.22.0, whose signature was checked with the repository's xen.org-key.asc (`fold-20261224/build/README.txt`).

The build container test uses libxenvchan.so from each xen-libs RPM. `/dev/xen/gntalloc` is an empty file there, so opening it works, and `/dev/xen/evtchn` does not exist, so the event channel can't be opened. `srvinit.c` calls libxenvchan_server_init() with 64 KiB rings. "Perturbed heap" means the run had MALLOC_PERTURB_=165 set, which fills fresh heap memory with the byte 0x5a. Exit 0 means the program got NULL back, and 139 is the crash.

The sanitizer test builds the patched init.c and io.c with AddressSanitizer and UBSan, and links them with stand-ins for the Xen libraries that fail one setup step per run. With main's patches, three failing setups first unshare a buffer at `0xbebebebebebebebe` twice, and five end in a crash in free(), called from close_xs_srv(). With this branch none of that happens. The stand-ins also count shared regions: the three working setups, and the two that fail at the last step, release all three regions with both libraries.

The test files compile with `-Wall -Wextra -Werror`. The two Xen files don't: upstream code has 11 sign-compare warnings under `-Wextra`, on the same lines with and without the change, so those two are built with `-Wno-error=sign-compare`.

Patch 0602 keeps Marek's author line, date, subject and sign-off. A note under the sign-off gives a contact address and says what was added. The patch file is in `fold-20261224/`. `archlinux/PKGBUILD.in` doesn't list 0602, and the Arch source is the same with and without this branch.

## The fix as a separate patch, in dom0 (16 Dec)

We built patch 0630 the way the package ships. In dom0 we tested the shipped library, then the patched one, then a rebuild without the patch.

### Result

Each cell is three runs of `qrexec-client -d work user:true` with one Xen device made unusable for that process only.

| xen-libs in dom0 | gntalloc, perturbed heap | evtchn, perturbed heap | either device, plain heap | cleanup unmaps 64 KiB rings | normal calls, 5 MB transfer |
|---|---|---|---|---|---|
| shipped 4.19.6-7.fc41 (before) | exit 139 x3 | exit 139 x3 | exit 125 x3 | yes | ok, before and after |
| with this patch (after) | exit 125 x3 | exit 125 x3 | exit 125 x3 | no | ok, before and after |
| rebuilt without it (reverted) | exit 139 x3 | exit 139 x3 | exit 125 x3 | yes | ok before; see below |

Exit 125 is qrexec-client reporting "Failed to start data vchan server". Exit 139 is the crash. "Perturbed heap" means the run had MALLOC_PERTURB_=165 set. It fills fresh heap memory with 0x5a to mimic old data. Without it, the new structure comes from zeroed pages and the crash stays hidden.

"Cleanup unmaps 64 KiB rings" is what a test-only LD_PRELOAD library logged: every munmap() call of the ring size made by qrexec-client in one more failing run. The shipped and rebuilt libraries call `munmap(0x5a5a5a5a5a5a5a5a, 65536)` twice for rings that were never shared, or `munmap((nil), 65536)` twice without MALLOC_PERTURB_. The patched library makes no such call.

`munmap((nil), 65536)` happens to do no harm for these 64 KiB rings: it covers only addresses below `vm.mmap_min_addr` (65536 in this dom0), where nothing can be mapped. For a ring of 1 MiB, the same call from a zeroed structure would cover addresses a process can map. So the patch tests the buffer pointer in cleanup as well as zeroing the structure.

In the reverted arm, the three closing qvm-run calls and the transfer hit "vchan connection timeout". A second run of the whole reverted arm, on fresh packages and a fresh qube, gave the same crash results, and its closing calls and transfer worked (`traces/run-reverted-rerun.log`). The before arm, which ran the same crashes, also ended with working calls.

### What was built

All packages were built on 16 Dec 2026 with rpmbuild in a Fedora 41 container, from the official xen-4.19.6-7.fc41 source RPM. Its signature was checked with the Qubes OS 4.3 release key (`build/rpmK.txt`). The "after" build adds the branch's patch file unchanged, as Patch0640, because the number 0630 is taken on 4.19.6-7. It applied with `--fuzz=0` after patch 0602. The "reverted" build is the same source RPM with no change.

The vchan library source and its header are the same blobs in Xen 4.19.6 and 4.22.0, and patch 0602 is the only patch in either stack that touches them.

`main` itself was built in the same container too. Its xen.spec.in was rendered for 4.22.0 with the source tarball from the RELEASE-4.22.0 tag, whose signature was checked with the repository's xen.org-key.asc.

### How it was run

Qubes OS 4.3.2 ran in a QEMU/KVM VM with KSM on in the host and off in dom0. Its dom0 runs kernel 6.18.64-1.qubes.fc41 and Xen 4.19.6. The target is a throwaway qube named `work`, an AppVM of fedora-44-xfce with no net qube.

Each package set replaced the installed xen, xen-hypervisor, xen-libs, xen-licenses, xen-runtime and python3-xen packages. `rpm -V xen-libs` was clean in every arm. The official packages were put back at the end. `rpm -V` of the other packages shows the same six lines (a locally edited /etc/xen/xl.conf and directory modes) before the first swap and after the restore.

`scripts/t224.sh` runs each arm. It starts qrexec-client in a private mount namespace, with /dev/null mounted over one of the two Xen devices. The grant-sharing or event-channel call then fails. A domain that reached its gntalloc limit or ran out of event channels takes the same error path. Normal use is three `qvm-run --pass-io work 'echo ok'` calls and 5 MB piped through qvm-run, before and after the failing runs.

## Not covered

We didn't reinstall the package in dom0 after moving the fix into 0602. No Qubes OS release runs Xen 4.22 yet, so the `main` package was built but not installed. The test made the devices unusable for one process and didn't drive dom0 to its real gntalloc or event-channel limit. The client side of libxenvchan isn't changed. Fedora and Debian qubes use their distribution's libxenvchan, and the Arch VM package applies neither this patch nor 0602.

## Files

- `traces/`: the complete output of each arm, and of the second reverted run.
- `scripts/`: the arm script, the swap script, the rerun, the munmap logger and both container builds.
- `build/`: the patch file as built, the spec lines, RPM hashes, signature checks and build log lines.
- `fold-20261224/`: the 24 Dec record. It has the patch application logs, the source comparison, the sanitizer test with its output for both libraries, the container build script with its log lines and RPM hashes, and the library run.

These copies use short names for the qube and the test directory.

<!-- models: QubesOS/qubes-vmm-xen#224 -->
## Models used for each step of QubesOS/qubes-vmm-xen#224

From the transcripts and records, refusal fallbacks included.

<details><summary>Per-step model list</summary>

| Step | Model |
|---|---|
| finding | unknown (opened 7 Dec before session records exist; the earliest write-up is a Gemini review session, not the finder) |
| verification | Claude Opus 5.5 (12 Dec: the first version) |
| verification | Claude Opus 5.5 (16 Dec: container builds of 4.19.6-7 patched and stock and of main 4.22.0, three arms plus a reverted rerun in a Qubes OS 4.3.2 dom0, munmap logging) |
| verification | Claude Fable 5.2 (24 Dec: the form inside patch 0602: patch application without fuzz, source comparison with the 16 Dec branch, sanitizer test, Fedora 41 container builds of main and the branch, run of the built library; nothing on Qubes OS) |
| code | Claude Opus 5.5 (16 Dec: patch 0630, its upstream-style message, the spec line and the commit message written again; writer gate pick while Fable 5.2 access is constrained). The PR's first version was by Claude Opus 5.5 (7 Dec); nothing of it is reused verbatim except the PR's two server-side ideas |
| code | Claude Fable 5.2 (24 Dec: the same three lines moved into patch 0602 with a note under the sign-off, patch 0630 and its spec line removed, commit message written again) |
| tests | none added: the repository has no unit tests; verified by building and installing the package (16 Dec). 24 Dec: none added to the repository (it has no unit tests); the sanitizer test is on the proof page |
| review | unknown: pre-posting review of the first version; GPT 6.3 Astra: plan round 1, 16 Dec (blocking, 4 points answered; option A replaced by B); GPT 6.3 Astra: patch round 2, 16 Dec (blocking, 3 points answered; guard order fixed) |
| review | GPT 6.3 Astra: shape round 3, 16 Dec, VERDICT ship, tree d2559619; GPT 6.3 Astra: prose round (cut and reader), 16 Dec, clean |
| review | 24 Dec: GPT 6.3 Astra: plan round 1 (blocking, 4 points answered); Gemini 4 Neon: patch round 2 (blocking, 2 points: the missing build record, added; the commit author address, left for a later decision). GPT 6.3 Astra answered that round with two sentences and no verdict, which does not count as a review |
| review | 24 Dec: GPT 6.3 Astra: shape round 3, VERDICT ship, tree b2f61ddb66776a95cb69c0ad196d1ad2f7fe89d1; GPT 6.3 Astra: prose round for the description (8 cuts, reader clean); reply rounds (cuts, reader clean) |
| text | Claude Opus 5.5 (clean context), cut-only edits by GPT 6.3 Astra, one run-count correction before the cut and the disclosure sentence by Claude Opus 5.5 (16 Dec) |
| text | Claude Fable 5.2 (24 Dec: PR description, replies and the 24 Dec section of the proof page), cut-only edits by GPT 6.3 Astra |
| kind judgement | Claude Opus 5.5 (16 Dec: [bug:mid] kept; crash of the calling dom0 process, no security impact shown; the GPT 6.3 Astra critic agreed with bug in rounds 1 and 2); the title tag became [bug:low] after the maintainer's review of 22 Dec ("far from bug:mid"); not re-judged on 24 Dec |
</details>
<!-- /models: QubesOS/qubes-vmm-xen#224 -->

Written with AI assistance: AI models found the bug, wrote the patch and this page, and ran the builds and tests, and no person checked a step by hand.

# FACTS: QubesOS/qubes-vmm-xen#224 (revision of 16 Dec 2026)

For the prose writer: write the PR body from these facts and the final diff only. Place: V visible, F inside the bold "Testing and verification" fold, T in a plain trace fold, P proof page only, X leave out. No headings. The repository's own bodies are one to three plain sentences.

## Title
V (title, not body): `Fix libxenvchan crash when server init fails [bug:mid]`. It is the commit subject plus the tag.

## Symptom
V: qrexec-client in dom0 can crash with SIGSEGV when it can't set up a vchan server, instead of failing with "Failed to start data vchan server". qvm-run and other dom0-to-qube qrexec calls go through it.
V: This happens when setting up the event channel or sharing the first ring page fails, for example when dom0 can't share more grant pages or has no event channel left.

## Cause
V: libxenvchan_server_init() allocates its structure with malloc(). On that error path libxenvchan_close() runs on the partly set structure. The ring orders are already set, so it unshares ring buffers that were never set. It also frees xs_path, which only the last init step sets.
X: the init function names beyond these two, the Fixes: commit ids (they are in the patch file).

## Change
V: New patch 0630, applied after 0602: libxenvchan_server_init() allocates the structure with calloc(), and libxenvchan_close() unshares a ring buffer only if it is set. Three changed lines.
V or X (the writer decides): the client init is unchanged, because it sets every field close() reads before its first failure exit.
X: earlier versions of this PR, "v2", what changed since the PR was opened.

## Why this design
V (one clause at most): calloc() alone isn't enough, because close() would still unmap the ring-size range at address 0, and a ring of 1 MiB reaches above the lowest address a process can map. The buffer test sits after the order test because the client path still leaves the buffers unset.
X: upstream status, except this fact if needed: upstream Xen master (15 Dec 2026) still has both problems.

## Verification
F (3 to 5 plain sentences): The patch was built the way it ships: the official xen-4.19.6-7.fc41 source RPM plus this patch file (as Patch0640, because 0630 is taken there), and the same source RPM rebuilt without it. The vchan library code is identical in that patch stack and in main's 4.22.0 stack. Each package set was installed in turn in a Qubes OS 4.3.2 dom0 (a nested lab), and qrexec-client was run with /dev/xen/gntalloc or /dev/xen/evtchn made unusable for that process only. With MALLOC_PERTURB_=165 the shipped and the rebuilt library crashed in all 6 runs each (3 per device), and the patched library failed cleanly in all 6. Normal qvm-run calls and a 5 MB transfer worked with every library. main itself (Xen 4.22.0 with patch 0630) was built the same way, and the build succeeded.
F: one sentence of limits: the failure was forced for one process, not by a real gntalloc or event-channel limit, and the 4.22 package was built but not installed.
F: proof link PROOF_URL (full traces, scripts, hashes).
T (decisive lines, one plain fold, verbatim from the proof page traces):

```
$ unshare -m sh -c 'mount --bind /dev/null /dev/xen/gntalloc && MALLOC_PERTURB_=165 /usr/lib/qubes/qrexec-client -d work user:true'
-- xen-libs-4.19.6-7.fc41.x86_64
   /dev/xen/gntalloc unusable, env 'MALLOC_PERTURB_=165', 3 runs, exit codes: 139 139 139  (125 = clean failure, 139 = SIGSEGV)
      munmap(0x5a5a5a5a5a5a5a5a, 65536)
      munmap(0x5a5a5a5a5a5a5a5a, 65536)
-- xen-libs-4.19.6-7.fc41.rv3b224.x86_64 (this patch)
   /dev/xen/gntalloc unusable, env 'MALLOC_PERTURB_=165', 3 runs, exit codes: 125 125 125  (125 = clean failure, 139 = SIGSEGV)
      2026-12-16 05:23:23.348 qrexec-client[1815169]: qrexec-client.c:401:main: Failed to start data vchan server
```
(The munmap lines come from a test-only LD_PRELOAD logger; say so in one clause if they're shown.)
P: the evtchn rows, the runs without MALLOC_PERTURB_ (exit 125 in every arm), the reverted arm, the rerun of the reverted arm after its closing calls timed out once, rpm -V details, KSM (on at the lab's host, off in dom0), kernel and Xen versions, hashes, scripts.

## Who is affected
V: dom0 only, through this package's xen-libs. Like 0602, the patch is not in archlinux/PKGBUILD.in.
X: Fedora and Debian qubes (they use their distribution's libxenvchan).

## Kind and priority
Title tag [bug:mid] (unchanged). No security impact was shown: the effect is a crash of the calling dom0 process when vchan setup already failed. Nothing in the body about security.

## References
None: no linked issue, no Fixes line in the body.

## Trailer
The lane adds the last line itself after the writer; the writer leaves it out.

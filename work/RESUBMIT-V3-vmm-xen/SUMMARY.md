# SUMMARY: RESUBMIT-V3-vmm-xen (16 Dec 2026)

Lane model: Claude Opus 5.5 (anthropic/claude-opus-5-5, PI_MODEL=claude-opus-5-5); the writer gate ran this Fable lane on Opus 5.5 while Fable 5.2 access is constrained. Transcript: /srv/lanes/RESUBMIT-V3-vmm-xen/out.jsonl on aws2.

| PR | keep or rewrite | commits | diff before and after (git diff --shortstat origin/main) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-vmm-xen#224](https://github.com/QubesOS/qubes-vmm-xen/pull/224) | rewrite (pr-revision) | 1 (the repository has no unit tests, so no test commit) | 2 files changed, 82 insertions(+) -> 2 files changed, 57 insertions(+); code lines in the patch 4 -> 3 | 4.19.6-7 patched and stock and main 4.22.0 built in a Fedora 41 container; before, after, reverted and a reverted rerun in a Qubes OS 4.3.2 dom0 | proof-for-publish/QubesOS__qubes-vmm-xen__224/ | JUDGE-QUEUE/items/RESUBMIT-V3-vmm-xen-PR-224.json |

## What changed and why

The PR fixed a dom0 qrexec-client crash when a libxenvchan server can't be set up: libxenvchan_close() unshares ring buffers and frees an xs_path that were never set. The revision keeps calloc() in libxenvchan_server_init() and a buffer test after each order test in libxenvchan_close(), and drops the client-init calloc() (its error path already sets every field close() reads). Council round 1 showed that calloc() alone (the 15 Dec rework's version) still makes close() unmap the ring-size range at address 0, which a 1 MiB ring takes above vm.mmap_min_addr. Round 2 found that a buffer-first test would read an uninitialized pointer on the client path, so the order test comes first. Shape round 3: ship, tree d2559619c6bf6a5df135fbdef484d079b324d393, head 1afbc3f7784ebd3bd31679bad63265614ccf710d (re-dated from 680c6173, same tree).

## Results (nested Qubes OS 4.3.2 dom0, Xen 4.19.6, KSM off in dom0 and on at the lab's host)

| xen-libs | MALLOC_PERTURB_=165, gntalloc and evtchn | no MALLOC_PERTURB_ | ring-size munmap in cleanup | normal calls and 5 MB |
|---|---|---|---|---|
| official 4.19.6-7 | 139 x6 | 125 x6 | yes | ok |
| with the patch | 125 x6 | 125 x6 | none | ok |
| rebuilt without it | 139 x6 (and again in the rerun) | 125 x6 | yes | timed out once at the end of the first run, ok in the rerun |

main (Xen 4.22.0 with 0630 after 0602) builds, both patches at --fuzz=0.

## Model record

| step | model |
|---|---|
| finding | unknown (attribution.json after DEEP-ATTRIB) |
| verification | Claude Opus 5.5 (L3-e2e-ipc, 12 Dec); Claude Opus 5.5 (this lane: builds, arms, munmap logging) |
| code | Claude Opus 5.5 (this lane: patch 0630, spec line, both commit messages, written again) |
| review | unknown (pre-posting review of the first version); GPT 6.3 Astra (plan, patch, shape and prose rounds of this lane) |
| text | Claude Opus 5.5 (prose_writer.py, clean context); cuts by GPT 6.3 Astra; one run-count fix and the disclosure by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 (this lane: [bug:mid] kept) |

No refusal fallback answered any step (council logs show gpt-6.3-astra for every critic; prose_writer MODEL.txt claude-opus-5-5).

## Warnings answered

- style-check on the embedded patch message: prefix 'libvchan:' and the two 'Fixes:' trailers are Xen's conventions for a patch file, as in 0602 and the PR's first version.
- style-check on the proof README, W11 on "The branch tested is one commit on main ... tree ...": the line exists to name the tested tree and base exactly.
- Commit message, PR body, title, shape: 0 failures, 0 warnings.

## Deviations and notes for the judge

- The text council ran under the item id RESUBMIT-V3-vmm-xen-PR-224-body: council.py caps an item at three rounds, and plan, patch and shape used them. A refused round-4 call ran no critics and left no folder.
- perf3bm's LOCK was held by another lane's idle hold loop for 6.5 h; aws3 and aws4 didn't answer ssh, so the arms ran in the nested lab e2e1-lab2. lab2's SWAP.log END line of the first run said "rpm -V clean"; a correction note there says the six non-xen-libs rpm -V lines predate the run and are unchanged.
- The earlier rework RESUBMIT-CODE-vmm-xen-w2 (15 Dec) left no queue item; its transcript is on the host reached as aws4 and couldn't be read, so none of its code is reused. Its tracker note libxenvchan-blocking-unset.md still holds.
- New tracker note: tracker-notes/arch-libxenvchan-unpatched.md (the Arch VM package applies neither 0602 nor 0630).
- No duplicate: docs/submissions.md lists #224 once; no other open PR covers it; JUDGE-QUEUE had no item for it.
- Cleanup: throwaway qube e2e-rv3x224-work removed on perf3bm and on lab2, staging dirs removed, official xen 4.19.6-7 packages installed on lab2; no VM of this lane is left.

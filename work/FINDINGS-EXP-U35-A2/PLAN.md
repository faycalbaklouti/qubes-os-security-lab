# Plan: publish the EXP-U35 audit in the tracker (FINDINGS-EXP-U35-A2)

Writer: Claude Opus 5.5 (the writer gate moved this lane from Fable 5.2, family.note). Base: tracker 7a81f735. Nothing here goes to another project; the output is docs.patch for our own tracker.

## Problem

The audit of the VirtIO-GPU stack (qubes-virtgpu-host, rutabaga_gfx, virglrenderer) has one security finding, five bugs, a packaging note, a dropped duplicate, corrections and clean checks, and only the finding 7 fix proof is public. The earlier lane's patch was lost, and most raw logs were lost from the lab host too. They survive on aws2: the finder's in its out/ folder, the verifier's in the review lane's copy (sizes match the verifier's own listing).

## Options

1. One advisory for finding 7, one audit notes page for the rest, one proof folder per finding or tested claim (the earlier lane's layout, which its council round 7 passed).
2. Fold the logs into the audit page as text blocks, no new proof folders. Shorter, but it breaks the tracker's rule of raw logs in proofs/ and makes the page unreadable.
3. One advisory per finding, including the bugs. Against the 04 folder's README ("A finding is listed here only if it is a security issue ... Other findings go on the notes page of their audit").

Choice: option 1. The tracker owner's preference is on record: the 04 README and the qubes-mcp notes page (exp-u43) use exactly this split, and advisory 10 shows the advisory shape (grounds, why, Am I affected, workaround, how to check a fix, fix state, evidence).

## Decisions

- Advisory `advisories/04-community-projects/11-MEDIUM-virglrenderer-amdgpu-gem-blob-size.md`, sec:mid. It reuses `proofs/virgl__virglrenderer__amdgpu-gem-blob-size/` and changes nothing in it. The fix state cites the RFC mail of 16 Dec and `advisories/UPSTREAM-STATUS.md`, which records it.
- "Am I affected?": three numbered checks (AMD GPU, library, VMM option), each run today. The logs go into a small folder `virgl__virglrenderer__amdgpu-blob-size-exposure-checks/`. It holds the self-checks, not a second record of the bug.
- New proof folders: `QubesOS__qubes-virtgpu-host__xen-grant-lifetime` (finding 1), `magma-gpu__rutabaga_gfx__cross-domain-guest-commands` (2 to 4, one harness), `virgl__virglrenderer__amdgpu-shmem-null-deref` (5 and the !1651 duplicate), `virgl__virglrenderer__1.3.0-missing-drm-fixes` (6), `QubesOS__qubes-virtgpu-host__fuzzing-2026-12-14`, `QubesOS__qubes-virtgpu-host__no-preview-packages`.
- Raw files are byte for byte apart from one scrub map: host names to the publisher's names (lab host, bare-metal host 2, nested-lab dom0), lane paths to `<work>`, lane names to plain words, qube names to role names. Lowercase `exp-u35` stays where it is a string inside a program or input that ran. Fuzzer inputs are published as hex dumps with SHA256SUMS, because `.bin` files would go to LFS.
- Each README says where a file came from when that isn't obvious. That covers the verifier's dom0 script, which survives only in its session record, and the rutabaga 0.1.90 log, whose header line names 0.1.85.
- Verdicts: the later, stricter verdict wins and the page says where (finding 4 mechanism, the finding 7 VMM list, finding 2 memory figures not stated because KSM was on).
- Current state checked today (heads, code state of findings 2 to 7, repositories, packages) and dated on the pages.
- No leads section on public pages: the two unverified leads go to SUMMARY.md, as the earlier council decided.
- Council: prose rounds on the Markdown part of docs.patch. Logs and scripts are evidence and must not be cut. Author anthropic/claude-opus-5-5, one critic of another family per round, at most three rounds.

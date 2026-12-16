**Resolved 2026-12-16 ~07:50 UTC:** the orchestrator granted round 5, which said ship on tree 4bff1561; proof re-run on that tree and item queued (SUMMARY.md).

# HOLD: mirage/shared-memory-ring#46 (RESUBMIT-V3-mirage-shared-memory-ring-PR-46)

Held at 2026-12-16 after the granted round 4. The shape round on tree 3329fc1e2954d40ac96a0a704bcac8cbd65c24e5 said **shrink** again, so, as the resume note asks, I applied only the removals it named, re-ran the tests and stopped. Nothing was queued.

## Round 4 (shape, GPT 6.3 Astra): two blocking removals, both applied

1. `lib/ring.ml:134`: `let idx_mask = if Sys.int_size > 32 then Int64.to_int 0xffff_ffffL else -1` became `let idx_mask = Int64.to_int 0xffff_ffffL`. `Int64.to_int` takes the value modulo 2^31 on 32-bit platforms, which gives -1 there (the removed branch's value). On 64-bit it is 0xffffffff, as before, so the behaviour is unchanged on 64-bit. Not compiled on a 32-bit switch.
2. In the fix commit's message, the sentence "Then a ring also keeps working after 2^32 requests, when the shared indices wrap and ours keep counting." was deleted. The notification comparisons still use plain subtraction, so the claim went beyond the fix.

Record: /srv/lanes/council/RESUBMIT-V3-mirage-shared-memory-ring-PR-46/round-4/ (critique, SUMMARY.md, RESPONSES.md).

## New tree (no shape round of its own yet)

| | |
|---|---|
| tree | `4bff1561946893a26355b72c462ebe8cc461e6b9` |
| head | `d3dfeaf00ffaa65daa27a633a674c002a3a4c79c` |
| commits | `11f3774` test: fail lwt_test when a test case fails (unchanged); `d45e674` Ring.Rpc: reject impossible producer indices from the peer; `d3dfeaf` test: check that Ring.Rpc rejects invalid producer indices |
| base | main `8278e6ea61c49438831ec1a18793eb9fc3d81c67` |
| shortstat vs main | 3 files changed, 64 insertions(+), 15 deletions(-) (same as tree 3329fc1e; 1 line differs) |
| PR head seen | `7b0bbbc2c1129284c507af2135be08cf0d712c35` (snapshot 2026-12-16T06:16Z, no reviews, no comments) |
| bundle | PR-46/round4/shared-memory-ring-46-r4.bundle (prerequisite 8278e6ea, ref `r4`); author and committer faycalbaklouti noreply, unsigned, no trailers |

Tests on the new tree (aws2, OCaml 64-bit, `dune runtest`): exit 0 at each of the three commits. The three arms on the new tests: head exit=0 (3/3), main lib exit=1 (2 errors), fix reverted exit=1 (2 errors). Log: PR-46/round4/three-arms.txt. style-check: 0 FAIL. The shape check has two WARNs, size (37 non-test lines) and old-tests (8 lines), with the same reasons as round 3 (SUMMARY.md).

## What the orchestrator needs to decide

- **Shape round on 4bff1561.** The tree changed after round 4, and the rules want the last shape round on the exact tree that ships. Round 5 needs a `GRANT-ROUND-5` (council.py allows up to round 4 with grants only).
- **Proof binding.** The unit, wrap and live firewall runs in proof-for-publish/mirage__shared-memory-ring__46-v3/ ran on head 1b71ab7b (tree 3329fc1e). On 64-bit the removed line gives the same value, so the built code computes the same mask. Still, the rules want the proof to bind the shipped tree: either rebuild the firewall from d3dfeaf and repeat the live runs on perf2bm, or accept the argument in writing.
- **Text to fix before prose_writer.py.** FACTS.md, the draft body.md and proof-README.md report the in-process wrap run (main FAIL at the wrap, branch OK). That is an observed fact and can stay with its scope ("in one process, without Xen"). No text may say the ring keeps working after 2^32 requests in general: notifications across the wrap are not fixed (tracker note). The disclosure sentence and the commit list in push.md must name the new commits.
- palainp's last word on #45 (2026-12-15 13:17 UTC) agreed that the other end controls the shared value, so the problem can be triggered well before 2^32 packets. We answered at 16:27 UTC. #46 has no comments. The revision answers his point (the fix bounds the distance whatever the peer writes) and leaves the notification wrap open as a tracker note.

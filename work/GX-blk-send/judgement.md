# GX-blk-send: clarity and maintainer-view judgement (12 Dec 2026)

Judge: separate lane, did not write the kits (GX-blk wrote them). Read as a busy xen-devel/linux-block
maintainer (Roger Pau Monné, Juergen Gross, Jens Axboe).

## Technical checks

| Check | Result |
|---|---|
| torvalds/linux master | still `c7e6e95444f8` (fetched 12 Dec); no commit after it touches xen-blkfront.c or xen-blkback/ |
| linux-next, xen/tip.git (all branches), block for-next | see "Upstream trees" below |
| `git am` of the final texts on `c7e6e95444f8` | clean, 3 commits, 15+/1- in 2 files; diffs byte-identical to the tested ones |
| checkpatch (`--no-tree`) | only "Missing Signed-off-by" (intended); Fixes ids resolve in a full clone |
| Fixes subjects vs git | `c31ecf6c126d ("xen/blkfront: Fix crash if backend doesn't follow the right states.")`, `b94e4b147fd1 ("xen/blkfront: don't trust the backend response data blindly")`, `464644113077 ("xen/blkback: fix disconnect while I/Os in flight")` all match `git log -1` |
| blkback Fixes target | `git blame`: both `ring->active = true` in `xen_blkif_alloc_rings()` and the `if (!ring->active) continue` in `xen_blkif_disconnect()` come from 464644113077 (Juergen Gross), so Fixes and Cc are right |
| `Signed-off-by:` | none anywhere; each patch and the cover say why below `---` / in the body, ask a maintainer to take it over, and disclose AI assistance |
| get_maintainer.pl (`--no-git-fallback`) on master | blkfront: Roger, Juergen, Stefano, Oleksandr, Jens, xen-devel, linux-block. blkback: Roger, Jens, xen-devel, linux-block. Kit lists match, plus blamed-commit authors (Jan Beulich on blkfront, Juergen on blkback). Konrad (oracle, bounces), Bob Liu (oracle, gone) and Arianna Avanzini (only blamed for the dropped blkback 2/2) are left out. |
| security@xenproject.org | not used. GX-SHARED.md treats these as ordinary RFC bug fixes for the public lists; user standing rule "all public ... no embargo". |

## Maintainer-view review of the code

- blkfront 1/2 (`if (info->nr_rings) return -EBUSY;` at the top of `talk_to_blkback()`): every legitimate
  caller reaches it with no rings (first connect; `blkfront_resume()` runs `blkif_free()` first, which zeroes
  `nr_rings`; earlier error paths call `blkif_free()`), and `negotiate_mq()` already asserts the same thing with
  a BUG_ON. So the check only turns that BUG_ON into an error return. Smallest general fix; nothing issue-shaped.
- blkfront 2/2 (`case BLKIF_STATE_ERROR: return;` in `blkfront_connect()`): matches the existing CONNECTED and
  SUSPENDED early returns in the same switch. The error state was added by the Fixes commit, which missed this
  switch. Fine.
- blkback (move `ring->active = true` to the success path of `read_per_ring_refs()`): the `fail:` path there frees
  `pending_free`, and `xen_blkif_map()` unmaps its ring on failure (irq is only set on success), so skipping an
  inactive ring in `xen_blkif_disconnect()` leaks nothing (kmemleak 0 in the test). The XSA-544 `put_device()` sits
  after the per-ring loop and still runs. A 1-line move, no new state.

## Clarity judgement and what changed

The kits were already clear: each commit message says what breaks and who can trigger it in the first
paragraph, the verbatim unpatched trace sits below `---`, and the untested scope is stated. Changes made:

1. `<PROOF_URL>` replaced by commit permalinks in the tracker (`b28570cd`): the cover links the folder README;
   each patch links its own record, so a reviewer lands on the matching trace.
2. Cover letter: the 11-line testing paragraph split into two (setup, then result), and the one prose line over
   72 columns reflowed.
3. Honesty fix (cover and blkback): the "patched" test kernel also carried other RFC fixes (blkfront pair,
   netfront, netback, x86/xen, gntalloc) in other files; one sentence now says so instead of implying a kernel
   with only this series.
4. blkfront 2/2: "the same two \"disabled\" lines" was ambiguous (only one says disabled) -> "the same first two
   lines"; added "Resume after save/restore was not exercised" to match 1/2.
5. blkback: shortened the inline comment on the xenstore-write command line.

6. blkback: added a short note below `---` that the patch is against Linus' tree and that its first hunk
   needs a context fix on xen/tip.git `linux-next` (see "Upstream trees").

## Upstream trees (fetched 12 Dec)

| Tree | blkfront 1/2 | blkfront 2/2 | blkback |
|---|---|---|---|
| torvalds master `c7e6e95444f8` | applies | applies | applies |
| xen/tip.git `linux-next` `1c440400250c` | applies | applies | fails: context line `ring->st_print = jiffies;` removed by ba32fc11f07e ("xen-blkback: Remove statistics logging on console") |
| linux-next `b9e6e52465c9` | applies | applies | fails (same reason) |
| block `for-next` | no blk-xen changes after the base | | |

None of the three bugs is fixed in any of these trees (the only new blk-xen commits are four blkback
statistics/leak changes in xen/tip). xen/tip `linux-next` does not yet carry XSA-544, so it differs from master in
both directions; the tested base stays master, and the blkback mail says how it conflicts.

Left as is: subjects, Fixes tags, code, the anonymity note, the per-patch traces (each is the 5-9 lines that prove
the claim). The proof folder README was written for this send (`proofs/linux__xen-blk__e2e-2026-12-12/README.md`);
staged copies of the GX-blk proof had internal lane names removed and VM machine-ids scrubbed (GX-blk originals
untouched).

Verdict: SEND both (blkfront 0/2..2/2 threaded; blkback standalone).

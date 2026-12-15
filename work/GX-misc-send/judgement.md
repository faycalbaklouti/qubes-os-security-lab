# GX-misc-send: priority, maintainer-view and clarity judgement

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9819d1d20ec353b69f10bbe24ce3631bcb0b5dbf/proofs/linux__xen-gntalloc-x86__e2e-2026-12-12/README.md

Checks done for both patches (12 Dec, ~16:00Z):
- torvalds/linux master is still `c7e6e95444f8` (`git ls-remote`); `git apply --check` passes on master's files.
- `Fixes:` ids verified on GitHub: `dd3140588d95` "xen-gntalloc: Userspace grant allocation driver" (2011),
  `e93ec87286bd` "x86/xen: allow larger contiguous memory regions in PV guests" (2025, Juergen Gross).
- checkpatch `--no-tree`: 0 errors; only "unknown commit id" (no tree) warnings.
- `scripts/get_maintainer.pl --no-git` from master matches the kits' recipients. No known-bouncing address
  (konrad.wilk@oracle.com is the only one on record; not listed). No security@xenproject.org.
- No `Signed-off-by:` trailer; anonymous RFC note, AI disclosure, untested scope, verbatim before/after and the
  proof permalink are below `---`.
- Lore search could not be run (lore.kernel.org answers with a bot challenge); the code on master is unchanged.

## xen/gntalloc: MAIL ([bug:low]-level functional fix)

Real, reachable bug in a driver Qubes uses for every qrexec vchan; leak + count wrap shown live on bare metal with
an unmodified driver, gone with the patch, normal use unchanged. Needs grant-table exhaustion (or alloc_page()
failure), so low priority and no security claim, but it is a plain correctness fix with a clear reproducer.
Maintainer view: smallest fix (queue the gref only once granted, free directly on failure); no wider rework needed.

Text changes:
- Commit message: "every later GNTALLOC_IOCTL_ALLOC_GREF on the system fails ... until reboot" ->
  "from then on every IOCTL_GNTALLOC_ALLOC_GREF in the domain fails" (wrong ioctl name; "system" and "until
  reboot" were imprecise). The corrected count explanation (each failure undercounts by one; wraps once failures
  outnumber the grefs in use) was already there.
- Below `---`: the test raised the module's `limit` to 20000; without saying so a reader would wonder how a
  10000-ref request got past the upstream default of 1024. Added. Added one line that no security impact is
  claimed and why. Reflowed. Proof link points at the gntalloc README.

## x86/xen discontig frames: MAIL, labelled latent in the first line

Skeptical case for holding: no in-tree caller can trigger it (only caller that grows the array,
xen_swiotlb_alloc_coherent(), stays <= MAX_PAGE_ORDER = 10; the boot-time call at mmu_pv.c:875 runs before
discontig_frames_dyn is set, so it can't race), the test needed a kallsyms module, and Xen refused the exchange.

Why it is still worth one mail: it is an obvious, by-inspection bug in code added in 2025 by the maintainer who
would take it, the fix is 1 line (+ comment) with zero risk, and a latent wrong-order free_pages() becomes memory
corruption the day someone adds a caller with a larger region. Holding it in the tracker means nobody fixes it.
The cost to maintainers is reading a 2-line patch whose first body line says it's latent, so they can decide in
seconds. This is routine kernel practice for latent fixes and makes no impact claim.

Text changes:
- First body line now: "This is a latent bug: no in-tree caller can hit it today (see below)." The duplicate
  "No in-tree caller hits this today." further down was removed and the paragraph reflowed (checkpatch had flagged
  an over-long line after the edit).
- Below `---`: "Since nothing hits the bug today, stable is not Cc'd." (Fixes: kept because it is accurate.)
- Proof link points at the x86/xen README.

Both are sent as separate single-patch threads (independent fixes, different maintainer sets).

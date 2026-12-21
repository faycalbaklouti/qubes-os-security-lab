# Findings for Chunk X44-0271

## LEAD X44-0271-01 | xen/arch/x86/cpu/mcheck/mctelem.c:541 | [code-note] duplicate mctelem_ack() during active consume_oldest_begin..end steals reader refcnt causing UAF and BUG_ON

Classification: `code-note` (memory-safety defect, **not** a security issue under the Qubes OS threat model because only `dom0` can invoke `do_mca()`).

### Path

1. Dom0 invokes `__HYPERVISOR_mca` (`xen/include/hypercall-defs.c:294`, PV-only) -> `do_mca()` (`xen/arch/x86/cpu/mcheck/mce.c:1337`).
2. `xsm_do_mca(XSM_PRIV)` (`mce.c:1362`) passes for `dom0` (`is_control_domain(current->domain)` in `xen/include/xsm/dummy.h:613-617,98`).
3. Dom0 vCPU A calls `do_mca(XEN_MC_fetch)` without `XEN_MC_ACK` (`mce.c:1400-1425`):
   - `mctelem_consume_oldest_begin(which)` (`mctelem.c:504-520`) takes `processing_lock`, moves committed entries onto `mctctl.mctc_processing_head[target]`, calls `mctelem_processing_hold(tep)` (`mctelem.c:308-315`) which increments `tep->mcte_refcnt` (from `1` to `2`), and drops `processing_lock`.
   - `do_mca()` reads `mcip = mctelem_dataptr(mctc)` (`mce.c:1410`) and copies `sizeof(struct mc_info)` bytes to dom0 with `copy_to_guest()` (`mce.c:1412`) while holding no lock.
4. Concurrently, dom0 vCPU B calls `do_mca(XEN_MC_fetch | XEN_MC_ACK)` (`mce.c:1393-1398`) -> `mctelem_ack(which, cookie)` (`mctelem.c:531-544`) twice with `fetch_id = COOKIE2ID(tep)` (obtainable from a previous un-acked `XEN_MC_fetch` of the same head entry) before vCPU A reaches `mctelem_consume_oldest_end(mctc)` (`mce.c:1421`).
5. Both `mctelem_ack()` calls match `tep == mctctl.mctc_processing_head[target]` (`mctelem.c:541`) and call `mctelem_processing_release(tep)` (`mctelem.c:320-331`).
6. The second `mctelem_ack()` drops `tep->mcte_refcnt` to `0`, transitions `tep` to `MCTE_F_STATE_FREE`, advances `mctctl.mctc_processing_head[which] = tep->mcte_next`, and calls `mctelem_free(tep)` (`mctelem.c:285-295`), returning `tep` to `mctctl.mctc_free` while vCPU A still holds `tep`.
7. When vCPU A finishes `copy_to_guest()` and calls `mctelem_consume_oldest_end(mctc)` (`mctelem.c:522-529`) -> `mctelem_processing_release(tep)` (`mctelem.c:325`), `BUG_ON(tep != mctctl.mctc_processing_head[which])` panics the host (or, if `tep` was reallocated, committed, and appended back as `mctc_processing_head[which]`, decrements the new entry's refcnt to `0` and frees it unacknowledged).

### Defect Details

`mctelem.h:47-49` states that *"in the begin .. end bracket you are guaranteed that the entry can't be freed even if it is ack'd elsewhere"*. That guarantee relies on `tep->mcte_refcnt` starting at `1` (from `mctelem_reserve()` -> `mctelem_hold()`, representing ownership until acknowledged) and `mctelem_consume_oldest_begin()` adding a temporary reader reference (`1 -> 2`).

However, `mctelem_ack()` records no acknowledged-state bit on `tep`:

```c
/* xen/arch/x86/cpu/mcheck/mctelem.c:320-331 */
static void mctelem_processing_release(struct mctelem_ent *tep)
{
	int which = MCTE_CLASS(tep) == MCTE_F_CLASS_URGENT ?
	    MC_URGENT : MC_NONURGENT;

	BUG_ON(tep != mctctl.mctc_processing_head[which]);
	if (--tep->mcte_refcnt == 0) {
		MCTE_TRANSITION_STATE(tep, PROCESSING, FREE);
		mctctl.mctc_processing_head[which] = tep->mcte_next;
		mctelem_free(tep);
	}
}

/* xen/arch/x86/cpu/mcheck/mctelem.c:531-544 */
void mctelem_ack(mctelem_class_t which, mctelem_cookie_t cookie)
{
	mctelem_class_t target = (which == MC_URGENT) ?
	    MC_URGENT : MC_NONURGENT;
	struct mctelem_ent *tep = COOKIE2MCTE(cookie);

	if (tep == NULL)
		return;

	spin_lock(&processing_lock);
	if (tep == mctctl.mctc_processing_head[target])
		mctelem_processing_release(tep);
	spin_unlock(&processing_lock);
}
```

When `tep->mcte_refcnt >= 2` (an active `consume_oldest_begin`..`end` bracket is in flight), the first `mctelem_ack()` decrements `tep->mcte_refcnt` (`2 -> 1`) and leaves `tep` at `mctctl.mctc_processing_head[target]`. Because nothing marks `tep` as already acknowledged, a second `mctelem_ack()` with the same cookie still satisfies `tep == mctctl.mctc_processing_head[target]` and calls `mctelem_processing_release(tep)` again, stealing the active consumer's reference and freeing `tep` back to `mctctl.mctc_free`.

This causes two memory-safety / host-stability failures:
1. Use-after-free / concurrent data corruption on `tep->mcte_data`: a concurrent `#MC`, CMCI interrupt, or MCE poller calling `mctelem_reserve()` can claim `tep`'s bit in `mctctl.mctc_free` and overwrite `tep->mcte_data` (`mcinfo_clear()` / `mca_init_bank()`) while vCPU A's `copy_to_guest()` in `do_mca()` (`mce.c:1412`) is reading from it.
2. Deterministic `BUG_ON(tep != mctctl.mctc_processing_head[which])` host crash at `mctelem.c:325` when vCPU A calls `mctelem_consume_oldest_end(tep)` (or premature release of a newly committed entry if `tep` was reallocated and moved back to `mctc_processing_head[which]` before `consume_oldest_end()`).

Fixing this requires tracking an acknowledged flag on `struct mctelem_ent` (for example in `mcte_flags` under `processing_lock`) so `mctelem_ack()` calls `mctelem_processing_release(tep)` at most once per entry.

### Preconditions (and Qubes OS Defaults)

- Caller is `dom0` (`is_control_domain(current->domain)`): `CONFIG_PV=y` (Qubes default), `# CONFIG_XSM is not set` (Qubes default; dummy policy enforces `XSM_PRIV` before `copy_from_guest()`), `# CONFIG_PV32 is not set` (Qubes default), `opt_mce=true` (Xen default).
- Untrusted HVM/PVH qubes cannot invoke `__HYPERVISOR_mca` (not in HVM hypercall table); untrusted PV64 stub domains and driver domains fail `xsm_do_mca(XSM_PRIV)` with `-EPERM` at `mce.c:1362`.
- At least one telemetry entry is present on `mctctl.mctc_processing_head[target]` (from a real MCE/CMCI/polled error or dom0 error injection).
- Dom0 issues concurrent `XEN_MC_fetch` and duplicate `XEN_MC_fetch | XEN_MC_ACK` hypercalls for the same head `fetch_id` overlapping the unlocked `copy_to_guest()` window. Normal Linux dom0 `drivers/xen/mcelog.c` serializes fetch and ack operations, so this requires concurrent or misbehaving dom0 hypercall callers.

### Duplicate Search and Cross-Tree Check

- Newest upstream tree (`QubesOS/xen` `dev-qubes` HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd` on `aws:/srv/qubes-lab/repos/xen`): `xen/arch/x86/cpu/mcheck/mctelem.c` is byte-identical to `r44`. `git log -L 504,544:xen/arch/x86/cpu/mcheck/mctelem.c` and `-L 320,331` show only `e114bca753` (2009 initial introduction) and `d72f5abff7` (dropping `wmb()`). Not fixed upstream.
- `xsa-history.tsv`: `-` (no XSAs recorded for `mctelem.c`, `non-fatal.c`, `util.c`, or `x86_mca.h`).
- Tracker grep (`/srv/qubes-lab/tracker/`): `mctelem` appears only in build logs, wave scope metadata, and `EXP-U26/notes/04-vmce-mca.md` (which verified only the `do_mca` `XSM_PRIV` gate and absence of guest input). No prior report of this defect.
- Other tree (`r43`, Xen 4.19.6): `mctelem_processing_release()`, `mctelem_consume_oldest_begin()`, `mctelem_consume_oldest_end()`, and `mctelem_ack()` are identical to `r44`.

### Variants Checked

- `xenidx.py similar r44:xen/arch/x86/cpu/mcheck/mctelem.c:mctelem_ack -k 10`: all 10 hits are other functions in `mctelem.c`. `mctelem_dismiss()` and `mctelem_commit()` operate on single-owner `UNCOMMITTED` entries not on the processing list, so they do not share this bug.
- `xenidx.py query --tree r44 "duplicate ack or release decrements reference count twice causing use after free" -k 10`: checked top hits (`tools/xenstored/talloc.c`, `xen/common/vm_event.c:vm_event_release_slot`, `xen/common/domain.c:free_pirq_struct`, `xen/include/xen/mm.h:put_page_alloc_ref`); none uses the same head-pointer equality check without an acked flag.

### Ratings

- `defect: medium` — Clear reference-count corruption in Xen's MCE telemetry allocator violating its documented `mctelem.h` lifetime guarantee, causing premature pool free (use-after-free on `mcte_data` during `copy_to_guest()`) and deterministic host `BUG_ON` crash in `mctelem_processing_release()`, but it is a dom0-only `code-note` rather than a guest-triggerable security vulnerability.
- `trigger under Qubes defaults: low` — Unreachable from any untrusted qube, stub domain, or driver domain under Qubes defaults (`xsm_do_mca(XSM_PRIV)` rejects non-control domains before argument copy). Triggering from dom0 requires a committed MCE record plus overlapping `XEN_MC_fetch` and duplicate `XEN_MC_ACK` hypercalls, which standard Linux dom0 `xen_mcelog` does not emit concurrently.

---

## Non-Lead Notes (Cleared During Review)

1. `xen/arch/x86/cpu/mcheck/x86_mca.h:95-114` (`mcabanks_clear`, `mcabanks_set`, `mcabanks_test`): all three accept a signed `int bit` and test `bit >= banks->num` without checking `bit < 0`. Every caller in Xen (`mce.c:301,364,549,633,667`; `mce_intel.c:501,514,528,530,546,627,632`) passes either literal `0` or a non-negative loop counter bounded by `nr_mce_banks = MASK_EXTR(msr, MCG_CAP_COUNT) <= 255`, so no caller can pass a negative index.
2. `xen/arch/x86/cpu/mcheck/mctelem.c:343-348` (`mctelem_init`): if `xmalloc_array()` succeeds and `xvmalloc_array()` fails at boot, `xfree(mctctl.mctc_elems)` leaves `mctctl.mctc_elems` non-NULL, but `mctctl.mctc_free` remains all zeros (static BSS), so `mctelem_reserve()` always returns `NULL` and `mctc_elems` is never dereferenced.
3. `xen/arch/x86/cpu/mcheck/mctelem.c:168-194` (`mctelem_defer`): if an Intel LMCE arrives on a CPU whose `ctl->pending` is still non-NULL from an earlier broadcast `#MC` whose `mce_softirq` is being drained by another `severity_cpu`, `mctelem_defer()` appends the LMCE to `ctl->pending` rather than `ctl->lmce_pending`, which can make the subsequent local `mce_softirq` enter `mce_inside_bar` with `bcast=true` while no other CPU received the softirq. This is a hardware-MCE race hang, not a memory-safety bug, and is unreachable by guests.

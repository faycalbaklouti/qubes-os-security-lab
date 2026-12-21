# XV-037 variants

I refuted none of the 10 leads, so each one got a variant search. That was one `xenidx.py similar` run and two `query` runs on r44 (`-k 10`), and I read the top hits. The 30 commands and their raw output are in `xenidx-runs.txt`. I also grepped every use of `vcpu[0]` in `xen/arch/x86`, `xen/common` and `xen/drivers/passthrough`.

The search turned up three new locations, listed first. The table after them records what the other hits were.

## LEAD V-037-01 | xen/arch/x86/traps.c:2142 | the Xen-context branch of handle_DB() treats breakpoint bits left in DR6 as instruction-breakpoint hits of this #DB
VERDICT V-037-01: needs-lab

Found by reading `handle_DB()`, where the flow of X44-0275-01 ends; it isn't a top index hit.

Code. When a #DB arrives in Xen context, `handle_DB()` looks for instruction breakpoints, which can't be continued, at 2142-2160. For every bit B0-B3 set in `dbg`, it checks whether the current DR7 enables that breakpoint as an execute breakpoint. If so, it calls `ASSERT_UNREACHABLE()`, prints `"Hit instruction breakpoint in Xen context"` with `printk(XENLOG_ERR ...)` and writes 0 to DR7.

The comment at 2134-2141 says this can't happen, because PV guests can't point DR0-DR3 at Xen addresses. That assumes the B bits came from this #DB. With IDT delivery, though, `dbg` is the physical DR6 (2198-2201), and a PV guest controls that register as well as DR7. The warning at 2103-2106 says DR6 is "mostly guest controlled" and must be cross-checked with non-guest state. The cross-check here is DR7, which the guest also controls.

So a PV vCPU can reach the branch this way:

1. Write a breakpoint bit into DR6 with `HYPERVISOR_set_debugreg(6, ...)`. That writes the physical register at once (pv/misc-hypercalls.c:86-96). Another domain's vCPU can also leave the bit there, as in X44-0275-01.
2. Enable that breakpoint in DR7 as an execute breakpoint at one of its own addresses, plus a data breakpoint on a buffer that Xen writes during a hypercall.
3. Make that hypercall.

The data breakpoint raises a #DB in Xen context. On a CPU that keeps the old breakpoint bit in DR6, the branch fires.

Reach. PV vCPUs only, so under Qubes defaults the stub domains. FRED hosts pass the event data (traps.c:2363, 2652) and aren't affected.

Effect. A release build prints the `XENLOG_ERR` line. Release builds always print non-guest `INFO`/`ERR`/`WARNING` messages without rate limiting (drivers/char/console.c:152-153). The branch then clears the vCPU's own DR7. By repeating the three hypercalls, a stub domain can fill Xen's console log, which pushes out other messages. A debug build crashes at `ASSERT_UNREACHABLE()`, but Qubes ships release builds. Whether the CPU keeps B0-B3 across a data-breakpoint #DB is model-specific, so only a test can show the effect.

What a test should observe (description only). Use a PV64 domain on an Intel host with IDT delivery. Follow the steps above once with the breakpoint bit preset in DR6, and once without it. With the defect, the first run logs `"Hit instruction breakpoint in Xen context"` and the vCPU's DR7 reads 0 afterwards. The second run logs only the rate-limited `"Hit #DB in Xen context"` line.

Newer code. The same code is in dev-qubes, and in r43 `do_debug()`. No earlier report found.

## LEAD V-037-02 | xen/arch/x86/hpet.c:603 | the legacy fallback of hpet_broadcast_init() reuses the array from hpet_fsb_cap_lookup() without resetting idx, so broadcast reprograms a comparator other than timer 0
VERDICT V-037-02: code-note

Found while checking X44-0277-04; `hpet_fsb_cap_lookup()` and `hpet_broadcast_resume()` are top `similar` hits.

Code. When every FSB-capable channel fails `hpet_assign_irq()`, `hpet_fsb_cap_lookup()` leaves `hpet_events` allocated and `hpet_events[0].idx` set to the last comparator it tried (399, 405, 423). A typical cause is firmware that leaves the HPET out of the IOMMU tables, so `iommu_setup_hpet_msi()` fails (343-345).

`hpet_broadcast_init()` then takes the legacy path with the same array (603-604). It resets `msi.irq` (607) and configures timer 0 for legacy routing (621-628), but it never sets `idx` to 0. From then on, `reprogram_hpet_evt_channel()` and `hpet_next_event()` write `HPET_Tn_CMP(ch->idx)` (134, 171, 176), and `hpet_broadcast_resume()` sets up `HPET_Tn_CFG(idx)` (697-702), all for the stale comparator. Only timer 0 drives the legacy interrupt. Each pass through `hpet_fsb_cap_lookup()`'s loop also replaces `cpumask` without freeing the previous one (412), and so does the legacy path (605).

Reach. Boot-time firmware condition only: a non-ARAT CPU with deep C-states and an HPET whose MSI channels all fail. No guest value is involved.

Effect. CPUs that sleep in deep C-states don't get their HPET wake-up at the deadline, so timers run late until another interrupt wakes the CPU. There's also a small memory leak.

Newer code. The same code is in dev-qubes and r43 (r43 hpet.c:413, 437, 618).

## LEAD V-037-03 | xen/drivers/passthrough/x86/hvm.c:310 | pt_irq_create_bind() passes d->vcpu[0] to pirq_guest_bind() without checking that the vCPUs exist (also :521)
VERDICT V-037-03: code-note

Found by the `vcpu[0]` grep, as a follow-up to X44-0277-03 and X44-0278-01.

Code. `pt_irq_create_bind()` checks the pirq range (228-229) and that the pirq exists (257-258). It never checks `d->vcpu[0]`, yet both the MSI and the GSI branches call `pirq_guest_bind(d->vcpu[0], ...)` (310, 521). `pirq_guest_bind()` dereferences `v->domain` at once (arch/x86/irq.c:1637). In the window between `XEN_DOMCTL_createdomain` and `XEN_DOMCTL_max_vcpus` (common/domctl.c:699-728), Xen takes a NULL-pointer page fault. This is the same window that upstream `811d4c7a28` closed for the HVM context domctls.

Reach. The entry is `XEN_DOMCTL_bind_pt_irq`, behind `xsm_bind_pt_irq(XSM_DM_PRIV)` (arch/x86/domctl.c:621-639). Xen would let a device-model domain issue it for its target. Under Qubes, though, the toolstack creates the target's vCPUs before it starts the stub domain and sets the target, so only dom0 can hit the window. dom0 also has to map the pirq for that domain first.

Effect. The host crashes if dom0 binds a passed-through IRQ to an HVM domain that has no vCPUs yet.

Newer code. The same code is in dev-qubes and r43. No earlier report found.

## Hits checked with no new location

| Lead | Runs | What the top hits were |
|---|---|---|
| X44-0273-01 | `similar get_ext_sigtable`; 2 queries on raw blob sizes and blob-supplied loop counts | The other `intel.c` helpers, which are part of the lead or use the size helpers. `amd.c`, whose containers carry explicit lengths (XF44-0272 reviewed it). `early_microcode_load()` and `microcode_init_cache()` in `core.c`, which hand the blob to `->parse`. The decompressors (zstd, xz, unlzma), which are BOOT code with their own bounds. Nothing reads the Intel size fields raw elsewhere. |
| X44-0275-01 | `similar activate_debugregs`; 2 queries on DR6 left across vCPUs | `set_debugreg()`, `vmx_save_dr()`, `__restore_debug_registers()` and `paravirt_ctxt_switch_from()` are part of the lead. SVM keeps the guest DR6 in the VMCB (svm.c:297, 336). `vmx_update_debug_state()` and `hvm_debug_op()` set intercepts. The `*_get_reg()` hits are unrelated. The one new location is V-037-01. |
| X44-0277-01 | `similar reprogram_hpet_evt_channel`; 2 queries on multiply overflow and a zero retry delta | `scale_delta()` (64×64 into 128 bits) and `mul_frac()` (32×32 into 64 bits) keep the full product and return its high part. The `stime2tsc()` overflow is already reported (XV-020: X44-0186-01, XEN-KITS-stime2tsc). `muldiv64()` is exact. `hv_scale_tsc()` only runs when Xen is a Hyper-V guest. The delay and timeout loops have fixed bounds. Nothing new. |
| X44-0277-02 | `similar dbg_pv_va2mfn`; 2 queries on PV walks and mapping guest-chosen frames | `do_page_walk()` checks `_PAGE_PRESENT` and `mfn_valid()` at every level, L1 included (x86_64/mm.c:76-108). `map_guest_l1e()` and `show_page_walk()` check presence. `_hvm_map_guest_frame()` takes a page reference from the p2m. The missing check is specific to gdbsx. |
| X44-0277-03 | `similar dbg_hvm_va2mfn`; 2 queries on vCPU 0 before the vCPUs exist, plus the `vcpu[0]` grep | The grep hits outside gdbsx are guarded (`p2m-ept.c`, `shadow/common.c`, `paging.c`, `time.c`, `mtrr.c`, `vm_event.c`, `dm.c`, `sched/core.c`). Others run on the calling or hardware domain (`event_channel.c`, `hvm/irq.c`, `traps.c:1875`) or at boot (`dom0_build.c`). `emul-i8254.c:501`, `viridian.c` and `vmce.c` are save and load handlers that `811d4c7a28` now guards. The one new location is V-037-03. |
| X44-0277-04 | `similar hpet_broadcast_init`; 2 queries on init leftovers and resume paths | `i8259A_resume()`, `ioapic_resume()` and `vtd_resume()` only rewrite hardware registers from tables saved at boot or suspend (i8259.c:275-280, io_apic.c:2050-2070). None of them follows an IRQ action pointer as `hpet_broadcast_resume()` does. In the generic allocator hits I found nothing. The one new location is V-037-02. |
| X44-0278-01 | `similar hvm_save_one`; 2 queries on HVM context handlers with no vCPU | Per-domain handlers (viridian, PIT, vMCE) dereference the vCPU they are given. `811d4c7a28` fixes that in the caller. Nothing new. |
| X44-0280-01 | `similar arch_monitor_domctl_op`; 2 queries on vCPU 0 as a proxy for all vCPUs | `arch_monitor_domctl_event()` and `vm_event_domctl()` don't use vCPU 0 as a proxy. `vm_event_domctl()` checks `d->vcpu[0]` before any op (common/vm_event.c:625). The per-vCPU allocators found (vPMU, nested VMX) are created with the vCPU. Nothing beyond XF44-0289:X44-0289-01. |
| X44-0282-01 | `similar ioapic_guest_read`; 2 queries on register-derived pins | `io_apic_read_remap_rte()`, `amd_iommu_read_ioapic_from_ire()`, `ioapic_rte_to_remap_entry()`, `pin_2_irq()` and `apic_pin_2_gsi_irq()` are all covered by XV-017 (X44-0156-03, V-017-01, V-017-02). The vIOAPIC hits are guest-side code that XF44-0050 reviewed. Nothing new. |
| X44-0282-02 | `similar ioapic_guest_write`; 2 queries on an IRQ from an unchecked pin | `setup_IO_APIC_irqs()` and `io_apic_set_pci_routing()` take their pins from firmware tables. `__ioapic_write_entry()` and `add_pin_to_irq()` are reached with this lead's pin, which XV-017's V-017-02 covers. `gsi_2_irq()` and `mp_register_gsi()` bound the GSI. Nothing new. |

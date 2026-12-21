VERDICT X44-0273-01: code-note
VERDICT X44-0275-01: needs-lab
VERDICT X44-0277-01: duplicate XV-020:V-020-01
VERDICT X44-0277-02: code-note
VERDICT X44-0277-03: code-note
VERDICT X44-0277-04: code-note
VERDICT X44-0278-01: duplicate upstream 811d4c7a28
VERDICT X44-0280-01: duplicate XF44-0289:X44-0289-01
VERDICT X44-0282-01: duplicate XV-017:X44-0156-03 and XV-017:V-017-01
VERDICT X44-0282-02: duplicate XV-017:V-017-02

# XV-037: second review of the leads of XF44-0273 to XF44-0283

Reviewer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`), from another model family than the Gemini 4 Neon finder lanes. I read the code in `/srv/lanes/xenwave/trees/r44` and `r43` and compared it with dev-qubes `119f9b8f47` (`4.23-dev-636`) on the lab host. Line numbers are r44 unless marked otherwise. Lanes XF44-0276, XF44-0279, XF44-0281 and XF44-0283 noted no lead.

Reach uses the Qubes defaults from the wave README and `xen/.config`: AppVMs are PVH, HVM qubes run with a PV64 Linux stub domain, XSM is off (dummy policy), PV32 and shadow paging are off, the hypervisor is a release build (no `CONFIG_DEBUG`), `CONFIG_GDBSX=y`, and `CONFIG_MEM_SHARING` is off.

Totals: 10 leads. 5 are new: 4 code-note and 1 needs-lab. The other 5 duplicate earlier records: two XV lanes, one finder lane and one upstream fix. None is refuted: every noted location has a real defect.

## X44-0273-01 | xen/arch/x86/cpu/microcode/intel.c:96 | get_ext_sigtable() uses the raw size fields, so a blob with datasize 0 has its payload read as an extended signature table

Code. `get_datasize()` and `get_totalsize()` apply the SDM rule that 0 means the default size: 2000 bytes of data and 2048 bytes in total (intel.c:77-85). `intel_ucode_parse()` (336-392) and `microcode_sanity_check()` (152-230) use only those helpers. `get_ext_sigtable()` (93-100) reads the raw fields instead.

Take a blob with datasize 0 and totalsize 2048. It passes every check: the total is a multiple of 1024, 2000 bytes of data fit (167-173), the checksum covers the header and 2000 bytes (176-184), and `ext_size` is 0 (187-191). `get_ext_sigtable()` then sees 2048 > 48 + 0 and returns `&data[0]`.

When the main signature doesn't match, `microcode_fits_cpu()` (255-274) takes `ext->count` from the first four payload bytes. It then reads 12 bytes per entry from there (268-271), up to about 48 GiB past a 2 KiB blob.

Reach. The blob comes only from the boot loader (a `ucode=` module, or the initrd cpio at `intel_cpio_path`, 407-408) or from dom0 through `XENPF_microcode_update`/`update2`. Those ops sit behind `xsm_platform_op(XSM_PRIV)` (platform_hypercall.c:254, 333, 347). No guest supplies it.

Effect. Xen reads out of bounds in `intel_ucode_parse()`, and later in `intel_ucode_load()` and `intel_compare()` on each CPU. If a read hits an unmapped address, Xen takes a fatal page fault. Otherwise a chance match selects a patch that the CPU then refuses (revision check at 321-327). Only dom0 or the boot configuration can cause it. Intel's published files set both size fields.

Newer code. dev-qubes is unchanged here: its latest `intel.c` commits are renames and `70cbd9a08d` (GNR98 workaround). r43 has the same function, called from `microcode_update_match()`. No XSA has touched `intel.c` (xsa-history.tsv). I found no earlier report: EXP-U56 lists `intel.c` only as "dom0 microcode loading".

Fix direction. Derive the table position from `get_datasize()` and `get_totalsize()`, as the sanity check does.

## X44-0275-01 | xen/arch/x86/debug.c:99 | nothing resets the physical %dr6 when a vCPU is switched out, and the IDT #DB handler charges every set bit to the PV vCPU that takes the next #DB

Code. Xen writes the default value to the physical DR6 in only two places: `handle_DB()` (traps.c:2094) and CPU init (cpu/common.c:873).

A vCPU's own value reaches the physical DR6 in these ways:

- PV: `set_debugreg()` on the calling vCPU writes any value the guest picks, after `x86_adj_dr6_rsvd()` forces the reserved bits (pv/misc-hypercalls.c:86-96).
- PV: `activate_debugregs()` loads the saved `v->arch.dr6` (debug.c:99). It runs at switch-in only when DR7 is active (domain.c:2022-2023), and from `set_debugreg()` (misc-hypercalls.c:140-141).
- VMX: while `flag_dr_dirty` is set, the guest writes DR6 with MOV DR and no exit. `__restore_debug_registers()` loads the saved value (vmx.c:942-955), and Xen writes the #DB exit qualification (vmx.c:4390-4391) or adds `DR_STEP` (2082-2083).

Switch-out leaves the value there. `paravirt_ctxt_switch_from()` only zeroes DR7 (domain.c:1999-2011). `vmx_save_dr()` reads DR6 into `v->arch.dr6` but doesn't write the default back (vmx.c:923-940).

Switch-in to a PV vCPU whose DR7 is inactive doesn't load that vCPU's DR6 (domain.c:2022-2023).

When that PV vCPU then takes a #DB (EFLAGS.TF, INT1 or a data breakpoint), `handle_DB_IDT()` passes `read_debugreg(6) ^ X86_DR6_DEFAULT` (traps.c:2198-2201). The hardware has added this event's bits to whatever was in DR6: Intel says only bits 0-3 may be cleared, AMD that bits 15:13 are never cleared. `handle_DB()` merges the result into `v->arch.dr6` (2182-2183) and injects it (2191, merged again in pv/traps.c:72-74). The guest reads it back with `do_get_debugreg(6)`, which returns `curr->arch.dr6` (x86_emulate/util-xen.c:182-184).

Reach. Under Qubes defaults the receiving vCPU must be PV64, so it belongs to a stub domain. The vCPU that leaves the bits can be any domain's vCPU that ran on the same pCPU:

- a PV stub domain, through `HYPERVISOR_set_debugreg(6, ...)`;
- an HVM or PVH qube on Intel VMX whose kernel has touched its debug registers (MOV DR6 while they're dirty).

On AMD SVM, Xen keeps a guest's DR6 in the VMCB (svm.c:297, 336), so the VMX sources above don't apply there. The code doesn't show what the physical register holds after a #VMEXIT on AMD. A test should therefore also run on an AMD host. FRED delivery passes the event data instead of reading DR6 (traps.c:2363, 2652), so FRED hosts aren't affected.

Effect. After a #DB, a stub domain's DR6 can show breakpoint, BD, BS or BT bits that another domain's vCPU left in the register. That moves a few bits of another domain's debug state across the domain boundary. It also gives two cooperating domains a channel. It doesn't touch Xen or memory, and with the release build the Xen-context branch of `handle_DB()` only prints (see V-037-01).

Which bits survive depends on the CPU model, so only a test can show the effect. Its weight is low. Linux resets DR6 at the start of its own #DB handler, so a qube leaves non-default bits behind only between a #DB and that reset, or on purpose. Covert channels between cooperating qubes are outside the Qubes threat model.

What a test should observe (description only). Use an Intel host with IDT delivery. Pin two vCPUs to one pCPU: a PV64 domain's vCPU with DR7 at 0, and another domain's vCPU. Let the other vCPU leave DR6 with a breakpoint bit and BD set, then block. It can do that with `HYPERVISOR_set_debugreg(6, ...)` as PV, or with MOV DR6 after touching DR7 as HVM. Then let the PV vCPU single-step one instruction and read DR6 with `HYPERVISOR_get_debugreg(6)`.

With the defect, BD (and on some CPUs the breakpoint bit) appears next to BS. Without it, BS appears alone. A control run in which the other vCPU writes the default value to DR6 first should show BS alone.

Newer code. dev-qubes is unchanged: `debug.c` is identical, and `handle_DB()`, `set_debugreg()`, the PV context-switch hooks and `vmx_save_dr()` (dev-qubes vmx.c:923-937) are the same. r43 has the same flow: `do_debug()` (traps.c:1918-1945, merge at 2033), `activate_debugregs()` (traps.c:2233-2241), `set_debugreg()` (pv/misc-hypercalls.c:94) and `vmx_save_dr()` (vmx.c:919).

The XSAs listed for `traps.c`, `pv/misc-hypercalls.c` and `vmx.c` (XSA-156, XSA-444 and others) are about other defects. For earlier reports: XV-010 verified X44-0088-01, a different `set_debugreg()` defect (it uses the calling domain's CPU policy). No record covers DR6 bits crossing vCPUs.

Fix direction. Keep the physical DR6 at the default whenever a vCPU without loaded debug state runs. For example, write the default at PV and VMX switch-out when the vCPU may have changed DR6, or load the incoming PV vCPU's DR6 at switch-in regardless of DR7.

## X44-0277-01 | xen/arch/x86/hpet.c:118 | ns2ticks() wraps for deltas of 2^32 ticks or more, so the UINT32_MAX branch never runs, and a wrapped count of 0 keeps the broadcast-entry retry loop spinning

Duplicate of XV-020:V-020-01 (verdict needs-lab there), which describes the same wrap and the same endless loop. My reading agrees, and I add where the defect came from.

- `shift` is 32 for every channel (hpet.c:634-636). So `ns2ticks()` returns a 64-bit product shifted right by 32, which is at most `UINT32_MAX`. The test `delta > UINT32_MAX` (169) can never be true. A delta of 2^32 ticks or more gives the true count modulo 2^32: about 300 s at 14.318 MHz, or 179 s at 24 MHz.
- Usually the channel just fires early, and `handle_hpet_broadcast()` reprograms it (203-235).
- `hpet_broadcast_enter()` calls with `force` 1, with IRQs off and `ch->lock` held (747-763). If the wrapped count is 0, `hpet_next_event(0, ...)` returns -ETIME every time (139), and doubling 0 leaves 0 (175-178), so the loop never ends.
- The deadline is the CPU's earliest timer (`timer_deadline`). A guest sets one with `VCPUOP_set_singleshot_timer` or with its virtual timers.
- Only hosts that use HPET broadcast reach it. Those are CPUs without ARAT that use deep C-states (acpi/cpu_idle.c:111-122, time.c:2684-2686).

Newer code. Upstream `5eedd1fa1d` (Jan Beulich, 22 Jan 2026, "x86/HPET: don't arbitrarily cap delta in reprogram_hpet_evt_channel()") introduced it: the commit removed the 10 s `MAX_DELTA_NS` cap and added the branch at 169. dev-qubes `hpet.c` is identical to r44. r43 still caps at 10 s (r43 hpet.c:24, 170), so Xen 4.19 is not affected. No XSA has touched `hpet.c`.

## X44-0277-02 | xen/arch/x86/gdbsx.c:103 | dbg_pv_va2mfn() uses the frame of an L1 entry without checking _PAGE_PRESENT

Code. `dbg_pv_va2mfn()` walks the PV guest's tables from vCPU 0's `cr3`, or from dom0's `pgd3val`. It checks `_PAGE_PRESENT` at L4, L3 and L2 (83, 90, 99), but not at L1 (103-106). The only check on the result is `mfn_valid()` (108).

A PV guest may store any value in a non-present L1 entry; Linux keeps swap entries there. `mfn_valid()` accepts every RAM frame. `dbg_rw_guest_mem()` then maps that frame and copies to or from it (132-141). So a dom0 debugger that reads or writes such an address touches an unrelated host frame, which may belong to Xen or to another domain.

The intermediate frames need no owner check: Xen validated a PV guest's present table entries when the guest installed them. `pgd3val` comes from dom0 (74-77) and is trusted.

Reach. The only entry is `XEN_DOMCTL_gdbsx_guestmemio` (gdbsx.c:189-193, domctl.c:934-938), which `xsm_domctl()` leaves at `XSM_PRIV` (dummy.h:151-174). So it is dom0 only, and only when someone in dom0 runs gdbsx against a PV domain; in Qubes, the only PV domains are stub domains.

Effect. dom0 gets wrong data back, or its own write lands in an unrelated frame. A guest can't trigger it, but it can choose where a dom0 debug write lands.

Newer code. `gdbsx.c` is identical in dev-qubes, and `dbg_pv_va2mfn()` is identical in r43. No XSA. For earlier reports: XV-012 and XF43-0041 looked at gdbsx only for other patterns (range limits, `put_gfn()`), and none covers this.

Fix direction. Check `_PAGE_PRESENT` on the L1 entry, as the upper levels do.

## X44-0277-03 | xen/arch/x86/gdbsx.c:37 | dbg_hvm_va2mfn() and dbg_pv_va2mfn() (74) use dp->vcpu[0] without checking it exists, and dbg_hvm_va2mfn() also hands back MMIO frames

Code. Both functions take vCPU 0 (37, 74). `XEN_DOMCTL_createdomain` allocates `d->vcpu[]`, but the vCPUs only appear with `XEN_DOMCTL_max_vcpus` (common/domctl.c:699-728). `gdbsx_guest_mem_io()` checks only `d && !d->is_dying` (158). In that window, `paging_gva_to_gfn(NULL, ...)` or `NULL->arch.cr3` faults in Xen.

`dbg_hvm_va2mfn()` also accepts every p2m type except read-only for writes (41-43). So for an HVM domain with a passed-through device, a guest address inside a BAR yields an MMIO frame. `dbg_rw_guest_mem()` maps that with `map_domain_page()`, which is meant for RAM, and copies through a cacheable mapping.

Reach. The same dom0-only domctl as X44-0277-02.

Effect. Xen takes a NULL-pointer page fault, which crashes the host, if dom0 runs gdbsx on a domain that is still being built. That is the window `811d4c7a28` closed for the HVM context domctls (X44-0278-01). For the MMIO case, the device memory is accessed through a wrong, cacheable mapping.

Newer code. Unchanged in dev-qubes and identical in r43; `811d4c7a28` fixed only `hvm/save.c`. No XSA.

## X44-0277-04 | xen/arch/x86/hpet.c:600 | hpet_broadcast_init() can return with the channel array from hpet_fsb_cap_lookup() still set, and the S3 resume path then dereferences a NULL dev_id

Code. `hpet_fsb_cap_lookup()` (386-431) allocates `hpet_events` for every comparator (399) and keeps it even when no channel works and `num_hpets_used` stays 0. A failed channel leaves `hpet_events[0].msi.irq` set to the IRQ that `hpet_assign_irq()` destroyed (376-380), and `idx` set to that comparator (423).

With `num_hpets_used` at 0, `hpet_broadcast_init()` returns at 600-601 when the HPET has no legacy route, or at 605-606 when the cpumask allocation fails. Either way `hpet_events` stays set, with `flags` 0 and `msi.irq` either 0 (zeroed) or the destroyed IRQ. Broadcast is then unavailable (789-793).

On S3 resume, `time_resume()` still calls `hpet_broadcast_resume()` (time.c:2684-2686, 2764-2772), which checks only `hpet_events != NULL` (661). It takes the legacy branch and turns on legacy routing in `HPET_CFG` (676-683). Then, because `msi.irq >= 0`, it calls `__hpet_setup_msi_irq()` (687-694), which passes `desc->action->dev_id` to `hpet_msi_write()` (321). For a destroyed IRQ, `desc->action` is NULL. For IRQ 0, it is Xen's timer action, whose `dev_id` is NULL (time.c:238-240). Either way `hpet_msi_write()` dereferences a NULL pointer (281).

Reach. This needs a boot-time hardware or firmware condition: an HPET without a working MSI channel and without a legacy route, or an allocation failure. It also needs a CPU without ARAT that uses deep C-states, and an S3 suspend, which only dom0 requests (`XENPF_enter_acpi_sleep`).

Effect. Xen crashes on resume.

Newer code. dev-qubes is identical to r44: `c4d5119195` (April 2026) added the `cpu_mask` reset in the same loop but no check. r43 has the same `msi.irq >= 0` call (r43 `hpet_broadcast_resume()`) and the same init paths. No XSA. No earlier report found.

The legacy fallback in the same function also reuses the array without resetting `idx`; see V-037-02.

## X44-0278-01 | xen/arch/x86/hvm/save.c:143 | per-domain save and load records use d->vcpu[0] before the vCPUs exist (also hvm_save() and hvm_load())

Duplicate of upstream `811d4c7a28` (Lin Liu, 19 Nov 2026, "x86/hvm: Don't save or load HVM context of a domain with no vCPUs"). That commit is in dev-qubes, but in neither r44 nor r43.

It fixes exactly these places. `hvm_save_one()` looks the vCPU up with `domain_vcpu()` and returns -ENOENT, and `hvm_save()` and `hvm_load()` refuse while `d->vcpu[0]` is NULL. The dev-qubes diff against r44 shows these three changes and nothing else.

Reach. `XEN_DOMCTL_gethvmcontext`, `gethvmcontext_partial` and `sethvmcontext` default to `XSM_PRIV`, so they are dom0 only. The commit's own trace comes from a dom0 tool polling a domain while it was being restored.

Effect. Xen dereferences a NULL pointer and crashes. On its own this would be a code-note. r43 has the same code (`hvm_save_one()` is identical), so both trees need the backport.

## X44-0280-01 | xen/arch/x86/include/asm/monitor.h:54 | EMULATE_EACH_REP is enabled after checking only vCPU 0's vm_event state, and emulate.c:970-971 then dereferences current->arch.vm_event on every vCPU

Duplicate of XF44-0289:X44-0289-01 (code-note there; I found no XV verdict for it yet). It describes the same chain from the `vm_event_init_domain()` side.

My reading agrees. `v->arch.vm_event` is allocated only in `vm_event_init_domain()`, for the vCPUs that exist at that time (x86/vm_event.c:26-39), and all of them are freed together (48-58). There are two ways vCPU 0 can have it while another vCPU doesn't:

- the allocation fails part-way through that loop, which is the XF44-0289 lead;
- a `XEN_DOMCTL_max_vcpus` retry, after a partial failure (common/domctl.c:713-720), creates vCPUs once vm_event is enabled.

Both need dom0's toolstack, because the monitor and vm_event domctls are `XSM_PRIV`, plus an out-of-memory condition. Qubes doesn't use vm_event.

Effect. Xen dereferences a NULL pointer on the first rep string emulation of the vCPU that has no vm_event state. In substance it is a code-note. dev-qubes `monitor.h` is identical.

## X44-0282-01 | xen/arch/x86/io_apic.c:2204 | ioapic_guest_read() passes dom0's register number unchecked, and with interrupt remapping the pin derived from it indexes the remap tables out of bounds

Duplicate of two XV-017 records, both code-note. XV-017:X44-0156-03 is the AMD form (`amd_iommu_read_ioapic_from_ire()`, iommu_intr.c:381), and XV-017:V-017-01 is the VT-d form (`io_apic_read_remap_rte()`, intremap.c:399-406). XV-017's VERIFY.md already traces the reach through `ioapic_guest_read()`.

My reading agrees. `ioapic_reg_remapped()` sends every `reg >= 0x10` to the IOMMU code (asm/io_apic.h:140, 150-155), and `pin = (reg - 0x10) / 2` has no upper bound. `PHYSDEVOP_apic_read` is `xsm_apic(XSM_PRIV)` (physdev.c:382-393), so only dom0 reaches it. The code is unchanged in dev-qubes and r43.

## X44-0282-02 | xen/arch/x86/io_apic.c:2230 | ioapic_guest_write() turns dom0's register number into a pin and an IRQ without bounds

Duplicate of XV-017:V-017-02 (code-note). My reading agrees:

- The only checks on `reg` are `reg >= 0x10` and even (2227-2228).
- `apic_pin_2_gsi_irq()` returns `gsi_base + pin` when no MP entry matches (2182-2193).
- `irq_to_desc(irq)` (2261) has no `nr_irqs` bound, and `desc->action`, `desc->arch` and `desc->handler` are read (2278-2300) before `map_domain_pirq()` checks the IRQ (2315).
- Later, `add_pin_to_irq()` and `__ioapic_write_entry()` use the pin.

`PHYSDEVOP_apic_write` is `xsm_apic(XSM_PRIV)` (physdev.c:396-405). The function is unchanged in dev-qubes (`io_apic.c` has only MISRA brace edits since 4.22) and in r43 apart from type spellings.

# Bug-Class Checklist — Chunk X44-0050 (`xen/arch/x86/hvm/vioapic.c:1-750`)

Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue; release build `# CONFIG_DEBUG is not set`, `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`, `CONFIG_SPECULATIVE_HARDEN_LOCK=y`).

Note on `scope.tsv` reachability: `scope.tsv` states `xen/arch/x86/hvm/vioapic.c` is "reached by every HVM or PVH qube". Against the code (`xen/arch/x86/domain.c:781-793`, `tools/libs/light/libxl_x86.c:10-17`), PVH domU domains are created with `emulation_flags = XEN_X86_EMU_LAPIC` only (`has_vioapic(d) == false`), so PVH AppVMs do not instantiate a vIOAPIC or register `vioapic_mmio_ops`. All attacker-reachable paths in `vioapic.c` are reached by HVM qubes (including driver domains such as `sys-net` and `sys-usb` and HVM AppVMs/StandaloneVMs, which have `X86_EMU_ALL & ~X86_EMU_VPCI`) and by their PV stub domains (`XSM_TARGET`).

## a. Sizes, counts, and indices from a guest
- Checked `addr_vioapic` (`vioapic.c:47-62`): loops `i < d->arch.hvm.nr_vioapics` (host-controlled, 1 for domU) and checks `addr >= vioapic->base_address && addr < vioapic->base_address + VIOAPIC_MEM_LENGTH` (`0xfec00000U + 0x100`, no overflow).
- Checked `gsi_vioapic` (`vioapic.c:64-88`): loops `i < d->arch.hvm.nr_vioapics`, checks `gsi >= vioapic->base_gsi && gsi < vioapic->base_gsi + vioapic->nr_pins` (`0 + 48` for domU, no overflow), sets `*pin = gsi - vioapic->base_gsi < nr_pins`.
- Checked `vioapic_read_indirect` (`vioapic.c:90-135`) and `vioapic_write_indirect` (`vioapic.c:311-351`): `uint32_t redir_index = (vioapic->ioregsel - VIOAPIC_REG_RTE0) >> 1` uses unsigned 32-bit wrap-around so `ioregsel < 0x10` yields `>= 0x7ffffff8u >= nr_pins`, caught by `if ( redir_index >= vioapic->nr_pins )`. `vioapic->nr_pins - 1` at line 99 is 47 (fits in 8-bit `entries`).
- Checked `vioapic_read` (`vioapic.c:137-166`) and `vioapic_write` (`vioapic.c:353-383`): `length` is unchecked (harmless for register reads/writes since `hvm_process_io_intercept` zero-initializes `data`), and `addr & 0xff` aliases `0xfec00100` to `VIOAPIC_REG_SELECT` (`0x00`). Combined with `hvm_mmio_accept` (`intercept.c:23-40`) accepting straddling `rep` MMIO accesses and missing `NULL` checks after `addr_vioapic()`, this yields a hypervisor NULL dereference.
- Checked `vioapic_write_redirent` (`vioapic.c:214-309`): `idx < nr_pins` checked in caller (`339`) and masked by `array_index_nospec` (`229`); `gsi = base_gsi + idx < hvm_domain_irq(d)->nr_gsis` (verified by `vioapic_init:731`); bit shifts on `uint64_t ent.bits` and `uint32_t val` are unsigned and well-defined.
- Checked `vioapic_deliver` (`412-487`), `vioapic_irq_positive_edge` (`489-519`), `vioapic_update_EOI` (`521-562`), `vioapic_get_mask` (`564-573`), `vioapic_get_vector` (`575-584`), `vioapic_get_trigger_mode` (`586-595`): all architectural indices bounded by `nr_pins` / `nr_vioapics`.
- Leads produced: `X44-0050-01`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `vioapic_read_indirect` (`vioapic.c:126-127`): uses `array_index_nospec(redir_index, vioapic->nr_pins)` on `vioapic->redirtbl[...]`.
- Checked `vioapic_write_redirent` (`vioapic.c:229`): uses `idx = array_index_nospec(idx, vioapic->nr_pins)` before indexing `vioapic->redirtbl[idx]` (`235`) and `hvm_irq->gsi_assert_count[gsi]` (`264`).
- Checked `gsi_vioapic` (`vioapic.c:64-88`) and its four callers:
  - `vioapic_irq_positive_edge` (`vioapic.c:506`) indexes `vioapic->redirtbl[pin]` without `array_index_nospec(pin, vioapic->nr_pins)`. When reached from `HVMOP_set_param(HVM_PARAM_CALLBACK_IRQ)` -> `hvm_set_callback_via` (`irq.c:434, 461-467`), `d->arch.hvm.irq_lock` (and its `block_lock_speculation()` lfence) is acquired before the `gsi >= hvm_irq->nr_gsis` branch on guest-controlled `uint8_t gsi` (`0..255`), leaving a Spectre v1 out-of-bounds read past `vioapic->redirtbl[47]` into `vioapic_deliver()`. By contrast, `XEN_DMOP_set_isa_irq_level` and `XEN_DMOP_set_pci_link_route` acquire `irq_lock` after or at the entry of the IRQ helper, blocking speculation past the lock.
  - `vioapic_get_mask` (`572`) and `vioapic_get_vector` (`583`) also omit `array_index_nospec`, but all guest-reachable callers pass a 5-bit masked HPET route (`0..31 < 48`) or ISA IRQ (`0..15 < 48`); `vioapic_get_trigger_mode` (`594`) is hwdom-only.
- Leads produced: `X44-0050-04`.

## c. Double fetch and guest memory copy helpers
- Checked the entire file for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_okay`: none are used in `vioapic.c`. All MMIO values arrive by value from `hvm_process_io_intercept()`, and save/restore (`ioapic_save`/`ioapic_load`) is dom0-only.
- Checked repeated unlocked reads of guest-writable fields in `struct hvm_vioapic`: `vioapic->ioregsel` is read multiple times without `irq_lock` or `READ_ONCE()` in `vioapic_read_indirect` (`94, 116, 122, 128`) and `vioapic_write_indirect` (`314, 334, 337, 342, 347`) while another vCPU can write `vioapic->ioregsel` in `vioapic_write` (`365`). Because `redir_index` is bounds-checked (`119, 339`) and masked with `array_index_nospec` (`126, 229`) with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, concurrent vCPU updates cannot cause an out-of-bounds access and can only yield a racy guest register view to the guest itself.
- Leads produced: none.

## d. Locking, lock order, lock drops, RCU, teardown races, and UAF
- Checked `vioapic_write_redirent` (`vioapic.c:233-272`): holds `d->arch.hvm.irq_lock` while calling `vlapic_adjust_i8259_target(d)` (`258`) -> `pt_adjust_global_vcpu_target(v)` (`vlapic.c:1330`), which acquires `vpit->lock` (`vpt.c:622`), `pl_time->vrtc.lock` (`vpt.c:628`), and `write_lock(&pl_time->vhpet.lock)` (`vpt.c:632`). In `rtc.c` (`rtc_ioport_write:478` -> `rtc_update_irq:77-78`, `rtc_ioport_read:657,692`, `rtc_update_timer2:237`, `rtc_alarm_cb:462`), `pl_time->vrtc.lock` is held while calling `hvm_isa_irq_deassert`/`hvm_isa_irq_assert` -> `d->arch.hvm.irq_lock`. In `hpet.c` (`hpet_write:369,431`), `write_lock(&pl_time->vhpet.lock)` is held while calling `hvm_ioapic_deassert` -> `d->arch.hvm.irq_lock`. This is a direct AB-BA spinlock deadlock triggerable by an HVM guest.
- Checked `vioapic_reset` (`vioapic.c:636-671`): invoked from `hvm_s3_suspend(d)` (`hvm.c:4065`), which a PV stub domain can invoke via `HVMOP_set_param(d, HVM_PARAM_ACPI_S_STATE, 3)` (`hvm.c:4137, 4177, 4276`). `hvm_s3_suspend` pauses `d`'s vCPUs and takes `domain_lock(d)` but neither holds `d->arch.hvm.irq_lock` nor stops `rtc`'s `update_timer2`/`alarm_timer` (reset later at `hvm.c:4067`), `HVM_DPCI_SOFTIRQ` (`hvm_dirq_assist`), or concurrent stubdom `dm_op` / `hvm_s3_resume` calls (`hvm_s3_resume` does not even take `domain_lock(d)`). `vioapic_reset()` executes `memset(vioapic, 0, offsetof(typeof(*vioapic), redirtbl))` at line 652 without `irq_lock`, temporarily setting `vioapic->domain = NULL` and `vioapic->nr_pins = 0` before the 48-pin loop, racing with `vioapic_irq_positive_edge()` -> `vioapic_deliver()` and causing a hypervisor NULL pointer dereference of `vioapic->domain`.
- Checked `vioapic_update_EOI` (`vioapic.c:521-562`): drops `d->arch.hvm.irq_lock` around `hvm_dpci_eoi()` (`546-548`) after clearing `ent->fields.remote_irr = 0` (`542`). On re-acquisition it re-checks `trig_mode`, `!mask`, `!remote_irr`, and `gsi_assert_count` (`551-553`), preventing double injection or UAF in release builds; however, a concurrent top-word write to the same pin in `vioapic_write_redirent` can hit debug-only `ASSERT(!top_word)` at `vioapic.c:267` (also tracked under class h).
- Checked domain teardown (`vioapic_deinit`, `vioapic_free`): called only from `hvm_domain_destroy` after all vCPUs and devices are stopped, or `hvm_domain_initialise` error path before domain execution. No UAF on teardown.
- Leads produced: `X44-0050-02`, `X44-0050-03`, `X44-0050-05`.

## e. Reference counts
- Checked all 23 functions: `vioapic.c` acquires no page, domain, or grant references (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`).
- Checked `vioapic_hwdom_map_gsi` (`168-212`, hwdom-only/unreachable): unmaps pirq on `pt_irq_create_bind` error (`205-207`); does not revert `mp_register_gsi` if `allocate_and_map_gsi_pirq` fails (hwdom-only).
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `vioapic_init` (`682-739`): on `xmalloc_flex_struct` OOM at line 714, calls `vioapic_free(d, nr_vioapics)` which frees `d->arch.hvm.vioapic` without clearing the pointer to `NULL`, leaving a stale pointer with `nr_vioapics == 0`. Verified `hvm_domain_initialise` (`hvm.c:698-700`) jumps to `fail1` (skipping `vioapic_deinit`) and `domain_create` (`domain.c:1034-1036`) skips `arch_domain_destroy` when `arch_domain_create` fails, so no double-free occurs.
- Checked `vioapic_write_redirent` (`256-287`): for `gsi == 0`, the `if ( gsi == 0 )` branch skips `else if ( ent.fields.trig_mode == VIOAPIC_EDGE_TRIG ) pent->fields.remote_irr = 0;`. Verified that no domU path passes `gsi == 0` to `vioapic_irq_positive_edge` (`hvm_isa_irq_to_gsi(0) == 2`, `hvm_pci_intx_gsi >= 16`, `hvm_set_callback_via` rejects `gsi == 0`, `hvm_set_pci_link_route` skips `isa_irq == 0`, HPET caps are bits 20..23), so pin 0 cannot acquire `remote_irr == 1` in domU.
- Checked `ioapic_load` (`614-631`): dom0-only; returns `-ENODATA` on `hvm_load_entry` failure.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all 23 functions: no hypercall continuations exist in `vioapic.c`.
- Checked all loops: `addr_vioapic` (`52`), `gsi_vioapic` (`75`), `vioapic_update_EOI` (`531, 536`), `vioapic_reset` (`646, 653`), `vioapic_free` (`677`), `vioapic_init` (`699`) are bounded by `nr_vioapics` (1 for domU) and `nr_pins` (48 for domU); `vioapic_deliver` (`461, 474`) is bounded by `for_each_vcpu(d, v)`. No unbounded work without preemption.
- Leads produced: none.

## h. Debug-only `ASSERT()`, and guest-reachable `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()`
- Checked every `ASSERT` and `ASSERT_UNREACHABLE` in `vioapic.c`:
  - `vioapic_read` (`147`) and `vioapic_write` (`360`): `ASSERT(vioapic)` is the ONLY check guarding `vioapic` after `addr_vioapic()`. Because `hvm_mmio_accept()` (`intercept.c:35-39`) calls `domain_crash(current->domain)` (which returns normally) and still returns `1` on a straddling `rep` MMIO access, `hvm_process_io_intercept()` invokes `vioapic_read`/`vioapic_write` with out-of-range `addr = 0xfec00100`, where `addr_vioapic()` returns `NULL`. In Qubes's release build (`# CONFIG_DEBUG is not set`), `ASSERT(vioapic)` is compiled out and `vioapic->ioregsel` dereferences `NULL`, crashing Xen (and panicking on `ASSERT(vioapic)` in debug builds).
  - `vioapic_write_redirent` (`267`): `ASSERT(!top_word)` is reachable in debug builds by an HVM guest either deterministically via `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_GSI)` (default `X86_EMU_USE_PIRQ` on HVM; `assert_gsi` delivers via `send_guest_pirq` leaving `remote_irr == 0` while `gsi_assert_count[gsi] > 0`, followed by a top-word RTE write) or by racing a top-word RTE write against `vioapic_update_EOI` dropping `irq_lock` at line 546 (`is_iommu_enabled(d)`). In Qubes's release build (`# CONFIG_DEBUG is not set`), the `ASSERT` is compiled out and execution safely injects the virtual interrupt.
  - `vioapic_irq_positive_edge` (`497`): `ASSERT_UNREACHABLE()` when `gsi_vioapic()` returns `NULL`; reachable in debug builds during the unlocked `vioapic_reset()` race (`X44-0050-03`) when `vioapic->nr_pins` is zeroed.
  - `vioapic_deliver` (`424`): `ASSERT(spin_is_locked(&d->arch.hvm.irq_lock))` dereferences `d = vioapic->domain` (`NULL` during `X44-0050-03`).
  - `vioapic_write_redirent` (`226`, `284-285`), `vioapic_hwdom_map_gsi` (`178`), `ioapic_inj_irq` (`406-407`), `vioapic_irq_positive_edge` (`503-504`), `vioapic_update_EOI` (`527`), `vioapic_reset` (`642, 658`), `vioapic_init` (`688, 731`), `vioapic_deinit` (`745`): verified unreachable/safe for untrusted domains (note for `527`, PVH domU has no source that sets `APIC_TMR`, so `vlapic_handle_EOI` does not call `vioapic_update_EOI`).
- Checked for `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`: none directly in `vioapic.c`.
- Leads produced: `X44-0050-01`, `X44-0050-03`, `X44-0050-05`.

## i. Uninitialized data copied to a guest
- Checked `vioapic_read_indirect` (`97-112`): `union IO_APIC_reg_01` and `union IO_APIC_reg_02` compound literals zero-initialize all unspecified bits.
- Checked `vioapic_read` (`142-165`): `result` is initialized on every `switch` branch and zero-extended into `*pval`; caller `hvm_process_io_intercept` (`intercept.c:122`) initializes `uint64_t data = 0`.
- Checked `ioapic_save` (`611`): dom0-only; `s->domU` is fully zero-initialized by `vioapic_reset`.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Checked compat paths: no compat hypercall translation in `vioapic.c`; MMIO emulation and LAPIC EOI behave identically for 32-bit and 64-bit HVM guests.
- Checked PV / HVM / PVH differences: PV and PVH domU (`X86_EMU_LAPIC` only) have `has_vioapic(d) == false`; HVM domU (`X86_EMU_ALL & ~X86_EMU_VPCI`) and PVH dom0 have `has_vioapic(d) == true`; PV stubdoms reach `vioapic_irq_positive_edge` and `vioapic_reset` via `XSM_TARGET` hypercalls targeting their HVM domain.
- Checked other-vCPU interactions: multi-vCPU HVM guests can trigger the AB-BA deadlock (`X44-0050-02`) and the `vioapic_update_EOI` / `vioapic_write_redirent` debug `ASSERT(!top_word)` race (`X44-0050-05`); `vioapic_deliver` reads `d->vcpu[0]` and iterates `for_each_vcpu(d, v)`, which is safe while `d` is alive except when `vioapic_reset` races and zeroes `vioapic->domain` (`X44-0050-03`).
- Leads produced: `X44-0050-02`, `X44-0050-03`, `X44-0050-05`.

## k. XSM checks for stub domains and driver domains
- Checked caller authorization for every entry point into `vioapic.c`:
  - MMIO (`vioapic_read`, `vioapic_write`, `vioapic_range`): self-domain HVM MMIO trap.
  - `vioapic_hwdom_map_gsi`: guarded by `is_hardware_domain(d)` (`vioapic.c:289`), unreachable by stubdom/driver domains.
  - `ioapic_save` / `ioapic_load` / `vioapic_init` / `vioapic_deinit`: dom0 `XSM_PRIV` domctl only.
  - `vioapic_irq_positive_edge`: reachable by HVM guest (`HVMOP_set_param` `HVM_PARAM_CALLBACK_IRQ`) and by PV stubdom (`XEN_DMOP_set_isa_irq_level`, `XEN_DMOP_set_pci_intx_level`, `XEN_DMOP_set_pci_link_route` under `XSM_TARGET`).
  - `vioapic_reset`: reachable via `HVMOP_set_param(d, HVM_PARAM_ACPI_S_STATE, 3)` -> `hvm_s3_suspend(d)`, which `hvm_allow_set_param` (`hvm.c:4137, 4177-4182`) allows for a PV stub domain (`XSM_TARGET`, `d != current->domain`), enabling `X44-0050-03`.
- Leads produced: `X44-0050-03`.

## l. Chunk's own XSA history
- `xsa-history.tsv` lists no historical XSAs touching `xen/arch/x86/hvm/vioapic.c`.
- However, `vioapic.c` contains Spectre v1 (`array_index_nospec`) hardening at `vioapic_read_indirect:126` and `vioapic_write_redirent:229`, and the same hardening is missing on `vioapic->redirtbl[pin]` in `vioapic_irq_positive_edge:506`.
- Leads produced: `X44-0050-04`.

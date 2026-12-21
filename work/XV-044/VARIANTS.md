# XV-044 variants

I refuted none of the 12 leads, so each one got a variant search: one `xenidx.py similar` run and two `query` runs on r44 (`-k 12`). I read the top hits and grepped the patterns behind them. The 36 commands and their raw output are in `xenidx-runs.txt`.

Two new locations came out, listed first. V-044-01 came from following the `socket_cpumask[]` users for X44-0341-01 and X44-0341-02. V-044-02 came from the clean-row spot check, not from the index. The table after them records what the other hits were.

## LEAD V-044-01 | xen/arch/x86/smpboot.c:115 | smp_store_cpu_info() indexes socket_cpumask[] with a CPU's package id that is never checked against the boot-time nr_sockets
VERDICT V-044-01: code-note

Code. `socket_cpumask[]` and `tsc_adjust[]` are allocated with `nr_sockets` entries (`smpboot.c:1194`, `time.c:2627`). `nr_sockets` is an estimate made at boot from the highest present APIC ID and the number of disabled CPUs (`mpparse.c:102-112`). A CPU's package id is its APIC ID shifted right by the topology width (`cpu/common.c:709`). `smp_store_cpu_info()` indexes `socket_cpumask[socket]` with that id and may store `secondary_socket_cpumask` there (115-118). `set_cpu_sibling_map()` then sets a bit through that slot (260), and the TSC_ADJUST code reads and writes `tsc_adjust[socket]` (`time.c:2383-2407`). None of these checks `socket < nr_sockets`, while `psr.c` does (820, 1259).

Reach. dom0 hot-adds a CPU (`XENPF_cpu_hotadd`, then `XENPF_cpu_online`) whose firmware-assigned APIC ID maps to a package id at or above the estimate, for example because empty sockets have sparse APIC IDs. Only hardware and dom0 are involved.

Effect. Xen reads and writes pointer slots past `socket_cpumask[]`, then sets a bit through whatever pointer it read. That corrupts Xen's heap.

Newer code and r43. r43, staging and dev-qubes have the same code. It is related to X44-0341-01, another array sized at boot and indexed through a hot-added CPU. The X44-0341 ledger's `smp_store_cpu_info` row doesn't mention it. No earlier report found.

## LEAD V-044-02 | xen/arch/x86/mpparse.c:725 | efi_check_config() accepts the EFI MP floating pointer only when its checksum is wrong
VERDICT V-044-02: code-note

Code. `mpf_checksum()` returns the byte sum (`mpparse.c:123-131`), and a valid structure sums to 0. `smp_scan_config()` tests it with `!mpf_checksum(...)` (678), and `smp_read_mpc()` treats a non-zero sum as an error (311). `efi_check_config()` tests `mpf_checksum((void *)mpf, 16)` without the `!` (725). So it takes an EFI-provided MP table only when the checksum is wrong, and drops a valid one.

Reach. Boot only, on firmware data (`efi.mps`). Modern firmware rarely provides an MP table, and ACPI's MADT is used when it is present.

Effect. On an EFI system with a valid MP table and no usable MADT (or with `acpi=off`), Xen ignores the MP table, and it would accept a corrupt one.

Newer code and r43. The check has been this way since 0d49168c8f ("x86-64: EFI MPS support", 2011). r43, staging and dev-qubes have the same code. XF44-0337 noted it in the checks column of its `efi_check_config` ledger row but didn't raise a lead.

## Other hits

| Lead | Hits | Why no new lead |
|---|---|---|
| X44-0336-01 | `ioapic_guest_read`, `io_apic_read_remap_rte`, `amd_iommu_read_ioapic_from_ire`, `iommu_read_apic_from_ire` | The same chain, covered by XV-017 and XV-037. |
| X44-0336-01 | `apic_pin_2_gsi_irq`, `pin_2_irq`, `add_pin_to_irq`, `replace_pin_at_irq` | The unchecked pin from `ioapic_guest_write()` is X44-0282-02 (V-017-02); the other callers pass pins that Xen computed. |
| X44-0336-01 | `init_apic_pin_2_ir_idx`, `ioapic_id_to_index`, `gsi_vioapic`, vPCI register lookup | Boot init, a sentinel return value, or lookups with their own bounds. |
| X44-0337-01 | `mp_register_gsi` ("No IOAPIC for GSI", KERN_WARNING) | Only dom0 and PVH-dom0 callers. |
| X44-0337-01 | `gsi_2_irq`, `apic_pin_2_gsi_irq`, `highest_gsi`, `io_apic_gsi_base` | Parts of the same path. The only caller of `gsi_2_irq()` is the gsi_permission handler (`x86/domctl.c:302`). |
| X44-0337-01 | `XEN_DOMCTL_ioport_mapping` messages before `xsm_ioport_mapping()` (`x86/domctl.c:698`, `706`) | Also before XSM, but they use `XENLOG_G_ERR`, which the console rate-limits. |
| X44-0337-01 | `dump_hypercall`, `hvm_physdev_op`, console rate-limit helpers | Unrelated. |
| X44-0337-02 | `irq_to_vector`, `create_irq`, `pirq_spin_lock_irq_desc`, `init_one_irq_desc`, `assert_gsi`, `hvm_gsi_assert`, `hvm_gsi_eoi` | Each bounds its irq or GSI: `irq_to_vector()` has a BUG_ON at `nr_irqs`, and HVM GSIs are checked against `nr_gsis`. |
| X44-0339-01 | `next_boot_module_index`, `consider_modules`, `initial_images_nrpages`, `free_boot_modules`, `release_boot_module` | They run after the clamp at `setup.c:1317-1324`. Between `multiboot_fill_boot_info()` and the clamp, only `early_microcode_init()` uses the count. |
| X44-0339-01 | `mbi2_reloc`, head.S symbols, zstd, libelf, `get_reserved_device_memory` | Other code, with its own bounds. |
| X44-0339-02 | `erst_exec_move_data` (`drivers/acpi/apei/erst.c:244-276`) | It does the same `memmove()` over two separate mappings, but both bases and the length come from the firmware's ERST action table, and it runs for MCE logging. No untrusted input, and firmware is trusted. |
| X44-0339-02 | `tboot_copy_memory` | A byte copy from a fixmap into a Xen buffer; the two can't overlap. |
| X44-0339-02 | `copy_mem` (boot/reloc.c), `memmove`, `gnttab_copy_buf`, `__hvm_copy`, `copy_domain_page` | Single mappings or separate buffers. |
| X44-0340-01 | `heap_init_late`, `init_xenheap_pages`, `xenheap_max_mfn`, `alloc_xenheap_pages`, `memory_add`, `mem_hotadd_check` | The allocator and hot-add side of the same issue; the upstream fix changed only `__start_xen()`. |
| X44-0341-01 | Other `num_present_cpus()` users: `console.c:1170`, `amd/iommu_init.c:1022`, `vtd/qinval.c:515`, `io_apic.c:2510`, `2521`, `platform_hypercall.c:803` | Sizes, counts or comparisons; none of them indexes an array by CPU id. The VT-d queue waits when it is full. |
| X44-0341-01 | `init_percpu_area`, `percpu_init_areas`, `numa_init_array` | Arrays sized by NR_CPUS. `socket_cpumask[]` and `tsc_adjust[]` are V-044-01. |
| X44-0341-02 | `psr_cpu_fini`, `get_socket_cpu` | Covered by X44-0287-02 (XV-038, code-note). |
| X44-0341-02 | `remove_siblinginfo` (`smpboot.c:1279`), `time.c:2383` | They run for a CPU whose slot `smp_store_cpu_info()` has just set. |
| X44-0341-03 | `mce.c` `cpu_callback` and `cpu_bank_alloc`, x2apic `update_clusterinfo`, `timer.c`, `percpu.c`, `cpu_idle.c` | They keep a parked CPU's state on CPU_UP_CANCELED and CPU_DEAD. Only `cpu_smpboot_alloc()`'s own error path frees with `remove` set. |
| X44-0341-03 | `cleanup_cpu_root_pgt`, the IOMMU `cpu_callback`, domain teardown helpers | Unrelated. |
| X44-0343-01 | `__spec_ctrl_enter_idle`, `spec_ctrl_exit_idle` | The idle path, already X44-0180-02 (XV-019, needs-lab). |
| X44-0343-01 | `spec_ctrl_init_domain`, `default_scf` | Domains are created after boot and see the final values; `default_scf` is final before line 2149. |
| X44-0343-02 | srb-lock relaxation (`spec_ctrl.c:2402-2405`) | Also depends on the TSX state, but errs safe: it keeps the lock when TSX stays enabled or `unpriv-mmio` is set. |
| X44-0343-02 | `tsx_init`, `guest_common_default_feature_adjustments` | They hide RTM only when `rtm_disabled`, which the lead relies on. |
| X44-0343-02 | `tsa_calculations` | AMD only; unrelated. |
| X44-0343-03 | `its_calculations` | The same CPUs as linux-next; Xen tests eIBRS where Linux uses steppings. |
| X44-0343-03 | `rfds_calculations` | The same models as linux-next. |
| X44-0343-03 | `l1tf_calculations`, `retpoline_calculations`, `rsb_is_full_width`, `mds_calculations` | Unknown models get the safe answer, or newer parts enumerate a `*_NO` bit; these lists include Skylake client where it matters. |
| X44-0343-03 | `has_div_vuln`, `has_if_pschange_mc`, LBR and errata lists | DIV is Zen1 only. The others aren't isolation mitigations under Qubes defaults; `ept=exec-sp` is set explicitly. |

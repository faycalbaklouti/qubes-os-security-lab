VERDICT X44-0336-01: duplicate XV-017:X44-0156-03 and XV-017:V-017-01
VERDICT X44-0337-01: duplicate XV-001B:X44-0005-04
VERDICT X44-0337-02: code-note
VERDICT X44-0339-01: code-note
VERDICT X44-0339-02: code-note
VERDICT X44-0340-01: duplicate upstream f93ffa1309 ("x86: invoke xenheap_max_mfn() unconditionally")
VERDICT X44-0341-01: code-note
VERDICT X44-0341-02: code-note
VERDICT X44-0341-03: code-note
VERDICT X44-0343-01: needs-lab
VERDICT X44-0343-02: needs-lab
VERDICT X44-0343-03: needs-lab

# XV-044: second review of the leads of XF44-0334 to XF44-0343

All ten finder lanes ran on `ai-gateway/gemini/gemini-4-neon`. This review ran on `anthropic/claude-opus-5-5`, so it is a second model family. XF44-0334, XF44-0335, XF44-0338 and XF44-0342 raised no leads. The other six raised the 12 leads above. I worked from each lead's header line and the code. I used the finders' text only to see which call path a lead meant, and wrote every description below myself.

Code checked:

- r44: `/srv/lanes/xenwave/trees/r44` (RELEASE-4.22.0 plus qubes-vmm-xen `main` 9b0525df4bcc). Line numbers are r44 unless stated otherwise.
- r43: `/srv/lanes/xenwave/trees/r43` (RELEASE-4.19.6 plus `release4.3` 60777e871b5a).
- QubesOS/xen `dev-qubes` 119f9b8f47 (`/srv/qubes-lab/repos/xen` on aws, fetched 21 Dec 05:10 UTC).
- Upstream xen.git `staging` 4d908c5ec8 (18 Dec 2026) and `stable-4.22` 59e7e39179 (`XEN-WAVE-SETUP-20261219/work/xen.git` on aws).
- For X44-0343-03 only: linux-next 3d13cb0c61f3 (14 Dec 2026) and Intel's microcode release notes.

Qubes defaults that decide reach here:

- GRUB adds `console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096` (qubes-anaconda `qubesos.conf:56`).
- The hypervisor has `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` built in (`xen/.config:105`). `CONFIG_CMDLINE_OVERRIDE` is off, so this line is parsed before the bootloader's (`xen/common/kernel.c:215-226`).
- XSM is off, so the dummy policy decides, and dom0 is PV.
- `domctl` has `do` in the pv64, hvm32 and hvm64 columns of the hypercall table (`xen/include/hypercall-defs.c:230`, `278`).

## X44-0336-01 | xen/arch/x86/include/asm/io_apic.h:152

Verdict: duplicate. XV-017 already judged both remap readers this lead ends in: X44-0156-03 for AMD and V-017-01 for VT-d, both code-note. XV-037 marked X44-0282-01, the same chain seen from `ioapic_guest_read()`, as a duplicate of those two.

Code. `ioapic_reg_remapped()` (`io_apic.h:140`) checks only `reg >= 0x10`. So `io_apic_read()` (150-155) sends any larger register number to `iommu_read_apic_from_ire()` (`drivers/passthrough/x86/iommu.c:173-176`). Both remap readers turn it into a pin with `(reg - 0x10) / 2` and index a per-IO-APIC table with no upper bound: `apic_pin_2_ir_idx[apic][ioapic_pin]` (`vtd/intremap.c:399`, `406`) and `ioapic_sbdf[idx].pin_2_idx[pin]` (`amd/iommu_intr.c:371`, `381`). Each table has `nr_ioapic_entries[apic]` entries.

Reach. Xen's own callers pass `0x10 + 2 * pin` with a pin below `nr_ioapic_entries[]`. The only caller-chosen register comes from `ioapic_guest_read()` (`io_apic.c:2195-2208`), which `PHYSDEVOP_apic_read` (`physdev.c:382-394`) reaches after `xsm_apic(XSM_PRIV)` (`xsm/dummy.h:626-631`). Under the dummy policy only dom0 passes that check.

Effect. Xen reads past the table, and the value it reads selects an IRTE. dom0 only.

Newer code and r43. The same code is in r43 (`io_apic.h:139`), dev-qubes and staging. No XSA touches these files (`xsa-history.tsv`).

## X44-0337-01 | xen/arch/x86/mpparse.c:862

Verdict: duplicate of XV-001B:X44-0005-04, which reported the same call at its `domctl.c:302` call site. XV-001B judged it needs-lab, but its review ran on the finder's own model family. This cross-family check agrees with that reach and with needs-lab.

Code. In r44, `do_domctl()` hands `XEN_DOMCTL_gsi_permission` to `arch_do_domctl()` at `common/domctl.c:538-542`, before the general `xsm_domctl()` call at 550. The dummy `xsm_domctl()` even treats this sub-op as unreachable (`xsm/dummy.h:161`, `169`). The handler (`x86/domctl.c:291-319`) calls `gsi_2_irq(gsi)` (302) before `xsm_irq_permission(XSM_PRIV)` (309). `gsi_2_irq()` (`io_apic.c:997-1014`) returns -ERANGE above `highest_gsi()`. Otherwise it calls `mp_find_ioapic()`, which prints `"ERROR: Unable to locate IOAPIC for GSI %u"` with `KERN_ERR` when no IO-APIC range covers the GSI. `KERN_ERR` is `XENLOG_ERR` (`xen/config.h:55`, `71`), a non-guest level, and release builds always print those without a rate limit (`drivers/char/console.c:152-153`).

Reach. Any HVM, PVH or PV domain can make the call, because `domctl` is in all three hypercall tables. `do_domctl()` needs only an existing domain id in `op->domain` (`common/domctl.c:369-373`). The message needs a GSI inside a gap between IO-APIC GSI ranges, at or below `highest_gsi()`. Hosts whose IO-APIC ranges run contiguously from 0 never print it. On every host, the return codes (-ERANGE, -EINVAL, -EPERM) tell any guest how the host's GSIs are laid out.

Effect. The guest chooses one console line per hypercall and can repeat it, which fills the Xen console ring and pushes older messages out. There is no memory-safety effect.

Test (for X44-0005-04). Use a host with a gap between IO-APIC GSI ranges; the `xl dmesg` lines "IOAPIC[n]: ... GSI a-b" show the ranges. A PVH qube that issues `XEN_DOMCTL_gsi_permission` for a GSI in the gap should get -EINVAL, and each call should add one "Unable to locate IOAPIC" line with no "messages suppressed" line. A GSI above the highest one should get -ERANGE and print nothing.

Newer code and r43. dev-qubes (`common/domctl.c:556`) and staging have the same code. r43 has no `XEN_DOMCTL_gsi_permission`, and its `mp_find_ioapic()` (`mpparse.c:856`) is reached only from boot and dom0 paths.

Note on XV-002. Its reach note for X44-0018-01 says HVM and PVH guests get -ENOSYS for `domctl`. The table at `hypercall-defs.c:278` has `do` in the hvm32 and hvm64 columns, so ordinary qubes reach those pre-XSM sub-ops too, not only PV stub domains.

## X44-0337-02 | xen/arch/x86/mpparse.c:1080

Verdict: code-note.

Code. `mp_register_gsi()` (`mpparse.c:1038-1108`) takes `irq_to_desc(gsi)` at 1080. That is `&irq_desc[gsi]` (`include/xen/irq.h:110`), and `irq_desc` holds `nr_irqs` entries (`arch/x86/irq.c:429`). The only check before it is `mp_find_ioapic()`, which bounds the GSI by the IO-APIC ranges, not by `nr_irqs`.

Reach. There are two callers. `PHYSDEVOP_setup_gsi` (`physdev.c:595-608`) requires `gsi < nr_irqs_gsi` and `XSM_PRIV` (dom0), and `ioapic_init()` keeps `nr_irqs_gsi <= nr_irqs` (`io_apic.c:2482-2514`), so that path stays in bounds. `vioapic_hwdom_map_gsi()` (`hvm/vioapic.c:168-212`) runs only for a PVH hardware domain, with the GSI of one of its vIO-APIC pins. Default sizing gives `nr_irqs >= 8 * nr_irqs_gsi >= highest_gsi() + 1` (`io_apic.c:2482`, `2508-2511`), so that path stays in bounds too. A pin's GSI can exceed `nr_irqs` only when an administrator sets `nr_irqs=` or `max_gsi_irqs=` below the host's highest GSI. Qubes runs a PV dom0, so the second caller isn't used at all.

Effect. Xen accesses an `irq_desc` entry (its lock and status) past the array when PVH dom0 unmasks such a pin. Only dom0 and the boot configuration can cause it.

Newer code and r43. The same code is in r43, dev-qubes and staging. No earlier report found.

## X44-0339-01 | xen/arch/x86/setup.c:312

Verdict: code-note.

Code. `multiboot_fill_boot_info()` (`setup.c:305-363`) copies the loader's module count into `bi->nr_modules` (312). It fills at most `MAX_NR_BOOTMODS` (63) entries of `bi->mods[MAX_NR_BOOTMODS + 1]` (335; `bootinfo.h:17`, `35`). The count is clamped only at 1317-1324, after `early_microcode_init(bi)` at 1247. `early_microcode_load()` (`cpu/microcode/core.c:765` onwards) uses the unclamped count. With `ucode=scan` it reads and maps `bi->mods[idx]` for every `idx < nr_modules` (784-793). With `ucode=<n>` or a negative index it checks the index against the same count (829-836) and then writes `bi->mods[idx].kind` (844). With 65 or more modules it therefore reads past `mods[]` into `domains[]` (`bootinfo.h:36`) and beyond, and may write there.

Reach. The count comes from the multiboot information that the bootloader builds from the boot entry. No guest is involved. Qubes boots with `ucode=scan`.

Effect. Xen reads, and may write, past `mods[]` in `.initdata` while booting an entry with 65 or more modules. Whoever controls the boot entry controls Xen anyway.

Newer code and r43. staging has the same order (1263 against 1335-1341), and so does dev-qubes. r43 clamps `mods_count` at `setup.c:1132-1137`, before `early_microcode_init()` at 1327, so it is not affected. No earlier report found.

## X44-0339-02 | xen/arch/x86/setup.c:562

Verdict: code-note.

Code. `move_memory()` (`setup.c:533-570`) maps the source first and the destination second (559-560). `bootstrap_map_addr()` (490-521) hands out rising addresses from `map_cur`, so the destination alias always lies above the source alias. Xen's `memmove()` (`string.c:10-30`) then always copies backwards. When the physical ranges overlap with the destination below the source, a backwards copy overwrites source bytes before it reads them. The outer loop also advances forwards one chunk at a time; a chunk is 1 GiB minus 16 MiB, halved above 16 MiB. That corrupts an upward overlapping move larger than one chunk. Finally, `unsigned int size` truncates `paddr_t` module sizes of 4 GiB or more.

Reach. The only caller is the module relocation loop in `__start_xen()` (1599-1622). `consider_modules()` (692-722) skips the module being moved (`this_mod`), so its new place may overlap its old one. A module with headroom, the dom0 bzImage, is moved whenever `s < end`, even downwards, to `end - size + headroom`. A downward overlap needs the kernel to sit already within about one module size of the 2 MiB-rounded end of the top usable RAM region. With RAM above 4 GiB the kernel usually moves to a different, higher region, and nothing overlaps. The inputs are the bootloader's module placement and the firmware memory map. No guest is involved.

Effect. The dom0 kernel or initrd is corrupted, so dom0 fails to boot.

Newer code and r43. r43 has the same order: it maps the source with `bootstrap_map()` first, then the destination. The logic dates from 5a77180011 (2010) and survived the 2024 conversion to `bootstrap_map_addr()` (e33e18df05, c960871c7c, 2c3294775e). staging and dev-qubes are the same. No earlier report found.

## X44-0340-01 | xen/arch/x86/setup.c:1909

Verdict: duplicate of upstream f93ffa1309.

Code. In r44, `__start_xen()` calls `xenheap_max_mfn(lo)` only inside `if ( max_page - 1 > virt_to_mfn(HYPERVISOR_VIRT_END - 1) )` (1908-1916), and only when `highmem_start` is 0. `highmem_start` is also 0 by default (1524-1529). So a host whose boot memory fits in the 5 TiB short directmap gets no xenheap limit. Memory hot-added later above that boundary can then be handed out as xenheap pages that PV guests' page tables don't map.

Reach. Memory hot-add is `XENPF_mem_hotadd`, a dom0-only platform op, and it needs hardware with hot-pluggable memory above 5 TiB.

Effect. Per the upstream commit message, Xen's accesses to such xenheap pages from PV guest context either fault or reach guest-controlled memory.

Newer code and r43. Jan Beulich's f93ffa1309 (2 Nov 2026, Reported-by George Dunlap, Fixes adc5afbf1c70) moves the call out of that block, so it no longer depends on boot memory size. The commit is in master, staging and dev-qubes 119f9b8f47. It is not in stable-4.22 59e7e39179, r44 or r43 (`setup.c:1744-1745`). On Qubes hardware, backporting it would change nothing in practice.

## X44-0341-01 | xen/arch/x86/smpboot.c:690

Verdict: code-note.

Code. `init_stubs()` (`smpboot.c:688-703`, called at `setup.c:2092`) allocates `stubs[]` with `num_present_cpus()` entries. `assign_stub_page(cpu)` (648-686) reads `stubs[cpu]` (651) and `stubs[cpu - 1]` (662), writes `stubs[cpu]` (675), and maps the page it names as the CPU's RX stub page (679-681). `cpu_smpboot_free()` reads `stubs[cpu]` again (1018). CPU ids at boot run without gaps from 0, because `alloc_cpu_id()` returns the first id not in `cpu_present_map` (549-557). `nr_cpu_ids`, however, also counts disabled, hot-pluggable MADT entries (`mpparse.c:70-100`). So a CPU that `cpu_add()` (1335-1402) adds later gets an id at or above the size of `stubs[]`.

Reach. `XENPF_cpu_hotadd` followed by `XENPF_cpu_online`, both dom0-only platform ops, on hardware with CPU hot-add.

Effect. When such a CPU is brought up, `assign_stub_page()` reads past the array. If the word there isn't `INVALID_PADDR`, Xen maps that physical address as the stub page, and later stub writes land in it. Otherwise Xen writes a new page address past the array. The result is heap corruption, or a write to an arbitrary physical page, and only dom0 can trigger it.

Newer code and r43. 4f2c223c59 (Jason Andryuk, June 2026) added the array. It is in 4.22.0-rc2 and later, stable-4.22, staging and dev-qubes. r43 keeps the stub address per CPU (`alloc_stub_page()`, r43 `smpboot.c:653`, `1108`) and is not affected. Sizing the array by `nr_cpu_ids` would match how CPU ids are handed out. No earlier report found.

## X44-0341-02 | xen/arch/x86/smpboot.c:988

Verdict: code-note.

Code. `cpu_smpboot_free()` frees `socket_cpumask[socket]` and sets it to NULL once it is empty (988-991). The guard assumes that a CPU with a valid `apicid` has a non-NULL slot. The slot is filled only on the AP itself, in `smp_store_cpu_info()` (115-118). `cpu_data[cpu]` is reset only when a CPU is removed outside suspend (999-1001). So a CPU that is parked keeps its `apicid`; parking is the default on Intel with MCE (`cpu/common.c:436`). A CPU taken down for S3 keeps it too.

When every CPU of a socket other than CPU 0's goes offline, the last free leaves that socket's slot NULL. Suppose `cpu_up()` of one of those CPUs then fails before the AP runs `smp_store_cpu_info()`. That happens either through a `do_boot_cpu()` error, then CPU_UP_CANCELED, then line 1152, or through a `cpu_smpboot_alloc()` failure at 1134. Either way the call reaches `cpumask_empty(NULL)`.

Reach. dom0's CPU offline and online operations, or S3, on a multi-socket host, together with a failed CPU bring-up. CPU 0 can't go offline (`common/cpu.c:118`), so socket 0's mask is never freed and single-socket hosts can't hit this.

Effect. Xen reads a NULL pointer, which crashes the host.

Newer code and r43. dev-qubes and staging have the same code. r43 has the same flaw behind a different guard, `c[cpu].apicid != boot_cpu_data.apicid` (r43 `smpboot.c:971-972`). X44-0287-02 (`psr.c`, XV-038 code-note) is related but separate.

## X44-0341-03 | xen/arch/x86/smpboot.c:1134

Verdict: code-note.

Code. When a parked CPU comes back, `cpu_smpboot_alloc()` reuses its stack, GDT and IDT (1069-1103) and clears its `cpu_info` (1074). If a later step fails, the error path calls `cpu_smpboot_free(cpu, true)` (1133-1134), which frees that stack, GDT and IDT. The steps that can fail are `assign_stub_page()`, `setup_cpu_root_pgt()`, the `secondary_socket_cpumask` allocation and the cpumask allocations. The notifier itself passes `!park_offline_cpus` for CPU_UP_CANCELED and CPU_DEAD (1150-1152). The comment above `cpu_smpboot_free()` (972-977) says parked CPUs still need these structures. The other parking-aware notifiers keep them: `mce.c:714-730`, `genapic/x2apic.c` `update_clusterinfo()`, `common/timer.c:666-677` and `common/percpu.c`.

Reach. dom0 brings a parked CPU online, through `XENPF_cpu_online` or S3 resume, while a Xen allocation fails.

Effect. The parked CPU keeps running on freed memory, so its next NMI or machine check can hang or reset the host. Only dom0 together with memory exhaustion can cause it.

Newer code and r43. r43, dev-qubes and staging have the same code. No earlier report found.

## X44-0343-01 | xen/arch/x86/spec_ctrl.c:2149

Verdict: needs-lab.

Code. `init_speculation_mitigations()` copies `default_xen_spec_ctrl` into CPU 0's `cpu_info->xen_spec_ctrl` at 2149, with `init_shadow_spec_ctrl_state(get_cpu_info())` (`spec_ctrl.h:101-113`). It calls `bhi_calculations()` only later, at 2413. That function adds `SPEC_CTRL_BHI_DIS_S` to `default_xen_spec_ctrl` (1713), and when it uses BHI_DIS_S it turns the BHB software sequences off (1715-1724, 1740-1742).

Nothing refreshes CPU 0's copy afterwards. `init_shadow_spec_ctrl_state()` is the only writer of that field: `setup.c:1157`, `spec_ctrl.c:2149`, and `smpboot.c:1078` for the APs. The delayed-MSR code writes only the MSR and `last_spec_ctrl` (`setup.c:2229-2235`), and then copies the stale `cpu_info` onto the BSP stack (2238-2239).

Every entry from a guest loads that field into MSR_SPEC_CTRL: `hvm/vmx/entry.S:52`, `hvm/svm/entry.S:140`, and `spec_ctrl_asm.h:208`, `211`, `427`. Leaving idle does the same (`spec_ctrl.h:177`). The APs get the final value, because their `cpu_info` is set up when they are brought up. After line 2149 nothing else changes `default_xen_spec_ctrl` or `default_scf`.

Reach. Any HVM, PVH or PV vCPU that runs on CPU 0 can trigger it; Qubes doesn't pin vCPUs. The host must be Intel with BHI_CTRL and `cpu_has_bug_bhi()` true, that is Family 6 with eIBRS and no BHI_NO (1678-1692): Alder Lake and later Core parts, common Qubes hosts. The spec-ctrl options are the defaults.

Effect. On CPU 0 only, Xen runs after every guest exit with neither BHI_DIS_S nor a BHB-clearing sequence, so XSA-456's BHI mitigation is missing there. Whether a guest can turn this into a leak of Xen memory depends on the CPU and on usable gadgets in Xen. That is why this isn't confirmed-source.

Test. On such a host, compare the MSR_SPEC_CTRL value that Xen uses after a guest exit on CPU 0 with the value on an AP. A lab build can do this by logging `cpu_info->xen_spec_ctrl` for each CPU once boot finishes. With the defect, bit 10 (0x400, BHI_DIS_S) is clear on CPU 0 and set on every AP, while the "Xen settings" line of `xl dmesg` shows `BHI_DIS_S+`.

Newer code and r43. The order dates from XSA-456's own commit, 62a1106415: in that version the BSP refresh is at 1917 and `bhi_calculations()` at 2163. r43 (2280 against 2546), stable-4.22, staging (2181 against 2449) and dev-qubes all have it. XF43-0112 raised the same defect on r43 as X43-0112-01, about 30 minutes after this lead and on the same model family. X44-0180-02 (XV-019 needs-lab: the idle path leaves MSR_SPEC_CTRL at 0) has a different cause. No tracker item covers this one.

## X44-0343-02 | xen/arch/x86/spec_ctrl.c:2377

The lead's header says 2378; the condition starts at 2377.

Verdict: needs-lab.

Code. Qubes builds `spec-ctrl=unpriv-mmio` into the hypervisor, so `opt_verw_mmio` becomes `cpu_has_fb_clear` (2274-2275). With SMT enabled in firmware, `opt_verw_mmio` alone sets `X86_FEATURE_SC_VERW_IDLE` (2311-2314). `hw_smt_enabled` is the hardware state, whatever `smt=` says. TAA handling disables TSX only when `(hw_smt_enabled && opt_smt) || !SC_VERW_IDLE` (2377-2379). Qubes' `smt=off` makes the first term false, and the MMIO-derived `SC_VERW_IDLE` makes the second false. So TSX stays enabled on a TAA-affected part, meaning one with TSX, MDS_NO and no TAA_NO (2356-2357).

On those parts VERW on guest entry is off by default, because MD_CLEAR has no useful effect on MDS_NO parts and RFDS_CLEAR and VERW_CLEAR are absent (2291-2298). `spec_ctrl_init_domain()` then adds VERW only for domains with an IOMMU (1851-1852), which means the passthrough qubes. Guest CPUID still offers RTM, because Xen hides it only when TSX was disabled (`cpu-policy.c:579-583`).

The test at 2377-2379 treats `SC_VERW_IDLE` as a sign that VERW scrubbing is in use. That stopped being true when XSA-404 added `opt_verw_mmio` to the condition that sets it.

Reach. Any qube without passthrough, under Qubes defaults. The host must be an Intel part that is affected by TAA, still has usable TSX and enumerates FB_CLEAR, with SMT enabled in firmware. Parts whose microcode forces TSX aborts aren't exposed.

Effect. Ordinary qubes get usable TSX and no VERW scrub on entry. TAA can then sample stale data left by Xen, or by the domain that ran before on the same core.

Test. On such a host with the default Qubes command line, a PVH qube without passthrough should see RTM in CPUID.7.0:EBX, and XBEGIN/XEND transactions in it should commit. Booting the same host with `tsx=0`, or with SMT disabled in firmware, should hide RTM and make XBEGIN abort. `xl dmesg` should list VERW only in its MMIO form.

Newer code and r43. r43 (2448, 2511-2513), stable-4.22, staging and dev-qubes all have the same code. XF43-0112 raised it as X43-0112-02, after this lead. No tracker item covers it. The proof for qubes-issues#11369 records the built-in `spec-ctrl=unpriv-mmio`, but not this interaction.

## X44-0343-03 | xen/arch/x86/spec_ctrl.c:1559

Verdict: needs-lab.

Code. `cpu_has_gds()` (1523-1579) handles a CPU with neither GDS_NO nor GDS_CTRL, and with AVX, through a model list (1558-1568: 0x55, 0x6a, 0x6c, 0x7e, 0x8c, 0x8d, 0x8e, 0x9e, 0xa5, 0xa6, 0xa7). Any other model falls to `return cpu_has_hypervisor` (1577), which is false on bare metal. Skylake client, family 6 models 0x4e and 0x5e, is missing from the list. `gds_calculations()` (1581-1673) therefore treats the CPU as unaffected. It synthesizes GDS_NO for guests (1652) and never reaches the AVX-disable fallback (1666-1672), which XSA-435 names as the only mitigation when there is no microcode. Because the function returns before that step, `spec-ctrl=gds-mit` can't turn the mitigation on either; only XSA-435's `cpuid=no-avx` workaround still works.

Outside facts. Linux has marked both models GDS-affected since c9f4c45c8ec3 (Dave Hansen, 29 Aug 2023, "x86/speculation: Mark all Skylake CPUs as vulnerable to GDS"). That commit fixes the original 8974eb588283, which had the same 11 models as Xen. Its message explains that Intel left client Skylake out of its GDS documentation because of the part's support status, not because it is unaffected. Intel's last microcode for 06-4e-03 and 06-5e-03 is microcode-20220510 (rev 0xf0), from before GDS, so these CPUs never get GDS_CTRL.

Reach. Any qube on a bare-metal 6th-gen Core (Skylake client) host. A nested lab can't show it, because under a hypervisor the default branch returns true.

Effect. Guests keep AVX2 gather instructions and are told GDS_NO. GDS (Downfall) can then sample stale vector data that Xen or another domain left on the same core; with `smt=off`, that means earlier contexts on the same thread. Xen applies no mitigation and gives guest kernels a false "not affected" signal.

Test. On a bare-metal Skylake client host, `xl dmesg` should have no "Mitigating GDS by disabling AVX" line. A PVH guest should see AVX and AVX2 and GDS_NO in ARCH_CAPS, and Linux in the guest should report gather_data_sampling as "Not affected".

Newer code and r43. r43, stable-4.22, staging and dev-qubes have the same 11-model list. XF43-0112 raised it as X43-0112-03, after this lead. No tracker item covers it.

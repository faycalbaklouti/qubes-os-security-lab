# Findings for Chunk X44-0344

Reviewed all 40 functions in chunk `X44-0344` (`r44`: `xen/arch/x86/srat.c`, `xen/arch/x86/tboot.c`, `xen/arch/x86/traps-setup.c`). Found 1 guest-reachable lead (`G` class) and 3 dom0/boot-only memory-safety `code-note` leads.

---

## LEAD X44-0344-01 | xen/arch/x86/srat.c:44 | Unprivileged PV64 stub domains reach pxm_to_node() pre-XSM with unsanitized pxm index into pxm2node[] (missing array_index_nospec)

- **Class:** Security lead (`BOOT -> G`; see `CLASS.md`).
- **Path from attacker to line:**
  1. PV64 domain (e.g., a Qubes PV64 stub domain) invokes `__HYPERVISOR_physdev_op(PHYSDEVOP_pci_device_add, arg)` (or `__HYPERVISOR_physdev_op_compat` -> `do_physdev_op_compat()` at `xen/arch/x86/compat.c:18-25`).
  2. `xen/include/hypercall-defs.c:270` (`pv64` column = `do`) dispatches directly to `do_physdev_op()` (`xen/arch/x86/physdev.c:191`), bypassing `hvm_physdev_op()`'s `is_hardware_domain(currd)` gate (`xen/arch/x86/hvm/hypercall.c:87-93`).
  3. `do_physdev_op()` falls through `default:` (`xen/arch/x86/physdev.c:654-656`) to `pci_physdev_op()` (`xen/drivers/pci/physdev.c:11`).
  4. `pci_physdev_op()` `case PHYSDEVOP_pci_device_add:` (`xen/drivers/pci/physdev.c:17-55`) checks `is_pci_passthrough_enabled()` (`true` on x86, `xen/arch/x86/include/asm/pci.h:55-58`), reads `add` from guest memory (`physdev.c:26`), and when `CONFIG_NUMA` is enabled and `add.flags & XEN_PCI_DEV_PXM`, copies an arbitrary 32-bit `pxm` (`physdev.c:46`) and calls `pxm_to_node(pxm)` (`physdev.c:49`) before `pci_add_device()` runs `xsm_resource_plug_pci(XSM_PRIV, ...)` (`xen/drivers/passthrough/pci.c:683`).
  5. `pxm_to_node()` (`xen/arch/x86/srat.c:40-52`) checks `pxm < ARRAY_SIZE(pxm2node)` and calls `node_found(pxm, pxm)` (`srat.c:34-38`).
- **Code defect:**
  ```c
  // xen/arch/x86/srat.c:34-46
  static inline bool node_found(unsigned idx, unsigned pxm)
  {
      return ((pxm2node[idx].pxm == pxm) &&
              (pxm2node[idx].node != NUMA_NO_NODE));
  }

  nodeid_t pxm_to_node(unsigned pxm)
  {
      unsigned i;

      if ((pxm < ARRAY_SIZE(pxm2node)) && node_found(pxm, pxm))
          return pxm2node[pxm].node;
  ```
  `pxm` is an attacker-controlled `uint32_t` (`0..0xffffffff`) used directly as an array index into `pxm2node[pxm]` after the bounds check `pxm < ARRAY_SIZE(pxm2node)` without `array_index_nospec(pxm, ARRAY_SIZE(pxm2node))`. Under branch misprediction, the CPU speculatively loads `pxm2node[pxm].pxm` at `&pxm2node + 8 * pxm` (up to 32 GiB past `pxm2node` in `.data.read_mostly`) and branches on `pxm2node[pxm].pxm == pxm` (deciding between returning early or scanning all 64 entries of `pxm2node[]`). Architecturally the access is bounds-checked, and the direct speculative oracle compares the loaded 32-bit word against the index `pxm` itself, so the gadget is narrow; the underlying reachability bug is also that `xen/drivers/pci/physdev.c:40-50` performs the `pxm` copy and `pxm_to_node()` lookup prior to `xsm_resource_plug_pci()`.
- **Preconditions (with Qubes defaults):**
  - Attacker controls a PV64 domain: **Qubes default** (every HVM qube including `sys-net` and `sys-usb` uses a PV64 Linux stub domain).
  - `CONFIG_NUMA=y`: **Qubes default** (`xen/.config`).
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`: **Qubes default** (`xen/.config`).
  - `CONFIG_XSM=n` (dummy policy): **Qubes default** (`xen/.config`); the XSM check runs only inside `pci_add_device()`, after `pxm_to_node()`.
- **Duplicate search:**
  - Newest upstream `xen` (`119f9b8f47` on `aws`): `xen/arch/x86/srat.c` is byte-identical to `r44`, and `xen/drivers/pci/physdev.c:17-55` is identical.
  - `xsa-history.tsv`: lists only `XSA-273` (`b03a57c9383b`, L1TF `l1tf_safe_maddr`) for `srat.c`; no XSA for `pxm_to_node` or `drivers/pci/physdev.c`.
  - Tracker (`/srv/qubes-lab/tracker`): grep for `pxm_to_node` returned 0 hits.
  - `r43`: identical `pxm_to_node()` and `node_found()` in `trees/r43/xen/arch/x86/srat.c`.
  - Variants (`xenidx.py similar r44:xen/arch/x86/srat.c:pxm_to_node`): checked `numa_node_to_arch_nid` (`srat.c:327`), `setup_node` (`srat.c:54`), `mfn_to_nid` (`numa.h:93`), `srat_detect_node` (`setup.c:415`); none are reachable with guest-controlled indices.
- **Ratings:**
  - `defect: low` — Speculative bounds-check bypass only (architecturally bounds-checked) with a narrow speculative oracle (`*(uint32_t *)((char *)pxm2node + 8*pxm) == pxm` and speculative OOB load); caller `pci_physdev_op()` should also check `xsm_resource_plug_pci()` before calling `pxm_to_node()`.
  - `trigger under Qubes defaults: high` — Every default HVM stub domain is PV64 and can reach `srat.c:44` directly via `PHYSDEVOP_pci_device_add` with `XEN_PCI_DEV_PXM` set under Qubes's default `CONFIG_NUMA=y` build.

---

## LEAD X44-0344-02 | xen/arch/x86/tboot.c:158 | code-note: update_iommu_mac() omits dma_pte_superpage() check and PADDR_MASK in dma_pte_addr(), causing wild directmap dereference and arbitrary physical reads on VT-d superpages during S3

- **Class:** `code-note` (not security under the threat model: dom0-only S3 suspend/resume and non-default Intel TXT/tboot; clear memory-safety bug).
- **Path to line:**
  1. Dom0 invokes `do_platform_op(XENPF_enter_acpi_sleep)` (`xen/arch/x86/platform_hypercall.c:254`, gated by `xsm_platform_op(XSM_PRIV)`).
  2. `acpi_enter_sleep()` (`xen/arch/x86/acpi/power.c:330`) -> `enter_state()` (`power.c:172`, runs on `idle_vcpu[0]`) -> `do_suspend_lowlevel()` -> `acpi_enter_sleep_state()` (`power.c:452`) -> `tboot_sleep()` (`power.c:406`) -> `tboot_shutdown(TB_SHUTDOWN_S3)` (`xen/arch/x86/tboot.c:295, 355`) -> `tboot_gen_domain_integrity()` (`tboot.c:197, 225`) -> `update_iommu_mac()` (`tboot.c:158-181`).
  3. Also reached on S3 resume via `enter_state()` (`power.c:239`) -> `tboot_s3_resume()` (`tboot.c:476, 492`) -> `tboot_gen_domain_integrity()` -> `update_iommu_mac()`.
- **Code defect:**
  ```c
  // xen/arch/x86/tboot.c:150-181
  #define dma_pte_present(p) (((p).val & 3) != 0)
  #define dma_pte_addr(p) ((p).val & PAGE_MASK_4K)
  #define agaw_to_level(val) ((val)+2)
  ...
  static void update_iommu_mac(vmac_ctx_t *ctx, uint64_t pt_maddr, int level)
  {
      ...
      pt_vaddr = (struct dma_pte *)map_domain_page(_mfn(paddr_to_pfn(pt_maddr)));
      vmac_update((void *)pt_vaddr, PAGE_SIZE, ctx);

      for ( i = 0; i < PTE_NUM; i++ )
      {
          pte = &pt_vaddr[i];
          if ( !dma_pte_present(*pte) )
              continue;

          if ( next_level >= 1 )
              update_iommu_mac(ctx, dma_pte_addr(*pte), next_level);
      }

      unmap_domain_page(pt_vaddr);
  }
  ```
  Two compounded memory-safety defects occur in `update_iommu_mac()` when walking a domain's Intel VT-d page tables:
  1. **Missing `PADDR_MASK` in local `dma_pte_addr(p)` (`tboot.c:153`):** Unlike `xen/drivers/passthrough/vtd/iommu.h:281` (`((p).val & PADDR_MASK & PAGE_MASK_4K)`), `tboot.c` omits `& PADDR_MASK`. Xen's VT-d code (`xen/drivers/passthrough/vtd/iommu.h:269`, `vtd/iommu.c:2147`, `xen/arch/x86/include/asm/pt-contig-markers.h:92`) stores contiguity markers in bits 52..55 (`DMA_PTE_CONTIG_MASK`) of present leaf PTEs, including contiguous 2 MiB and 1 GiB superpage PTEs. Because `update_iommu_mac()` does not skip superpages and does not mask out bits 52..63, `dma_pte_addr(*pte)` retains bits 52..55 (`pt_maddr >= 1ULL << 52`, `mfn >= 1ULL << 40`). On `idle_vcpu[0]`, `map_domain_page(_mfn(mfn))` (`xen/arch/x86/domain_page.c:77-78`) returns `mfn_to_virt(mfn)` outside the mapped directmap (or non-canonical), so `vmac_update(pt_vaddr, PAGE_SIZE, ctx)` immediately faults in Xen during S3 suspend.
  2. **Missing `dma_pte_superpage(*pte)` check (`tboot.c:173-177`):** Every VT-d walker in `xen/drivers/passthrough/vtd/iommu.c` (`:354`, `:790`, `:3079`, `:3143`) stops recursion when `dma_pte_superpage(*pte)` (`(pte->val & (1 << 7)) != 0`) is set. `update_iommu_mac()` omits this check. At `level == 3` (1 GiB superpage, `next_level == 2`), even without contig markers, it maps the first 4 KiB of the mapped data region as an L2 VT-d page table, interprets its 512 qwords as PTEs, and for each qword with bit 0 or 1 set recurses (`next_level == 1`) into `map_domain_page(_mfn((qword & PAGE_MASK_4K) >> 12))`, causing wild/arbitrary directmap or MMIO reads and crashing Xen. At `level == 2` (2 MiB superpage, `next_level == 1`), it maps and reads 4 KiB of mapped domain RAM or MMIO as a page table.
- **Preconditions (with Qubes defaults):**
  - `CONFIG_TBOOT=y`: **Qubes default** (`xen/.config`).
  - `create_dom0()` sets `XEN_DOMCTL_CDF_s3_integrity` unconditionally when `CONFIG_TBOOT=y` (`xen/arch/x86/setup.c:1042`).
  - `iommu_superpages = true` (`xen/drivers/passthrough/x86/iommu.c:36`) and `iommu_hwdom_passthrough = false` (`xen/drivers/passthrough/iommu.c:56`): **Qubes defaults**, and PV dom0 (Qubes default) uses dedicated VT-d page tables (`dio->arch.vtd.pgd_maddr != 0`).
  - Intel TXT / tboot measured launch (`tboot=<pa>` boot parameter so `g_tboot_shared != NULL`) plus Intel VT-d (`is_vtd == true`) and dom0 S3 suspend: **NOT Qubes default** (tboot is not enabled by default on Qubes OS).
- **Duplicate search:**
  - Newest upstream `xen` (`119f9b8f47` on `aws`): `xen/arch/x86/tboot.c` is byte-identical to `r44`.
  - `xsa-history.tsv`: no XSAs for `tboot.c`.
  - Tracker (`/srv/qubes-lab/tracker`): grep for `update_iommu_mac` returned 0 hits.
  - `r43`: identical `update_iommu_mac()` and `dma_pte_addr` macro in `trees/r43/xen/arch/x86/tboot.c`.
  - Variants (`xenidx.py similar r44:xen/arch/x86/tboot.c:update_iommu_mac`): checked `vtd/iommu.c:addr_to_dma_page_maddr` (uses `PADDR_MASK` and checks `dma_pte_superpage`), `vtd/iommu.c:domain_pgd_maddr`, `intel_iommu_map_page` — all proper VT-d walkers check `dma_pte_superpage` and mask with `PADDR_MASK`; only `tboot.c`'s private copy omitted both.
- **Ratings:**
  - `defect: high` — Deterministic wild directmap pointer dereference / Xen `#PF` crash and arbitrary physical/MMIO reads on normal Intel VT-d 2M/1G superpage mappings during tboot S3 suspend/resume.
  - `trigger under Qubes defaults: low` — Requires non-default Intel TXT/tboot launch (`tboot=<pa>`) and dom0-initiated S3 suspend; dom0 is trusted.

---

## LEAD X44-0344-03 | xen/arch/x86/srat.c:346 | code-note: __node_distance() reads acpi_slit->entry[] out of bounds when PXM >= locality_count (and slit_valid() lacks length validation)

- **Class:** `code-note` (not security under the threat model: dom0-only hotadd / firmware-only SLIT; clear memory-safety OOB read).
- **Path to line:**
  1. Host boots with a valid ACPI SLIT table (`acpi_slit != NULL`, mapped via `vmap_contig(mfn, PFN_UP(slit->header.length))` in `acpi_numa_slit_init()`, `srat.c:137-141`, typically 1 page surrounded by unmapped vmap guard pages).
  2. Dom0 invokes `do_platform_op(XENPF_cpu_hotadd)` (`xen/arch/x86/platform_hypercall.c:784`, gated by `xsm_platform_op(XSM_PRIV)` at `:254`) -> `cpu_add(apic_id, acpi_id, pxm)` (`xen/arch/x86/smpboot.c:1370`) -> `setup_node(pxm)` (`srat.c:54-90`) with an arbitrary `pxm >= acpi_slit->locality_count` (or firmware SRAT contains a sparse PXM `>= acpi_slit->locality_count`). `cpu_add()` binds `cpu_to_node[cpu] = node` via `srat_detect_node(cpu)` (`smpboot.c:1396`).
  3. Subsequent `idle_loop()` -> `scrub_free_pages()` -> `node_to_scrub(true)` (`xen/common/page_alloc.c:1314`) on that CPU, or dom0 `do_sysctl(XEN_SYSCTL_numainfo)` (`xen/common/sysctl.c:330`, gated by `xsm_sysctl(XSM_PRIV)` at `:45`) when that node index is `< last_node(node_online_map) + 1`, calls `__node_distance(a, b)` (`srat.c:339-354`).
- **Code defect:**
  ```c
  // xen/arch/x86/srat.c:339-348
  u8 __node_distance(nodeid_t a, nodeid_t b)
  {
      unsigned index;
      u8 slit_val;

      if (!acpi_slit)
          return a == b ? 10 : 20;
      index = acpi_slit->locality_count * numa_node_to_arch_nid(a);
      slit_val = acpi_slit->entry[index + numa_node_to_arch_nid(b)];
  ```
  `__node_distance()` never checks that `numa_node_to_arch_nid(a) < acpi_slit->locality_count` and `numa_node_to_arch_nid(b) < acpi_slit->locality_count` (and truncates the product `u64 * unsigned int` to 32-bit `unsigned index`). When a node's PXM is `>= acpi_slit->locality_count`, `acpi_slit->entry[index + pxm_b]` reads out of bounds past the `vmap_contig` SLIT allocation (hitting unmapped vmap guard pages and crashing Xen with `#PF`, or reading adjacent vmap memory and returning bytes via `XEN_SYSCTL_numainfo`). In addition, `slit_valid()` (`srat.c:110-125`) truncates 64-bit `slit->locality_count` to signed `int d` and never verifies `slit->header.length >= offsetof(struct acpi_table_slit, entry) + (u64)d * d`, allowing an OOB read during boot on malformed firmware SLIT tables.
- **Preconditions (with Qubes defaults):**
  - `CONFIG_NUMA=y` and `CONFIG_ACPI_NUMA=y`: **Qubes defaults** (`xen/.config`).
  - Host firmware exposes an ACPI SLIT table (`acpi_slit != NULL`, typical on multi-socket NUMA systems; uncommon on single-socket consumer laptops).
  - Trigger requires privileged dom0 `XENPF_cpu_hotadd` with `pxm >= acpi_slit->locality_count` (or sparse firmware SRAT/SLIT); no untrusted guest can trigger it.
- **Duplicate search:**
  - Newest upstream `xen` (`119f9b8f47` on `aws`): `xen/arch/x86/srat.c` is byte-identical to `r44`.
  - `xsa-history.tsv`: lists only `XSA-273` for `srat.c`.
  - Tracker (`/srv/qubes-lab/tracker`): grep for `__node_distance` and `slit_valid` returned 0 hits.
  - `r43`: identical `__node_distance()` and `slit_valid()` in `trees/r43/xen/arch/x86/srat.c`.
  - Variants (`xenidx.py similar r44:xen/arch/x86/srat.c:__node_distance`): no other SLIT indexers exist in the x86 tree.
- **Ratings:**
  - `defect: medium` — Unbounded out-of-bounds read past `vmap_contig` allocation in Xen (`#PF` crash or adjacent vmap byte read).
  - `trigger under Qubes defaults: low` — Requires a NUMA system with an ACPI SLIT table plus privileged dom0 CPU hotadd with out-of-range PXM (or mismatched firmware SRAT/SLIT); dom0 and firmware are trusted.

---

## LEAD X44-0344-04 | xen/arch/x86/tboot.c:282 | code-note: tboot_gen_frametable_integrity() truncates 64-bit frametable span to 32-bit unsigned int mbytes in vmac_update(), causing OOB read crash on 512 GiB hosts

- **Class:** `code-note` (not security under the threat model: dom0-only S3 suspend/resume under non-default Intel TXT/tboot; clear integer truncation / OOB read bug).
- **Path to line:**
  1. Dom0 initiates S3 suspend (`do_platform_op(XENPF_enter_acpi_sleep)` gated by `xsm_platform_op(XSM_PRIV)` at `platform_hypercall.c:254`) -> `enter_state()` (`power.c:172`) -> `tboot_sleep()` -> `tboot_shutdown(TB_SHUTDOWN_S3)` (`tboot.c:356`) -> `tboot_gen_frametable_integrity()` (`tboot.c:267-293`), and symmetrically on S3 resume via `tboot_s3_resume()` (`tboot.c:487`).
- **Code defect:**
  ```c
  // xen/arch/x86/tboot.c:276-288
  for ( sidx = 0; ; sidx = nidx )
  {
      eidx = find_next_zero_bit(pdx_group_valid, max_idx, sidx);
      nidx = find_next_bit(pdx_group_valid, max_idx, eidx);
      if ( nidx >= max_idx )
          break;
      vmac_update((uint8_t *)pdx_to_page(sidx * PDX_GROUP_COUNT),
                  (eidx - sidx) * PDX_GROUP_COUNT * sizeof(*frame_table),
                  &ctx);
  }
  vmac_update((uint8_t *)pdx_to_page(sidx * PDX_GROUP_COUNT),
              (max_pdx - sidx * PDX_GROUP_COUNT) * sizeof(*frame_table),
              &ctx);
  ```
  `vmac_update` expands to `vhash_update(unsigned char m[], unsigned int mbytes, vmac_ctx_t *ctx)` (`xen/include/crypto/vmac.h:122-126`), whose length parameter `mbytes` is a 32-bit `unsigned int` and requires `mbytes` to be a positive multiple of `VMAC_NHBYTES` (128). In `xen/crypto/vmac.c:722-746`:
  ```c
  i = mbytes / VMAC_NHBYTES;  /* Must be non-zero */
  ...
  if ( ! ctx->first_block_processed) {
      ctx->first_block_processed = 1;
      nh_vmac_nhbytes(mptr,kptr,VMAC_NHBYTES/8,rh,rl);
      ...
      mptr += (VMAC_NHBYTES/sizeof(uint64_t));
      i--;
  }
  while (i--) { ... }
  ```
  Under Qubes's default `!CONFIG_BIGMEM` build (`sizeof(*frame_table) == 32` bytes), a contiguous PDX span of 512 GiB (`134,217,728` pages, `max_pdx == 1 << 27`) has frametable size `134,217,728 * 32 = 4,294,967,296` bytes (`0x100000000ULL`), which truncates to `mbytes == 0` (or `< 128` for `512 GiB + 0..12 KiB`). When `sidx == 0` (`ctx.first_block_processed == 0`), `i` starts at `0`, `i--` makes `i == -1`, and `while (i--)` iterates `UINT_MAX` times, reading up to 512 GiB past `frame_table` until crashing Xen with `#PF`. For any contiguous PDX span `> 512 GiB` (`> 341 GiB` if `CONFIG_BIGMEM=y` where `sizeof(*frame_table) == 48`), `mbytes` silently wraps mod 4 GiB and omits the remainder of `frame_table` from the S3 integrity MAC. Furthermore, `(eidx - sidx) * PDX_GROUP_COUNT` on line 283 is computed in 32-bit `unsigned int` before widening, and any `max_pdx % 4 != 0` drops the final 32-96 bytes of `frame_table` because `vhash_update()` truncates `mbytes / 128`.
- **Preconditions (with Qubes defaults):**
  - `CONFIG_TBOOT=y`, `CONFIG_BIGMEM=n`: **Qubes defaults** (`xen/.config`).
  - Intel TXT / tboot measured launch (`tboot=<pa>`), >= 512 GiB RAM (contiguous PDX >= `2^27` pages), and dom0-initiated S3 suspend: **NOT Qubes default**.
- **Duplicate search:**
  - Newest upstream `xen` (`119f9b8f47` on `aws`): `xen/arch/x86/tboot.c` is byte-identical to `r44`.
  - `xsa-history.tsv`: no XSAs for `tboot.c`.
  - Tracker (`/srv/qubes-lab/tracker`): grep for `tboot_gen_` returned 0 hits.
  - `r43`: identical `tboot_gen_frametable_integrity()` loop in `trees/r43/xen/arch/x86/tboot.c`.
  - Variants (`xenidx.py similar r44:xen/arch/x86/tboot.c:tboot_gen_frametable_integrity`): checked `tboot_gen_domain_integrity` and `tboot_gen_xenheap_integrity` — both pass `PAGE_SIZE` (4096) per `vmac_update()` call, so they are unaffected.
- **Ratings:**
  - `defect: medium` — Deterministic Xen OOB read crash (`#PF`) during S3 suspend on 512 GiB contiguous PDX hosts and silent frametable integrity truncation above 512 GiB under tboot.
  - `trigger under Qubes defaults: low` — Requires non-default Intel TXT/tboot launch, >= 512 GiB host RAM, and dom0 S3 suspend; dom0 is trusted.

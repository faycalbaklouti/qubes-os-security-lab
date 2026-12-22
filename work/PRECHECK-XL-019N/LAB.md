# XL-019N Lab Verification: X44-0160-01, X44-0163-03, X44-0164-03

## X44-0160-01 — `pci_get_real_pdev()` returns NULL for 5 of 17 valid phantom-function combinations (`xen/drivers/passthrough/pci.c:541`)

LAB X44-0160-01: blocked hardware (no PCIe phantom-function hardware on perf3bm, perf2bm, or amd1bm, and QEMU 8.2.2 does not emulate phantom-function DMA Requester IDs; active DMA fault-storm DoS trigger also outside defensive safety policy)
HARDWARE-NEEDED X44-0160-01: Bare-metal Intel VT-d or AMD-Vi host (or custom FPGA/PCIe exerciser endpoint) with an assignable PCIe endpoint advertising `PCI_EXP_DEVCAP_PHANTOM` stride 1 or 2 (`DevCap: PhantFunc 1` or `2`/`3`, `pdev->phantom_stride` equal to `1` or `2`) capable of emitting DMA transactions tagged with phantom-function Requester IDs `fn = 2, 4, 6` (stride 1) or `fn = 4, 5` (stride 2), because every PCIe device across `perf3bm`, `perf2bm`, and `amd1bm` reports `DevCap: PhantFunc 0` (`PhantFunc-`) and QEMU 8.2.2 has no phantom-function Requester ID emulation (`strings /usr/bin/qemu-system-x86_64 | grep -i phantom` returns 0 matches).

- **Where verified (non-hardware parts):**
  - Standalone lookup harness compiled from verbatim `r44`/`r43` `pci_get_real_pdev()` source on `aws2` (`gcc (Ubuntu 13.3.0-6ubuntu2~24.04) 13.3.0`, `-O2 -Wall -Wextra -Werror`).
  - Nested Xen `r44` (`4.22.0~debug`, `build_id=55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`) under QEMU 8.2.2 Q35 + KVM + `intel-iommu,intremap=on,caching-mode=on,snoop-control=on` on `aws` (`dom0 boot_id=38d81256-f5b4-4469-9e4a-cc60f83c8052`), and stock `xenlab` VMs `XL-019N-r44` (`4.22.0~debug`, `boot_id=a5ea38fc-2415-44f1-a49f-c57e91136b44`) and `XL-019N-r43` (`4.19.6~debug`, `build_id=5ad638fc94337b900b63772a1e8d43bb559474b1`, `boot_id=69b2b1dd-e763-4e05-be40-71cd5be71999`).
  - Read-only hardware inventory on bare-metal Qubes OS 4.3.2 hosts `perf3bm` (`xen-hypervisor-4.19.6-7.fc41.x86_64`, `boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`), `perf2bm` (`xen-hypervisor-4.19.6-9.fc41.x86_64`, `boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`), and `amd1bm` (`xen-hypervisor-4.19.6-9.fc41.x86_64`, `boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`).
- **KSM state:**
  - `aws` outer host `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, nested dom0 `/sys/kernel/mm/ksm/run = 0`.
  - `perf3bm`, `perf2bm`, `amd1bm`: `/sys/kernel/mm/ksm/run = 0` on all three.
- **Commands run:**
  ```sh
  gcc -O2 -Wall -Wextra -Werror scripts/x44_0160_01_lookup_check.c -o x44_0160_01_lookup_check && ./x44_0160_01_lookup_check
  ssh perf3bm 'lspci -vv 2>/dev/null | grep -E "DevCap:|Phant"'
  ssh perf2bm 'lspci -vv 2>/dev/null | grep -E "DevCap:|Phant"'
  ssh amd1bm  'lspci -vv 2>/dev/null | grep -E "DevCap:|Phant"'
  objdump -d --disassemble=pci_get_real_pdev /usr/lib/debug/xen-syms-4.22.0~debug
  objdump -d --disassemble=pci_get_real_pdev /usr/lib/debug/xen-syms-4.19.6~debug
  ```
- **Decisive lines (verbatim):**
  - Pure `pci_get_real_pdev()` arithmetic check (`logs/x44_0160_01_lookup_check.log`):
    ```text
    real_fn  stride  phantom_fn  result
          0       1           1  FOUND
          0       1           2  NULL (BUG)
          0       1           3  FOUND
          0       1           4  NULL (BUG)
          0       1           5  FOUND
          0       1           6  NULL (BUG)
          0       1           7  FOUND
          0       2           2  FOUND
          0       2           4  NULL (BUG)
          0       2           6  FOUND
          1       2           3  FOUND
          1       2           5  NULL (BUG)
          1       2           7  FOUND
          0       4           4  FOUND
          1       4           5  FOUND
          2       4           6  FOUND
          3       4           7  FOUND
    Summary: 5/17 valid phantom lookups returned NULL
    ```
  - Compiled `xen-syms-4.22.0~debug` (`r44`) and `xen-syms-4.19.6~debug` (`r43`) disassembly confirming in-place bit-clear of `sbdf.devfn` (`%r12d`) before testing `stride == pdev->phantom_stride`:
    ```text
    ffff82d040273565:	bb 04 00 00 00       	mov    $0x4,%ebx
    ...
    ffff82d04027357c:	89 d8                	mov    %ebx,%eax
    ffff82d04027357e:	f7 d0                	not    %eax
    ffff82d040273580:	41 21 c4             	and    %eax,%r12d
    ...
    ffff82d04027358e:	e8 c4 fe ff ff       	call   ffff82d040273457 <pci_get_pdev>
    ffff82d040273593:	48 85 c0             	test   %rax,%rax
    ffff82d040273596:	74 d8                	je     ffff82d040273570 <pci_get_real_pdev+0x30>
    ffff82d040273598:	0f b6 50 47          	movzbl 0x47(%rax),%edx
    ffff82d04027359c:	39 da                	cmp    %ebx,%edx
    ffff82d04027359e:	75 d0                	jne    ffff82d040273570 <pci_get_real_pdev+0x30>
    ```
  - Live Xen `r44` boot with `pci-phantom=0000:00:05,1` confirming `alloc_pdev()` populates `phantom_stride = 1` and VT-d IRTE `SQ = 3` (ignore function bits) for `00:05.0` (`SID 0028`):
    ```text
    (XEN) [    2.249299] PCI phantom 0000:00:05.1
    (XEN) [    2.251248] PCI phantom 0000:00:05.4
    (XEN) [    2.253165] PCI phantom 0000:00:05.7
    (XEN) [   68.377427] R:  0026:  1   3  0028 62    0   0 00000003   0  0  0  0 1
    ```
  - Bare-metal PCIe capability check (`logs/baremetal_hardware_inventory.log`):
    ```text
    perf3bm: 9/9 PCIe capabilities report "DevCap: PhantFunc 0" and "PhantFunc-"
    perf2bm: 9/9 PCIe capabilities report "DevCap: PhantFunc 0" and "PhantFunc-"
    amd1bm: 19/19 PCIe capabilities report "DevCap: PhantFunc 0" and "PhantFunc-"
    ```
- **Normal-use check:**
  - In the standalone lookup harness, self-lookups of the real function (`fn = real_fn`) and the 12 non-masked phantom combinations all return `&g_dev` (`FOUND`).
  - On `XL-019N-r44`, `XL-019N-r43`, and the VT-d nested VM, upstream XTF `test-pv64-example` and `test-hvm64-selftest` both passed (`SUCCESS`).
- **Evidence tier:**
  - Source-bound standalone C function test + compiled `xen-syms` disassembly (`r44` and `r43`) + live Xen `pci-phantom=` boot trace + bare-metal hardware inventory (no live phantom-DMA hardware observation possible without phantom-capable PCIe hardware).

---

## X44-0163-03 — Multi-MSI IRTE slots `1..nr-1` remain zero after `intremap.lock` unlock (`xen/drivers/passthrough/vtd/intremap.c:539`)

LAB X44-0163-03: blocked safety-policy (active multi-domain `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_MULTI_MSI)` vs concurrent MSI-X IRTE-overwrite race PoC not executed under defensive safety policy; `r44`/`r43` source race window, compiled `xen-syms` `alloc_remap_entry` zero-IRTE scan without reservation bitmap, live VT-d Interrupt Remapping table dump via `xl debug-keys V`, and XTF normal-use domains verified)

- **Where verified:**
  - Source & compiled `xen-syms` inspection on stock `xenlab` VMs `XL-019N-r44` (`xen-4.22.0~debug`, `sha256=c35aab14ed8a88f732d8d11c99f52b0600e6b42431fa909e706028c37fbdbe12`) and `XL-019N-r43` (`xen-4.19.6~debug`, `sha256=788dcdf34f864f5cf0ef94995bd4677f41cbc4c6c2557e97efa04ba331d9860f`) on `aws`.
  - Live VT-d Interrupt Remapping boot and `xl debug-keys V` inspection on nested Xen `4.22.0~debug` under QEMU 8.2.2 Q35 + `intel-iommu,intremap=on,caching-mode=on,snoop-control=on` with Multi-MSI `nec-usb-xhci` (`00:04.0`, `MSI: Count=1/16`, `SID 0020`) and MSI-X `e1000e` (`00:05.0`, `MSI-X: Count=5`, `SID 0028`) on `aws` (`dom0 boot_id=38d81256-f5b4-4469-9e4a-cc60f83c8052` and `e60202f8-c20f-4183-87dc-a42fb1ea263c`).
- **KSM state:**
  - `aws` outer host `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, nested dom0 `/sys/kernel/mm/ksm/run = 0`.
- **Commands run:**
  ```sh
  xenlab start XL-019N-r44 xen44 debug
  xenlab ssh XL-019N-r44 'objdump -d --disassemble=alloc_remap_entry /usr/lib/debug/xen-syms-4.22.0~debug'
  xenlab start XL-019N-r43 xen43 debug
  xenlab ssh XL-019N-r43 'objdump -d --disassemble=alloc_remap_entry /usr/lib/debug/xen-syms-4.19.6~debug'
  # On VT-d nested Xen 4.22.0~debug VM:
  xl debug-keys V && xl dmesg | tail -45
  ```
- **Decisive lines (verbatim):**
  - Compiled `alloc_remap_entry` in `xen-syms-4.22.0~debug` (`r44`, and identical logic in `xen-syms-4.19.6~debug` at `ffff82d040265ac0`) proving free-slot detection tests only whether the 128-bit hardware IRTE is zero (`mov (%rdi,%r12,1),%rax; or 0x8(%rdi,%r12,1),%rax`) and increments `iommu->intremap.num` (`0xa8(%r14)`) by `nr` (`%r15d`) without writing any reservation marker to slots `0..nr-1`:
    ```text
    ffff82d0402678df:	4a 8b 04 27          	mov    (%rdi,%r12,1),%rax
    ffff82d0402678e3:	4a 0b 44 27 08       	or     0x8(%rdi,%r12,1),%rax
    ffff82d0402678e8:	75 58                	jne    ffff82d040267942 <alloc_remap_entry+0xa2>
    ffff82d0402678ea:	41 83 c5 01          	add    $0x1,%r13d
    ffff82d0402678ee:	45 39 fd             	cmp    %r15d,%r13d
    ffff82d0402678f1:	74 57                	je     ffff82d04026794a <alloc_remap_entry+0xaa>
    ...
    ffff82d04026795c:	45 01 be a8 00 00 00 	add    %r15d,0xa8(%r14)
    ffff82d040267963:	89 d8                	mov    %ebx,%eax
    ```
  - Source invariant verified in both `r44` (`vtd/intremap.c:537-608`, `arch/x86/irq.c:2289-2342`) and `r43` (`vtd/intremap.c:574-648`): `msi_msg_to_remap_entry()` populates only `msi_desc[0]` at `index` via `update_irte()` and calls `spin_unlock_irqrestore(&iommu->intremap.lock, flags)` while `msi_desc[1..nr-1]` hold `remap_index = index + k` with hardware IRTE `val == 0`; `map_domain_pirq()` then drops `desc->lock` and runs `create_irq()`, `prepare_domain_irq_pirq()`, and `irq_permit_access()` outside `intremap.lock` before calling `setup_msi_irq(desc, msi_desc + k)`, which takes `else index = msi_desc->remap_index;` and overwrites whatever concurrent caller allocated the zero slot in that window. (Even with `EXP-U39-01`'s `i -= nr - 1` start-index adjustment applied, slots `1..nr-1` remain `val == 0` across `spin_unlock_irqrestore(&iommu->intremap.lock, flags)`.)
  - Live VT-d IRTE dump (`xl debug-keys V`) showing active remapped entries for `00:05.0` (`SID 0028`) and `00:04.0` (`SID 0020`) on the same VT-d unit (`dmaru->address = fed90000`):
    ```text
    (XEN) [    0.300428] Intel VT-d Interrupt Remapping enabled.
    (XEN) [   68.377427] R:  0026:  1   3  0028 62    0   0 00000003   0  0  0  0 1
    (XEN) [   68.378594] R:  0027:  1   3  0028 c9    0   0 00000000   0  0  0  0 1
    (XEN) [   68.379739] R:  0028:  1   3  0028 5a    0   0 00000001   0  0  0  0 1
    (XEN) [   68.382081] R:  002a:  1   0  0020 e1    0   0 00000000   0  0  0  0 1
    (XEN) [   68.383214] R:  002b:  1   0  0020 e9    0   0 00000000   0  0  0  0 1
    ```
- **Normal-use check:**
  - Dom0 MSI-X setup on `00:04.0` (5 IRTEs `002a..002e`) and `00:05.0` (3 IRTEs `0026..0028`) mapped without `Warning: Print ... IRTE (actually have ...)` count drift, and upstream XTF `test-pv64-example` and `test-hvm64-selftest` passed (`SUCCESS`) on both `xen44` and `xen43`.
- **Evidence tier:**
  - Source + compiled `xen-syms` disassembly (`r44` and `r43`) + live VT-d IRTE normal-use baseline (no active cross-domain concurrency exploit run).

---

## X44-0164-03 — Unbounded `while (1)` loop in VT-d fault tasklet `__do_iommu_page_fault()` and unresolved PCIe-to-PCI bridge alias Requester ID (`xen/drivers/passthrough/vtd/iommu.c:1039`, `V-017-03`)

LAB X44-0164-03: blocked safety-policy (active continuous DMA-fault DoS flood / softirq pCPU-lockup PoC not executed under defensive safety policy; single-request live VT-d PCIe-to-PCI bridge alias fault tagging `02:01.0 -> 0000:02:00.0` with absent `pdev` in Xen's PCI device list, VT-d `CAP.NFR` geometry, `X44-0164-02` `fault_index > cap_num_fault_regs()` loop-exit interaction in unpatched `r44`/`r43`, and XTF normal-use checks verified)

- **Where verified:**
  - Nested Xen `r44` (`4.22.0~debug`) under QEMU 8.2.2 Q35 + KVM + `intel-iommu,intremap=on,caching-mode=on,snoop-control=on` on `aws` (`dom0 boot_id=38d81256-f5b4-4469-9e4a-cc60f83c8052`), with one direct root-complex endpoint (`00:06.0`, `edu`) and one conventional PCI device (`02:01.0`, `edu`) behind `pcie-root-port` (`00:07.0`) -> `pcie-pci-bridge` (`01:00.0`, secondary bus `02`) assigned to paused 64 MiB HVM domain `d1`.
  - Source inspection across `r44` (`vtd/iommu.c:1039-1081, 1814-1828`; `vtd/iommu.h:68, 73`) and `r43` (`vtd/iommu.c:1047-1089`), plus read-only VT-d inspection on `perf3bm`.
- **KSM state:**
  - `aws` outer host `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, nested dom0 `/sys/kernel/mm/ksm/run = 0`.
  - `perf3bm` `/sys/kernel/mm/ksm/run = 0`.
- **Commands run:**
  ```sh
  # Single diagnostic unmapped DMA read (IOVA 0x0e000000 in 64 MiB HVM domain d1) on direct 00:06.0 vs bridged 02:01.0:
  xl debug-keys Q && xl dmesg | tail -25
  # Compare DMAR fault source_id logged by __do_iommu_page_fault() for 00:06.0 vs 02:01.0
  ```
- **Decisive lines (verbatim):**
  - `xl debug-keys Q` showing `0000:02:01.0` and `0000:00:06.0` assigned to `d1`, `0000:01:00.0` bridge in `d0`, and **no** `struct pci_dev` at `0000:02:00.0`:
    ```text
    (XEN) [  151.775455] ==== PCI devices ====
    (XEN) [  151.776126] ==== segment 0000 ====
    (XEN) [  151.776800] 0000:02:01.0 - d1 - node -1
    (XEN) [  151.777557] 0000:01:00.0 - d0 - node -1
    ...
    (XEN) [  151.782909] 0000:00:06.0 - d1 - node -1
    ```
  - Single unmapped DMA read from direct endpoint `00:06.0` vs conventional PCI device `02:01.0` behind `pcie-pci-bridge` `01:00.0` (`logs/vtd_xen44_boot_and_dmar.log`):
    ```text
    (XEN) [  152.118011] [VT-D]DMAR:[DMA Read] Request device [0000:00:06.0] fault addr e000000
    (XEN) [  152.124662] [VT-D]DMAR: reason 06 - PTE Read access is not set
    (XEN) [  152.128757] print_vtd_entries: iommu #0 dev 0000:00:06.0 gmfn 0e000
    ...
    (XEN) [  152.341327] [VT-D]DMAR:[DMA Read] Request device [0000:02:00.0] fault addr e000000
    (XEN) [  152.342888] [VT-D]DMAR: reason 06 - PTE Read access is not set
    (XEN) [  152.344112] print_vtd_entries: iommu #0 dev 0000:02:00.0 gmfn 0e000
    (XEN) [  152.345374]     root_entry[02] = 278e8c001
    (XEN) [  152.346158]     context[00] = fffe01_273c8f001
    ```
  - Mechanism & interaction with `X44-0164-02` in unpatched `r44`/`r43`:
    1. Live single-fault trace confirms `V-017-03`: DMA from `02:01.0` behind `pcie-pci-bridge` `01:00.0` arrives at VT-d with `source_id = 0x0200` (`0000:02:00.0`). Because no `struct pci_dev` exists at `0000:02:00.0` and `pci_get_real_pdev()` only clears phantom function bits `4, 2, 1` on `devfn = 0` (which skips all three iterations), `pci_get_real_pdev(0000:02:00.0)` returns `NULL` and `pci_check_disable_device()` returns immediately without incrementing any fault counter or clearing `PCI_COMMAND_MASTER` on `02:01.0`.
    2. On QEMU `intel-iommu`, `cap = 0x00d2008c22260286`, so `cap_num_fault_regs(cap) = (((cap >> 40) & 0xff) + 1) = 1` (`FRCD[0]` at `FRO = 0x220`). On unpatched `r44` (`vtd/iommu.c:1079`) and `r43` (`vtd/iommu.c:1087`), the wrap check is off by one (`if ( fault_index > cap_num_fault_regs(iommu->cap) )`, `X44-0164-02`), so after draining `FRCD[N-1]`, `fault_index` advances to `N` (unimplemented MMIO returning `0`, `!(data & DMA_FRCD_F)`), breaking out of `while (1)` after at most `N` records per tasklet pass unless `X44-0164-02` is fixed (`>=`) without adding an iteration bound to `__do_iommu_page_fault()`.
- **Normal-use check:**
  - Upstream XTF `test-pv64-example` and `test-hvm64-selftest` both completed with `SUCCESS` on the same VT-d nested Xen 4.22.0 setup and on stock `xen44` and `xen43`.
- **Evidence tier:**
  - Live single-fault VT-d DMAR observation (`V-017-03` bridge alias `source_id = 0000:02:00.0` with no `pdev`) + `r44`/`r43` source and VT-d `CAP` register analysis (no active DoS flood or pCPU-lockup PoC executed).

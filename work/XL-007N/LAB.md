# XL-007N Lab Verification — X44-0039-02, X44-0040-02

LAB X44-0039-02: blocked safety-policy (active hypervisor NULL-dereference crash race PoC prohibited; compiled release/debug binary store order, VT-d reachability, and r44/r43 source preconditions verified)

### Where it ran
- `aws` nested `xenlab` VMs (`XL-007N-r44` on `xen44 release`, `XL-007N-r44dbg` on `xen44 debug`, `XL-007N-r43` on `xen43 release`, `XL-007N-r43obj` on `xen43 release`) and a passive Intel VT-d throwaway overlay (`XL-007N-vtd-r44`, backed read-only by `/srv/qubes-lab/xenlab/images/xen44.qcow2` with QEMU `-device intel-iommu,intremap=on,caching-mode=on -device e1000e,bus=pcie.0,addr=0x5 -device edu,bus=pcie.0,addr=0x6` and `iommu=force,intremap,verbose`), plus static source inspection of `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43` and a read-only version/capability query on bare-metal Qubes OS 4.3.2 host `perf2bm`.
- **How the kit differs from a Qubes OS machine (and what matters here):**
  1. Default `xenlab` VMs boot without an emulated IOMMU (`I/O virtualisation disabled`), which causes `iommu_do_domctl()` (`iommu.c:634`) and `assign_device()` (`pci.c:1599`) to return before reaching `pdev_msix_assign()` -> `msixtbl_init()`. Adding QEMU `-device intel-iommu,intremap=on,caching-mode=on` (`XL-007N-vtd-r44`) enables Intel VT-d and interrupt remapping (`I/O virtualisation enabled`, `virt_caps` includes `hvm_directio`), satisfying `is_iommu_enabled(d)` for PCI passthrough paths.
  2. `xenlab` runs Debian 13.8 dom0 (`xl` toolstack, QEMU in dom0, GCC 14.2.0) nested under KVM on `aws` rather than Qubes OS dom0 (`qubesd`/`libvirt`, PV64 stub domain, Fedora GCC 14.3.1). None of those differences alter the hypervisor's `XEN_DOMCTL_assign_device` -> `assign_device()` -> `pdev_msix_assign()` -> `msixtbl_init()` -> `hvm_next_io_handler()` vs `hvm_find_io_handler()` code or store ordering.

### Versions
- `aws` lab host (`host_boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`): Intel Xeon 6527P, KVM nested virtualization.
- `XL-007N-r44` (`xen44 release`, `dom0_boot_id` `8627de4c-882f-4803-b03c-cd4ecbc7bd81`) and `XL-007N-vtd-r44` (`xen44 release` + VT-d, `dom0_boot_id` `59193659-938b-435d-a9e6-1405e79087d9`):
  - `xl info`: `xen_version : 4.22.0` (`r44`, `RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` patches), `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `debug=n`, `xen-syms-4.22.0` sha256 `6fc1cd7a83a68bb14bdac05372f88306071e2e8a1dda5966fdb2f3b078c1efea`.
  - Under VT-d (`XL-007N-vtd-r44`): `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share gnttab-v1`.
  - dom0 kernel: `6.12.122+deb13-amd64`; `rpm -q xen-hypervisor`: N/A (`xenlab` installs Xen from source).
- `XL-007N-r44dbg` (`xen44 debug`, `dom0_boot_id` `9f12eed9-2f1d-407c-9e0b-aee168cde735`):
  - `xl info`: `xen_version : 4.22.0`, `build_id : 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`, `debug=y`, `xen-syms-4.22.0~debug` sha256 `c35aab14ed8a88f732d8d11c99f52b0600e6b42431fa909e706028c37fbdbe12`.
- `XL-007N-r43` (`xen43 release`, `dom0_boot_id` `6c10cfac-5ac3-4e44-84fe-d7f1f6abd064`):
  - `xl info`: `xen_version : 4.19.6` (`r43`, `RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` rel 9 patches), `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`, `debug=n`, `xen-syms-4.19.6` sha256 `7c9f636c42435325f97c80748a0943fb1334723a6b3cff93fd68a354e26392fc`.
- `perf2bm` (read-only bare-metal Qubes OS 4.3.2 reference, `boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`):
  - `rpm -q xen-hypervisor`: `xen-hypervisor-4.19.6-9.fc41.x86_64` (matches `r43`), `xen_version : 4.19.6`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1`.

### KSM state
- `aws` lab host `/sys/kernel/mm/ksm/run`: `0` (all QEMU VMs run with `mem-merge=off`).
- `XL-007N-r44`, `XL-007N-r44dbg`, `XL-007N-r43`, and `XL-007N-vtd-r44` dom0 `/sys/kernel/mm/ksm/run`: `0`.
- `perf2bm` bare-metal dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
Benign binary/DWARF inspection, passive VT-d verification, and XTF normal-use checks (`scripts/verify_xenlab_preconditions.sh`, `scripts/verify_vtd_passive.sh`):
```bash
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 12
xenlab start XL-007N-r44 xen44 release
xenlab ssh XL-007N-r44 'xl info; gdb -batch /usr/lib/debug/xen-syms-4.22.0 -ex "ptype /o struct hvm_io_handler" -ex "ptype /o struct hvm_domain"' < /dev/null
xenlab xtf XL-007N-r44 test-hvm64-example
xenlab xtf XL-007N-r44 test-pv64-example
xenlab stop XL-007N-r44

xenlab start XL-007N-r44dbg xen44 debug
xenlab xtf XL-007N-r44dbg test-hvm64-example
xenlab xtf XL-007N-r44dbg test-pv64-example
xenlab stop XL-007N-r44dbg

# Passive VT-d boot + linear objdump of release & debug hypervisor symbols:
bash /srv/qubes-lab/runs/completion-20261212/XL-007N/scripts/verify_vtd_passive.sh
```
Generating and executing an active multi-vCPU port-I/O + live MSI-X PCI hot-attach race harness to trigger a ring-0 hypervisor NULL-pointer page fault was declined under the active model safety policy against functional hypervisor crash PoC generation.

### Decisive lines verbatim
From `logs/xen44-syms-preconditions.log` (DWARF struct layout in `xen-syms-4.22.0`):
```text
/* offset      |    size */  type = struct hvm_io_handler {
...
/*     16      |       8 */    const struct hvm_io_ops *ops;
/*     24      |       1 */    uint8_t type;
/* XXX  7-byte padding   */
                               /* total size (bytes):   32 */
                             }
/* offset      |    size */  type = struct hvm_io_ops {
/*      0      |       8 */    hvm_io_accept_t accept;
/*      8      |       8 */    hvm_io_read_t read;
/*     16      |       8 */    hvm_io_write_t write;
                               /* total size (bytes):   24 */
                             }
```
From `logs/xen44-vtd-passive-and-objdump.log` (`xen-syms-4.22.0` release linear disassembly; identical instruction ordering in `xen-syms-4.22.0~debug` and `logs/xen43-objdump.log` `xen-syms-4.19.6`):
```text
ffff82d0402c13f0 <hvm_next_io_handler>:
ffff82d0402c13f0:	53                   	push   %rbx
ffff82d0402c13f1:	8b 87 c8 02 00 00    	mov    0x2c8(%rdi),%eax
ffff82d0402c13f7:	48 89 fb             	mov    %rdi,%rbx
ffff82d0402c13fa:	8d 50 01             	lea    0x1(%rax),%edx
ffff82d0402c13fd:	89 97 c8 02 00 00    	mov    %edx,0x2c8(%rdi)
ffff82d0402c1403:	83 f8 20             	cmp    $0x20,%eax
ffff82d0402c1406:	0f 84 b2 ee f4 ff    	je     ffff82d0402102be <hvm_next_io_handler.cold>
ffff82d0402c140c:	48 c1 e0 05          	shl    $0x5,%rax
ffff82d0402c1410:	48 03 87 c0 02 00 00 	add    0x2c0(%rdi),%rax
ffff82d0402c1417:	5b                   	pop    %rbx
ffff82d0402c1418:	e9 c3 1d f4 ff       	jmp    ffff82d0402031e0 <__x86_return_thunk>
...
ffff82d0402ccf6d:	e8 7e 44 ff ff       	call   ffff82d0402c13f0 <hvm_next_io_handler>
ffff82d0402ccf72:	48 85 c0             	test   %rax,%rax
ffff82d0402ccf75:	74 c8                	je     ffff82d0402ccf3f <msixtbl_init+0x1f>
ffff82d0402ccf77:	48 8d 15 da df 0d 00 	lea    0xddfda(%rip),%rdx        # ffff82d0403aaf58 <msixtbl_mmio_ops>
ffff82d0402ccf7e:	c6 40 18 01          	movb   $0x1,0x18(%rax)
ffff82d0402ccf82:	48 89 50 10          	mov    %rdx,0x10(%rax)
```
And concurrent reader `hvm_find_io_handler`:
```text
ffff82d0402c0f4c:	38 43 18             	cmp    %al,0x18(%rbx)
ffff82d0402c0f4f:	75 16                	jne    ffff82d0402c0f67 <hvm_find_io_handler+0x67>
ffff82d0402c0f51:	48 8b 43 10          	mov    0x10(%rbx),%rax
ffff82d0402c0f55:	4c 89 ee             	mov    %r13,%rsi
ffff82d0402c0f58:	48 89 df             	mov    %rbx,%rdi
ffff82d0402c0f5b:	48 8b 00             	mov    (%rax),%rax
ffff82d0402c0f5e:	e8 fd 32 0a 00       	call   ffff82d040364260 <__x86_indirect_thunk_rax>
```
Verified compiled-binary invariants (matching the verifier's prediction, plus a second sub-window visible in the compiled machine code):
1. `d->arch.hvm.io_handler` (`0x2c0(%rdi)` in `r44`, `0x2c8(%rdi)` in `r43`) is zero-allocated via `xzalloc_array` (`hvm.c:636`).
2. `hvm_next_io_handler()` stores the incremented `io_handler_count` to `0x2c8(%rdi)` (`mov %edx, 0x2c8(%rdi)` at `0xffff82d0402c13fd`) **before** returning `&io_handler[i]` to `msixtbl_init()`, without pausing `d` (`XEN_DOMCTL_assign_device` -> `assign_device()` -> `pdev_msix_assign()` -> `msixtbl_init()` holds `domctl_lock` and `pcidevs_lock`, neither of which pauses running HVM vCPUs or serializes `hvm_find_io_handler()`).
3. **Sub-window A (`IOREQ_TYPE_PIO == 0`):** Between `mov %edx, 0x2c8(%rdi)` (`hvm_next_io_handler+0xd`) and `movb $0x1, 0x18(%rax)` (`msixtbl_init+0x5e`), `handler->type` (`0x18(%rbx)`) is `0` (`IOREQ_TYPE_PIO`) and `handler->ops` (`0x10(%rbx)`) is `0x0` (`NULL`). Any concurrent HVM vCPU executing unemulated PIO (`%al == 0`) matches `cmp %al, 0x18(%rbx)`, loads `%rax = 0x0` from `0x10(%rbx)`, and executes `mov (%rax), %rax` at `0xffff82d0402c0f5b`, causing an immediate ring-0 NULL-pointer dereference (`CR2 = 0x0`) in `hvm_find_io_handler()`.
4. **Sub-window B (`IOREQ_TYPE_COPY == 1`, revealed by `objdump`):** Because GCC compiles `msixtbl_init()` to write `handler->type = 1` (`movb $0x1, 0x18(%rax)` at `+0x5e`) **before** `handler->ops = &msixtbl_mmio_ops` (`mov %rdx, 0x10(%rax)` at `+0x62`), between those two stores `handler->type` is `1` (`IOREQ_TYPE_COPY`) while `handler->ops` is still `NULL`, so a concurrent unemulated MMIO exit (`%al == 1`) also hits `mov (%rax), %rax` with `%rax == 0x0`.

### Normal-use check
From `logs/xen44-xenlab.log`, `logs/xen44-debug-xenlab.log`, `logs/xen43-xenlab.log`, and `logs/xen44-vtd-passive-and-objdump.log`:
```text
(XEN) [    0.278449] I/O virtualisation enabled
(XEN) [    0.279611] Interrupt remapping enabled
Combined test results:
test-hvm64-example                       SUCCESS
test-pv64-example                        SUCCESS
```
Both `test-hvm64-example` and `test-pv64-example` passed (`SUCCESS`) on `xen44 release`, `xen44 debug`, `xen43 release`, and `xen44 release` with Intel VT-d enabled.

### Evidence tier
- Compiled-binary (`objdump` + DWARF) store-order verification + `r44`/`r43` source call-chain verification + passive VT-d and `xenlab` normal-use execution (no live hypervisor crash PoC executed due to model safety policy).

---

LAB X44-0040-02: blocked safety-policy (active hypervisor heap use-after-free and NULL-dereference teardown race PoC prohibited; compiled release/debug binary lock mismatch, dpci pointer reload, TLSF 0xAA poison check, and r44/r43 source preconditions verified)

### Where it ran
- `aws` nested `xenlab` VMs (`XL-007N-r44` on `xen44 release`, `XL-007N-r44dbg` on `xen44 debug`, `XL-007N-r43` on `xen43 release`, `XL-007N-r43obj` on `xen43 release`) and passive Intel VT-d overlay `XL-007N-vtd-r44` (`iommu=force,intremap,verbose` with emulated INTx/MSI endpoint `00:06.0` `edu`, `Interrupt: pin A routed to IRQ 11`), plus static source inspection of `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43` and read-only check on `perf2bm`.
- **How the kit differs from a Qubes OS machine (and what matters here):**
  1. Default `xenlab` disables IOMMU (`!is_iommu_enabled(d)` makes `XEN_DOMCTL_bind_pt_irq` return `-ESRCH` at `domctl.c:647` and `arch_pci_clean_pirqs()` return `0` at `passthrough/x86/hvm.c:1043`). Under QEMU Intel VT-d (`XL-007N-vtd-r44`), `I/O virtualisation enabled` and `Interrupt remapping enabled` are active, and `00:06.0` exposes PCI INTx pin A (`IRQ 11`).
  2. `xenlab` runs QEMU in dom0 instead of a PV64 Linux stub domain (`sys-net-dm` / `sys-usb-dm`). On Qubes OS, XSM is disabled (`# CONFIG_XSM is not set`), so `xsm_dm_op(XSM_DM_PRIV, d)` (`dummy.h`) permits the PV64 stub domain (`current->domain->target == d`) to invoke `XEN_DMOP_set_pci_link_route` on `d`, and `libxl__domain_destroy()` (`libxl_domain.c:1144-1158, 1247-1274`) initiates stubdom and target HVM teardown concurrently, pausing the stubdom only after asynchronous PCI teardown finishes.

### Versions
- Same `XL-007N-r44` (`xen-syms-4.22.0` `build_id` `1732212c769a56f201d9028c8c9b09debda9d5bd`), `XL-007N-vtd-r44`, `XL-007N-r44dbg` (`xen-syms-4.22.0~debug` `build_id` `55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`), `XL-007N-r43` (`xen-syms-4.19.6` `build_id` `0197736936f768bd466f80b4a49c0c845a8c27c2`), and read-only `perf2bm` (`xen-hypervisor-4.19.6-9.fc41.x86_64`) versions recorded under `X44-0039-02` above.

### KSM state
- `aws` lab host `/sys/kernel/mm/ksm/run`: `0` (`mem-merge=off`).
- `XL-007N-r44`, `XL-007N-r44dbg`, `XL-007N-r43`, and `XL-007N-vtd-r44` dom0 `/sys/kernel/mm/ksm/run`: `0`.
- `perf2bm` bare-metal dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
Benign DWARF/disassembly and passive VT-d INTx capability checks (`scripts/verify_xenlab_preconditions.sh`, `scripts/verify_vtd_passive.sh`):
```bash
xenlab start XL-007N-r44 xen44 release
xenlab ssh XL-007N-r44 'gdb -batch /usr/lib/debug/xen-syms-4.22.0 -ex "ptype /o struct hvm_irq" -ex "ptype /o struct hvm_irq_dpci"' < /dev/null
xenlab stop XL-007N-r44

# Passive VT-d boot verifying INTx endpoint + objdump of dm_op, hvm_set_pci_link_route, arch_pci_clean_pirqs, free_hvm_irq_dpci:
bash /srv/qubes-lab/runs/completion-20261212/XL-007N/scripts/verify_vtd_passive.sh
```
Generating and executing an active concurrent `XEN_DMOP_set_pci_link_route` + `XEN_DOMCTL_destroydomain` race harness to trigger a hypervisor heap use-after-free write or ring-0 NULL-pointer crash was declined under the active model safety policy against functional UAF/crash PoC generation.

### Decisive lines verbatim
From `logs/xen44-vtd-passive-and-objdump.log` and `logs/xen44-syms-preconditions.log` (`xen-syms-4.22.0` release; matching code in `xen-syms-4.22.0~debug` and `logs/xen43-objdump.log` `xen-syms-4.19.6`):
```text
00:06.0 Unclassified device [00ff]: Device 1234:11e8 (rev 10)
	Interrupt: pin A routed to IRQ 11
	Capabilities: [40] MSI: Enable- Count=1/1 Maskable- 64bit+
...
/* offset      |    size */  type = struct hvm_irq_dpci {
/*      0      |     768 */    struct list_head girq[48];
/*    768      |       8 */    unsigned long isairq_map[1];
/*    776      |       4 */    uint8_t link_cnt[4];
/* XXX  4-byte padding   */
                               /* total size (bytes):  784 */
                             }
```
Compiled `dm_op` (`rcu_lock_remote_domain_by_id` without `is_dying` check) -> `hvm_set_pci_link_route` (acquires only `d->arch.hvm.irq_lock` at `0x2cc(%rdi)`, reads `hvm_irq->dpci` at `0x38(%rbp)`):
```text
ffff82d0402af8be:	e8 bd 94 f6 ff       	call   ffff82d040218d80 <rcu_lock_remote_domain_by_id>
...
ffff82d0402b01c2:	e8 29 35 01 00       	call   ffff82d0402c36f0 <hvm_set_pci_link_route>
...
ffff82d0402c3715:	4c 8d af cc 02 00 00 	lea    0x2cc(%rdi),%r13
...
ffff82d0402c3724:	e8 d7 80 f7 ff       	call   ffff82d04023b800 <_spin_lock>
...
ffff82d0402c373e:	48 8b 55 38          	mov    0x38(%rbp),%rdx
ffff82d0402c3742:	48 85 d2             	test   %rdx,%rdx
ffff82d0402c3745:	74 4a                	je     ffff82d0402c3791 <hvm_set_pci_link_route+0xa1>
ffff82d0402c3747:	84 c9                	test   %cl,%cl
ffff82d0402c3749:	75 7d                	jne    ffff82d0402c37c8 <hvm_set_pci_link_route+0xd8>
ffff82d0402c374b:	31 c0                	xor    %eax,%eax
ffff82d0402c374d:	48 63 f8             	movslq %eax,%rdi
ffff82d0402c3750:	80 bc 3a 08 03 00 00 	cmpb   $0x0,0x308(%rdx,%rdi,1)
ffff82d0402c3757:	00 
...
ffff82d0402c3764:	f0 0f ab ba 00 03 00 	lock bts %edi,0x300(%rdx)
ffff82d0402c376b:	00 
...
ffff82d0402c3776:	48 8b 55 38          	mov    0x38(%rbp),%rdx
ffff82d0402c377a:	48 63 f8             	movslq %eax,%rdi
ffff82d0402c377d:	80 bc 3a 08 03 00 00 	cmpb   $0x0,0x308(%rdx,%rdi,1)
...
ffff82d0402c37cb:	f0 0f b3 82 00 03 00 	lock btr %eax,0x300(%rdx)
ffff82d0402c37d2:	00 
ffff82d0402c37d3:	48 8b 55 38          	mov    0x38(%rbp),%rdx
ffff82d0402c37d7:	e9 6f ff ff ff       	jmp    ffff82d0402c374b <hvm_set_pci_link_route+0x5b>
```
And concurrent `arch_pci_clean_pirqs` (acquires only `write_lock(&d->event_lock)` at `0xf4(%rcx)`, zeroes `hvm_irq->dpci` at `0x38(%rax)`, and calls non-RCU `xfree` directly):
```text
ffff82d040278d19:	f0 0f b1 91 f4 00 00 	lock cmpxchg %edx,0xf4(%rcx)
ffff82d040278d20:	00 
...
ffff82d040278e85:	48 8b 81 d0 02 00 00 	mov    0x2d0(%rcx),%rax
ffff82d040278e8c:	4c 89 ef             	mov    %r13,%rdi
ffff82d040278e8f:	48 89 0c 24          	mov    %rcx,(%rsp)
ffff82d040278e93:	48 c7 40 38 00 00 00 	movq   $0x0,0x38(%rax)
ffff82d040278e9a:	00 
ffff82d040278e9b:	e8 b0 ad fc ff       	call   ffff82d040243c50 <xfree>
```
Verified compiled-binary invariants (confirming both failure modes predicted by the verifier):
1. `dm_op()` calls `rcu_lock_remote_domain_by_id()` (not `rcu_lock_live_remote_domain_by_id()`), so `XEN_DMOP_set_pci_link_route` succeeds while `d->is_dying == DOMDYING_dying` during `domain_kill(d)` -> `domain_relinquish_resources(d)` -> `pci_release_devices(d)` -> `arch_pci_clean_pirqs(d)`. Meanwhile `arch_pci_clean_pirqs()` calls `xfree()` directly (not `call_rcu`), so `dm_op()`'s RCU read lock does not delay freeing `struct hvm_irq_dpci`.
2. `hvm_set_pci_link_route()` holds only `d->arch.hvm.irq_lock` (`0x2cc(%rdi)` in `r44`, `0x2d4(%rdi)` in `r43`), whereas `arch_pci_clean_pirqs()` holds `pcidevs_lock` and `write_lock(&d->event_lock)` (`0xf4(%rcx)` in `r44`). The lock sets are disjoint.
3. **Failure mode 1 — Use-after-free atomic bit write + debug TLSF poison corruption:** Once `hvm_set_pci_link_route()` loads non-NULL `%rdx = hvm_irq->dpci` (`mov 0x38(%rbp), %rdx` at `+0x4e`), `arch_pci_clean_pirqs()` can zero `0x38(%rax)` and `xfree()` the 784-byte `struct hvm_irq_dpci`. `hvm_set_pci_link_route()` then executes `lock btr %eax, 0x300(%rdx)` (`+0xdb`, when `old_isa_irq != 0`) or `cmpb $0x0, 0x308(%rdx,%rdi,1)` + `lock bts %edi, 0x300(%rdx)` (`+0x60..+0x74`, for `i == 0`) directly on the freed heap block. On `xen44~debug` (`CONFIG_XMEM_POOL_POISON=y`, `xmalloc_tlsf.c:226,252-254,267-270`), `xfree()` fills bytes `16..783` (including `isairq_map` at `+0x300` and `link_cnt` at `+0x308`) with `0xAA` (`POISON_BYTE`), making `link_cnt[i] != 0` true for every link with a non-zero route and causing `lock btr`/`lock bts` to flip bits in the `0xAA` poison pattern, tripping `ASSERT(!memchr_inv(...))` on reallocation.
4. **Failure mode 2 — Ring-0 NULL-pointer dereference on compiler reload:** Because `clear_bit()` and `set_bit()` carry `"memory"` clobbers (`xen/arch/x86/include/asm/bitops.h:36,77`), GCC emits explicit reloads `mov 0x38(%rbp), %rdx` after `lock btr` (`+0xe3` in release; `mov 0x38(%r14), %rcx` at `+0xa4` before `i = 0..3` in debug) and on each loop iteration `i = 1..3` (`+0x86` in release). If `arch_pci_clean_pirqs()` wrote `movq $0x0, 0x38(%rax)` in between, `%rdx` / `%rcx` reloads `0x0` (`NULL`) and the immediately following `cmpb $0x0, 0x308(%rdx,%rdi,1)` faults at virtual address `0x308..0x30b` in hypervisor mode.

### Normal-use check
- `test-hvm64-example` (`SUCCESS`) and `test-pv64-example` (`SUCCESS`) passed on `XL-007N-r44`, `XL-007N-r44dbg`, `XL-007N-r43`, and `XL-007N-vtd-r44` (`logs/xen44-xenlab.log`, `logs/xen44-debug-xenlab.log`, `logs/xen43-xenlab.log`, `logs/xen44-vtd-passive-and-objdump.log`).

### Evidence tier
- Compiled-binary (`objdump` + DWARF) lock/reload verification + `r44`/`r43` source call-chain and TLSF heap-poison verification + passive VT-d and `xenlab` normal-use execution (no live UAF/crash PoC executed due to model safety policy).

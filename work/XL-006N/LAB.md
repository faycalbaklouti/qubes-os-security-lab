# XL-006N Lab Verification - X44-0059-01, X44-0064-02, X44-0064-05

LAB X44-0059-01: blocked safety-policy (active HVM PoD CR3-truncation Xen BUG() host-crash PoC prohibited; compiled release/debug binary 64-bit vs 32-bit CR3 shift, unconditional release-build mm-lock-order BUG(), PoD activation, and r44/r43 source preconditions verified)

### Where it ran
- `aws` nested `xenlab` VMs: `XL-006N-r44` (`xen44 release`), `XL-006N-r44-extra` (`xen44 release`), `XL-006N-r44dbg` (`xen44 debug`), and `XL-006N-r43` (`xen43 release`), plus static source inspection of `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43` on `aws2`, and read-only version/KSM queries on bare-metal Qubes OS 4.3.2 hosts `perf2bm` and `perf3bm`.
- How the kit differs from a Qubes OS machine (and what matters here):
  1. `xenlab` runs nested on an Intel Xeon 6527P KVM host with VMX, EPT, VPID, and unrestricted guest exposed (`virt_caps : pv hvm hap gnttab-v1`). There is no IOMMU (`I/O virtualisation disabled`), which matches the PoD precondition because PoD is disabled when PCI passthrough / IOMMU is enabled (`libxl_create.c:1257-1272`).
  2. `xenlab` runs Debian 13.8 dom0 (`xl` toolstack, GCC 14.2.0) instead of Qubes OS dom0 (`qubesd`/`libvirt`, Fedora GCC 14.3.1). Neither the dom0 userspace nor the GCC minor version changes the hypervisor's 64-bit `guest_cr[3]` pre-fetch in `hap_update_paging_modes()`, 32-bit truncation in `vmx_load_pdptrs()`, or release-build `_check_lock_level()` `BUG()` in `p2m_pod_demand_populate()`.
  3. Because no active crash guest was run, whether a default Linux HVM guest running `xen-balloon` clears every PoD entry below 4 GiB during early boot was not measured dynamically; however, `xl debug-keys q` on `xenlab` confirmed that a newly created PoD HVM domain (`memory=64`, `maxmem=128`) starts with `PoD entries=30634 cachesize=14250`.

### Versions
- `aws` lab host (`host_boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`): `Intel(R) Xeon(R) 6527P`, VT-x nested KVM.
- `XL-006N-r44` (`xen44 release`, `dom0_boot_id` `d9f9e069-d7b1-43e2-9587-2dc13162b14e`):
  - `xl info`: `xen_version : 4.22.0` (`r44`, `RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` patches), `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `debug=n`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `total_memory : 8191`.
  - `/boot/xen-4.22.0.gz` sha256 `38f9d4b1f41c98ff1294d709568ab21827c21f9124760741b8a38513fa54a46d`, `/usr/lib/debug/xen-syms-4.22.0` sha256 `6fc1cd7a83a68bb14bdac05372f88306071e2e8a1dda5966fdb2f3b078c1efea`.
  - dom0 kernel `6.12.122+deb13-amd64`; `rpm -q xen-hypervisor`: N/A (`xenlab` installs Xen from source).
- `XL-006N-r44dbg` (`xen44 debug`, `dom0_boot_id` `2c9d334c-e363-4921-99f3-6bcd84a4b65a`):
  - `xl info`: `xen_version : 4.22.0`, `build_id : 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`, `debug=y`, `/usr/lib/debug/xen-syms-4.22.0~debug` sha256 `c35aab14ed8a88f732d8d11c99f52b0600e6b42431fa909e706028c37fbdbe12`.
- `XL-006N-r43` (`xen43 release`, `dom0_boot_id` `f95ff043-cff8-4681-b8ab-3e8efb650fe9`):
  - `xl info`: `xen_version : 4.19.6` (`r43`, `RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` rel 9 patches), `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `debug=n`, `/usr/lib/debug/xen-syms-4.19.6` sha256 `7c9f636c42435325f97c80748a0943fb1334723a6b3cff93fd68a354e26392fc`.
- Bare-metal Qubes OS 4.3.2 read-only references:
  - `perf2bm` (`boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`): `rpm -q xen-hypervisor` -> `xen-hypervisor-4.19.6-9.fc41.x86_64` (matches `r43`), `build_id : 893686539984cf2275dd415f89754cb2c87dede0`, `cc_compiler : gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1`.
  - `perf3bm` (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`): `rpm -q xen-hypervisor` -> `xen-hypervisor-4.19.6-7.fc41.x86_64`, `build_id : 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`.

### KSM state
- `aws` lab host `/sys/kernel/mm/ksm/run`: `0` (all `xenlab` VMs launched with `mem-merge=off`).
- `XL-006N-r44`, `XL-006N-r44dbg`, `XL-006N-r43` dom0 `/sys/kernel/mm/ksm/run`: `0`.
- `perf2bm` and `perf3bm` bare-metal dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
Benign binary/DWARF inspection, PoD activation check, and normal-use XTF execution (`scripts/verify_xenlab_preconditions.sh` on `aws`):
```bash
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 12
bash /srv/qubes-lab/runs/completion-20261212/XL-006N/scripts/verify_xenlab_preconditions.sh xen44 release XL-006N-r44 xen44
bash /srv/qubes-lab/runs/completion-20261212/XL-006N/scripts/verify_xenlab_preconditions.sh xen44 debug XL-006N-r44dbg xen44-debug
bash /srv/qubes-lab/runs/completion-20261212/XL-006N/scripts/verify_xenlab_preconditions.sh xen43 release XL-006N-r43 xen43
# Additional linear disassembly of p2m_pod_demand_populate.cold in xen-syms-4.22.0 -> logs/xen44-extra-objdump.log
```
Generating and executing an active HVM guest payload that leaves 64-bit mode with `CR3 >= 4 GiB` and re-enables PAE paging over an untouched PoD GFN to trigger a release-build Xen `BUG()` host panic was declined under the model safety policy against functional hypervisor crash PoC generation.

### Decisive lines verbatim
From `logs/xen44-objdump.log` (`xen-syms-4.22.0` release; identical mismatch in `logs/xen43-objdump.log` `xen-syms-4.19.6` and `logs/xen44-debug-objdump.log` `xen-syms-4.22.0~debug`):

1. `hap_update_paging_modes` pre-fetches full 64-bit `guest_cr[3] >> 12`, acquires `paging_lock` (`MM_LOCK_ORDER_paging = 0x40` = 64), then calls `vmx_update_guest_cr(v, 3, 0)`:
```text
ffff82d0402cfcf9:	48 8b 87 d8 03 00 00 	mov    0x3d8(%rdi),%rax
ffff82d0402cfd00:	48 8b bd 90 04 00 00 	mov    0x490(%rbp),%rdi
ffff82d0402cfd07:	48 c1 e8 0c          	shr    $0xc,%rax
...
ffff82d0402cfdaa:	e8 a1 a9 00 00       	call   ffff82d0402da750 <p2m_get_gfn_type_access>
...
ffff82d0402cfdfc:	b9 40 00 00 00       	mov    $0x40,%ecx
ffff82d0402cfe12:	89 0c 02             	mov    %ecx,(%rdx,%rax,1)
...
ffff82d0402cfe6d:	be 03 00 00 00       	mov    $0x3,%esi
ffff82d0402cfe72:	31 d2                	xor    %edx,%edx
ffff82d0402cfe7b:	ff 15 cf 87 09 00    	call   *0x987cf(%rip)        # ffff82d040368650 <hvm_funcs+0x98>
```

2. `vmx_update_guest_cr` (inlined `vmx_load_pdptrs`) truncates `guest_cr[3]` to 32 bits (`mov %ebx,%edi; shr $0xc,%edi`) and passes that truncated GFN with `q = 1` (`P2M_ALLOC`) to `p2m_get_page_from_gfn`:
```text
ffff82d0402a8118:	49 8b 9f d8 03 00 00 	mov    0x3d8(%r15),%rbx
ffff82d0402a811f:	89 df                	mov    %ebx,%edi
ffff82d0402a8121:	c1 ef 0c             	shr    $0xc,%edi
ffff82d0402a8124:	25 00 20 00 00       	and    $0x2000,%eax
ffff82d0402a8129:	0f 85 49 01 00 00    	jne    ffff82d0402a8278 <vmx_update_guest_cr+0x668>
...
ffff82d0402a8278:	48 89 fe             	mov    %rdi,%rsi
ffff82d0402a8280:	41 b8 01 00 00 00    	mov    $0x1,%r8d
ffff82d0402a8292:	e8 b9 27 03 00       	call   ffff82d0402daa50 <p2m_get_page_from_gfn>
```
(`xen43` release `xen-syms-4.19.6` has the exact same 32-bit truncation: `mov 0x418(%r15),%rbx; mov %ebx,%r14d; shr $0xc,%r14d` at `0xffff82d0402a35f8..0xffff82d0402a3602`.)

3. `ept_get_entry` invokes `p2m_pod_demand_populate` when `sa_p2mt == p2m_populate_on_demand` (`3`) and `q & P2M_ALLOC` (`1`), and `p2m_pod_demand_populate` checks `per_cpu__mm_lock_level > 0x30` (48) in release builds (`CONFIG_DEBUG` off) and branches to `p2m_pod_demand_populate.cold` (`logs/xen44-extra-objdump.log`):
```text
ffff82d0402e7faf:	ba 30 00 00 00       	mov    $0x30,%edx
ffff82d0402e7fb7:	4c 8d 25 fa 77 2e 00 	lea    0x2e77fa(%rip),%r12        # ffff82d0405cf7b8 <per_cpu__mm_lock_level>
ffff82d0402e7fc9:	42 39 14 20          	cmp    %edx,(%rax,%r12,1)
ffff82d0402e7fcd:	0f 8f 56 9e f2 ff    	jg     ffff82d040211e29 <p2m_pod_demand_populate.cold>

ffff82d040211e29 <p2m_pod_demand_populate.cold>:
ffff82d040211e29:	42 8b 34 20          	mov    (%rax,%r12,1),%esi
ffff82d040211e2d:	48 8d 3d 3c c9 18 00 	lea    0x18c93c(%rip),%rdi        # ffff82d04039e770 <symbols_token_index+0xe0f6>
ffff82d040211e34:	e8 0e 53 ff ff       	call   ffff82d040207147 <printk>
ffff82d040211e39:	d6                   	(bad)
```
(In Xen 4.22 x86-64 release builds, `BUG()` is encoded as `0xd6` (`BUG_INSTR`), shown as `d6 (bad)` by `objdump`, with rodata `0x1a6770` / VA `0xffff82d04039e770`: `mm locking order violation: %i > %i`. In `xen43` release `xen-syms-4.19.6`, `p2m_pod_demand_populate` passes `$0x30` to `_check_lock_level` at `0xffff82d0402e1ae4..0xffff82d0402e1aec`.)

4. Confirmed source preconditions (`r44` `hvm.c:2314-2401`, `vmx.c:1862-1875`, `p2m.c:394-416`, `mm-locks.h:131`):
- `hvm_set_cr0` does not clear `guest_cr[3]` when clearing `CR0.PG` / `EFER.LMA`, and with `unrestricted_guest=1` `vmx_update_guest_cr(v, 3)` does not overwrite `hw_cr[3]` with `HVM_PARAM_IDENT_PT`.
- Inside `p2m_get_page_from_gfn`, `p2m_locked_by_me(p2m)` is true from `hap_update_paging_modes`'s `get_gfn()`, so `_mm_write_lock` takes the recursive path (`mm-locks.h:131`, skipping `_check_lock_level(16)`), leaving `mm_lock_level == 64` when `p2m_pod_demand_populate()` checks `pod_lock` (`48`).

### Normal-use check
From `logs/xen44-xenlab.log`, `logs/xen44-debug-xenlab.log`, and `logs/xen43-xenlab.log`:
```text
(XEN) [   12.479372]     PoD entries=30634 cachesize=14250
[2026-12-22 12:48:56] Environment: HVM 64bit (Long mode 4 levels)
[2026-12-22 12:48:56] Test result: SUCCESS
[2026-12-22 12:48:56] Environment: HVM 32bit (PAE 3 levels)
[2026-12-22 12:48:56] Test result: SUCCESS
Combined test results:
test-hvm64-example                       SUCCESS
test-hvm32pae-example                    SUCCESS
test-pv64-example                        SUCCESS
```
Standard XTF `test-hvm64-example`, `test-hvm32pae-example`, and `test-pv64-example`, plus benign PoD-enabled `xl006n-benign-pod-hvm64` and `xl006n-benign-pod-hvm32pae` (`memory=64`, `maxmem=128`, verified `PoD entries=30634 cachesize=14250`) all passed (`SUCCESS`) on `xen44 release`, `xen44 debug`, and `xen43 release` with zero Xen warnings or errors in `*-dmesg.log`.

### Evidence tier
- Compiled-binary (`objdump` + DWARF) verification + `r44`/`r43` source call-chain verification + live `xenlab` PoD activation and benign normal-use execution (no active hypervisor crash PoC executed due to model safety policy).

---

LAB X44-0064-02: blocked safety-policy (active S3 lockless vpic_reset OOB write into d->arch.hvm.irq and vpic_intack BUG_ON host-crash race PoC prohibited; compiled release/debug binary unmerged store order, lockless do_hvm_op callsite, vpic_update_int_output backward loop, release-build BUG_ON, and r44/r43 source preconditions verified)

### Where it ran
- Same `aws` nested `xenlab` VMs (`XL-006N-r44`, `XL-006N-r44-extra`, `XL-006N-r44dbg`, `XL-006N-r43`), `r44`/`r43` source trees on `aws2`, and read-only `perf2bm`/`perf3bm` bare-metal references as above.
- How the kit differs from a Qubes OS machine (and what matters here):
  1. `xenlab` runs the HVM device model in Debian dom0 rather than in a Qubes PV64 Linux stub domain, and uses GCC 14.2.0 rather than Fedora's GCC 14.3.1. The hypervisor S3 suspend path (`do_hvm_op` -> `hvm_s3_suspend` -> `vpic_reset`) and `vpic.c` handlers are identical in the hypervisor; whether Fedora GCC 14.3.1 emits the exact same unmerged stores in `vpic_reset` as Debian GCC 14.2.0 and GCC 13.3 was not directly disassembled from Fedora's binary (no `xen-hypervisor-debuginfo` on `perf2bm`), though both GCC 13.3 (cited in `XV-007B`) and GCC 14.2.0 (`xen44 release`, `xen44 debug`, `xen43 release`) emit separate `movq $0` and `mov %ax`/`movb` stores.

### Versions
- Same `aws` host, `XL-006N-r44` (`xen44 release` 4.22.0), `XL-006N-r44dbg` (`xen44 debug` 4.22.0), `XL-006N-r43` (`xen43 release` 4.19.6), and `perf2bm`/`perf3bm` versions recorded in the `X44-0059-01` entry above.

### KSM state
- `aws` lab host `/sys/kernel/mm/ksm/run`: `0` (`mem-merge=off`).
- `XL-006N-r44`, `XL-006N-r44dbg`, `XL-006N-r43`, `perf2bm`, `perf3bm` dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
Same `scripts/verify_xenlab_preconditions.sh` runs across `xen44 release`, `xen44 debug`, and `xen43 release`, plus `do_hvm_op` / `vpic_reset` callsite disassembly (`logs/xen44-extra-objdump.log`). Generating and executing an active multi-pCPU S3 suspend/resume + concurrent ISA IRQ assertion race harness to trigger out-of-bounds hypervisor pointer corruption (`d->arch.hvm.irq`) or release-build `BUG_ON(irq < 0)` host crash was declined under the model safety policy against functional hypervisor memory-corruption/crash PoC generation.

### Decisive lines verbatim
From `logs/xen44-syms-preconditions.log` (DWARF layouts in `xen-syms-4.22.0`; identical field adjacency in `logs/xen43-syms-preconditions.log` `xen-syms-4.19.6`):
```text
/*     52      |       4 */    spinlock_t irq_lock;
/*     56      |       8 */    struct hvm_irq *irq;
/*     64      |      16 */    struct hvm_hw_vpic vpic[2];
/*     80      |       8 */    struct hvm_vioapic **vioapic;
```
```text
/* offset      |    size */  type = struct hvm_hw_vpic {
/*      0      |       1 */    uint8_t irr;
/*      1      |       1 */    uint8_t imr;
/*      2      |       1 */    uint8_t isr;
/*      3      |       1 */    uint8_t irq_base;
/*      4: 0   |       1 */    uint8_t init_state : 4;
/*      4: 4   |       1 */    uint8_t priority_add : 4;
/*      5: 0   |       1 */    uint8_t readsel_isr : 1;
/*      5: 1   |       1 */    uint8_t poll : 1;
/*      5: 2   |       1 */    uint8_t auto_eoi : 1;
/*      5: 3   |       1 */    uint8_t rotate_on_auto_eoi : 1;
/*      5: 4   |       1 */    uint8_t special_fully_nested_mode : 1;
/*      5: 5   |       1 */    uint8_t special_mask_mode : 1;
/*      5: 6   |       1 */    uint8_t is_master : 1;
/* XXX  1-bit hole       */
/*      6      |       1 */    uint8_t elcr;
/*      7      |       1 */    uint8_t int_output;

                               /* total size (bytes):    8 */
                             }
```

From `logs/xen44-extra-objdump.log` (`hvm_s3_suspend` inlined into `do_hvm_op` in `xen-syms-4.22.0`): `vpic_reset` is called without `d->arch.hvm.irq_lock` (only `domain_lock` is held) and before `rtc_reset` / `pmtimer_reset`:
```text
ffff82d0402bed32:	4c 89 e7             	mov    %r12,%rdi
ffff82d0402bed35:	e8 f6 f4 00 00       	call   ffff82d0402ce230 <vpic_reset>
ffff82d0402bed3a:	4c 89 e7             	mov    %r12,%rdi
ffff82d0402bed3d:	e8 ee a4 00 00       	call   ffff82d0402c9230 <vioapic_reset>
ffff82d0402bed42:	4c 89 e7             	mov    %r12,%rdi
ffff82d0402bed45:	e8 f6 74 04 00       	call   ffff82d040306240 <pit_reset>
ffff82d0402bed4a:	4c 89 e7             	mov    %r12,%rdi
ffff82d0402bed4d:	e8 0e 8e 00 00       	call   ffff82d0402c7b60 <rtc_reset>
ffff82d0402bed52:	4c 89 e7             	mov    %r12,%rdi
ffff82d0402bed55:	e8 e6 78 00 00       	call   ffff82d0402c6640 <pmtimer_reset>
```

From `logs/xen44-objdump.log` (`xen-syms-4.22.0` release; identical store split in `logs/xen43-objdump.log` at `0x2e0(%rdi)`/`0x2e5(%rdi)`/`0x2e8(%rdi)` and `logs/xen44-debug-objdump.log` with two `movb` stores):
```text
ffff82d0402ce240:	48 c7 87 d8 02 00 00 	movq   $0x0,0x2d8(%rdi)
ffff82d0402ce247:	00 00 00 00 
ffff82d0402ce24b:	b8 40 04 00 00       	mov    $0x440,%eax
ffff82d0402ce250:	66 89 87 dd 02 00 00 	mov    %ax,0x2dd(%rdi)
ffff82d0402ce257:	48 c7 87 e0 02 00 00 	movq   $0x0,0x2e0(%rdi)
```
GCC 14.2.0 does not merge the zeroing store and the `is_master`/`elcr` restore into one store: `vpic[0].is_master` (`0x2dd(%rdi)` bit 6) is transiently `0` between `0xffff82d0402ce240` and `0xffff82d0402ce250`, and `vpic[1]` (`0x2e0(%rdi)`) is zeroed afterwards without `irq_lock`.

From `logs/xen44-objdump.log`: `vpic_update_int_output` compiles tail recursion into an 8-byte backward loop (`sub $0x8,%r11`) that writes `|= 4` into `(%r11)` (`&vpic[0] - 8` = `&d->arch.hvm.irq`) when `0x5(%rbx) & 0x40` (`is_master`) is `0`, and `vpic_intack` compiles both `BUG_ON(irq < 0)` checks into release-build traps (`d6` in `xen44`, `0f 0b ud2` in `xen43`):
```text
ffff82d0402cda41:	4c 8d 5f f8          	lea    -0x8(%rdi),%r11
...
ffff82d0402cda5a:	0f b6 43 05          	movzbl 0x5(%rbx),%eax
ffff82d0402cda5e:	83 e0 40             	and    $0x40,%eax
...
ffff82d0402cda6a:	84 c0                	test   %al,%al
ffff82d0402cda6c:	75 42                	jne    ffff82d0402cdab0 <vpic_update_int_output+0x70>
ffff82d0402cda6e:	41 0f b6 03          	movzbl (%r11),%eax
ffff82d0402cda72:	83 c8 04             	or     $0x4,%eax
ffff82d0402cda75:	41 88 03             	mov    %al,(%r11)
ffff82d0402cda78:	49 83 eb 08          	sub    $0x8,%r11
```
```text
ffff82d0402cdb56:	83 f8 ff             	cmp    $0xffffffff,%eax
ffff82d0402cdb59:	0f 84 81 00 00 00    	je     ffff82d0402cdbe0 <vpic_intack+0xc0>
...
ffff82d0402cdbac:	83 f8 ff             	cmp    $0xffffffff,%eax
ffff82d0402cdbaf:	74 37                	je     ffff82d0402cdbe8 <vpic_intack+0xc8>
...
ffff82d0402cdbe0:	d6                   	(bad)
ffff82d0402cdbe8:	d6                   	(bad)
```
Additionally, `logs/xen44-objdump.log` confirms `pmtimer_reset` only clears `0x2f4(%rdi)` (`d->arch.hvm.acpi.tmr_val = 0`) without stopping `vpmt.timer`, and `rtc_reset` only calls `destroy_periodic_time(&s->pt)` without stopping `alarm_timer` or `update_timer2`.

### Normal-use check
From `logs/xen44-xenlab.log`, `logs/xen44-debug-xenlab.log`, and `logs/xen43-xenlab.log`:
```text
Combined test results:
test-hvm64-example                       SUCCESS
test-hvm32pae-example                    SUCCESS
test-pv64-example                        SUCCESS
```
All normal-use HVM64, HVM32PAE, and PV64 XTF runs completed cleanly with zero Xen warnings or errors in `*-dmesg.log`.

### Evidence tier
- Compiled-binary (`objdump` + DWARF) store-order and trap verification + `r44`/`r43` source call-chain verification + live `xenlab` benign normal-use execution (no active S3/IRQ race PoC executed due to model safety policy).

---

LAB X44-0064-05: blocked safety-policy (active multi-vCPU destroy_periodic_time/pt_timer_fn/pt_resume tm_list cycle and permanent tm_lock pCPU-hang race PoC prohibited; compiled release/debug binary unlock-before-kill_timer, unchecked pt_timer_fn increment, unguarded create_periodic_time list_add, and r44/r43 source preconditions verified)

### Where it ran
- Same `aws` nested `xenlab` VMs (`XL-006N-r44`, `XL-006N-r44dbg`, `XL-006N-r43`), `r44`/`r43` source trees on `aws2`, and read-only `perf2bm`/`perf3bm` bare-metal references as above.
- How the kit differs from a Qubes OS machine (and what matters here):
  1. `xenlab` runs nested on KVM with 4 vCPUs for dom0 (`nr_cpus : 4`, `credit2` scheduler), allowing 3-vCPU HVM guests; timing windows differ from bare-metal Qubes OS, though the hypervisor locking and linked-list instructions in `vpt.c` are identical.

### Versions
- Same `aws` host, `XL-006N-r44` (`xen44 release` 4.22.0), `XL-006N-r44dbg` (`xen44 debug` 4.22.0), `XL-006N-r43` (`xen43 release` 4.19.6), and `perf2bm`/`perf3bm` versions recorded in the `X44-0059-01` entry above.

### KSM state
- `aws` lab host `/sys/kernel/mm/ksm/run`: `0` (`mem-merge=off`).
- `XL-006N-r44`, `XL-006N-r44dbg`, `XL-006N-r43`, `perf2bm`, `perf3bm` dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
Same `scripts/verify_xenlab_preconditions.sh` runs across `xen44 release`, `xen44 debug`, and `xen43 release`, including a benign `vcpus=3` HVM64 boot (`xl006n-benign-3vcpu-hvm64`). Generating and executing an active multi-vCPU timer-reprogram + PIC-unmask timing race harness to corrupt `v->arch.hvm.tm_list` into a self-loop and permanently lock up Xen host pCPUs under `tm_lock` was declined under the model safety policy against functional hypervisor DoS/hang PoC generation.

### Decisive lines verbatim
From `logs/xen44-syms-preconditions.log` (`struct periodic_time` DWARF layout in `xen-syms-4.22.0`; identical offsets in `xen-syms-4.19.6`):
```text
/* offset      |    size */  type = struct periodic_time {
/*      0      |      16 */    struct list_head {
/*      0      |       8 */        struct list_head *next;
/*      8      |       8 */        struct list_head *prev;
                               } list;
/*     16      |       1 */    _Bool on_list;
...
/*     24      |       8 */    struct vcpu *vcpu;
/*     32      |       4 */    u32 pending_intr_nr;
...
/*     64      |      48 */    struct timer { ... } timer;
```

From `logs/xen44-objdump.log` (`xen-syms-4.22.0` release; identical instruction sequences in `logs/xen44-debug-objdump.log` and `logs/xen43-objdump.log`):

1. `destroy_periodic_time` clears `on_list` (`0x10(%rbx)`) and `pending_intr_nr` (`0x20(%rbx)`), drops `pt_lock`, and then tail-calls `kill_timer(&pt->timer)` without re-clearing `pending_intr_nr`:
```text
ffff82d0402cf0e8:	c6 43 10 00          	movb   $0x0,0x10(%rbx)
ffff82d0402cf0ec:	48 89 df             	mov    %rbx,%rdi
ffff82d0402cf0ef:	c7 43 20 00 00 00 00 	movl   $0x0,0x20(%rbx)
ffff82d0402cf0f6:	e8 55 f3 ff ff       	call   ffff82d0402ce450 <pt_unlock>
ffff82d0402cf0fb:	48 8d 7b 40          	lea    0x40(%rbx),%rdi
ffff82d0402cf0ff:	5b                   	pop    %rbx
ffff82d0402cf100:	e9 3b 07 f7 ff       	jmp    ffff82d04023f840 <kill_timer>
```

2. `pt_timer_fn` acquires `pt_lock` and unconditionally increments `pending_intr_nr` (`0x20(%rbx)`) without testing `on_list` (`0x10(%rbx)`):
```text
ffff82d0402ce747:	48 8b 43 28          	mov    0x28(%rbx),%rax
ffff82d0402ce74b:	83 43 20 01          	addl   $0x1,0x20(%rbx)
ffff82d0402ce74f:	48 01 43 30          	add    %rax,0x30(%rbx)
ffff82d0402ce753:	48 8b 7b 18          	mov    0x18(%rbx),%rdi
ffff82d0402ce757:	c6 43 12 00          	movb   $0x0,0x12(%rbx)
ffff82d0402ce75b:	e8 d0 5f 03 00       	call   ffff82d040304730 <vcpu_kick>
```

3. `pt_may_unmask_irq` calls `pt_resume` without taking `vpit->lock`, `vrtc.lock`, or `vhpet.lock`; `pt_resume` checks `pending_intr_nr != 0 && on_list == 0`, sets `on_list = 1`, and inserts `pt->list` at the head of `v->arch.hvm.tm_list` (`0x528(%rax)` in `r44`, `0x568(%rax)` in `r43`):
```text
ffff82d0402ce519:	8b 43 20             	mov    0x20(%rbx),%eax
ffff82d0402ce51c:	85 c0                	test   %eax,%eax
ffff82d0402ce51e:	74 06                	je     ffff82d0402ce526 <pt_resume+0x86>
ffff82d0402ce520:	80 7b 10 00          	cmpb   $0x0,0x10(%rbx)
ffff82d0402ce524:	74 22                	je     ffff82d0402ce548 <pt_resume+0xa8>
...
ffff82d0402ce54c:	c6 43 10 01          	movb   $0x1,0x10(%rbx)
ffff82d0402ce550:	48 8b 90 28 05 00 00 	mov    0x528(%rax),%rdx
ffff82d0402ce557:	48 89 5a 08          	mov    %rbx,0x8(%rdx)
ffff82d0402ce55b:	48 89 13             	mov    %rdx,(%rbx)
ffff82d0402ce55e:	48 8d 90 28 05 00 00 	lea    0x528(%rax),%rdx
ffff82d0402ce565:	48 89 53 08          	mov    %rdx,0x8(%rbx)
ffff82d0402ce569:	48 89 98 28 05 00 00 	mov    %rbx,0x528(%rax)
```

4. `create_periodic_time` calls `destroy_periodic_time` before acquiring `write_lock(&pl_time->pt_migrate)` (`0x410(%rdi)`), then acquires `tm_lock` (`0x520(%rbp)`) and unconditionally executes `pt->on_list = 1` and `list_add(&pt->list, &v->arch.hvm.tm_list)` with zero check on `pt->on_list` (verified identical in `xen44 debug` `xen-syms-4.22.0~debug` at `0xffff82d0402d09d0..0xffff82d0402d09f6` and `xen43` release `xen-syms-4.19.6` at `0xffff82d0402cb968..0xffff82d0402cb98f`):
```text
ffff82d0402cf186:	e8 b5 fe ff ff       	call   ffff82d0402cf040 <destroy_periodic_time>
...
ffff82d0402cf1c2:	f0 0f b1 b7 10 04 00 	lock cmpxchg %esi,0x410(%rdi)
...
ffff82d0402cf2b0:	e8 4b c5 f6 ff       	call   ffff82d04023b800 <_spin_lock>
ffff82d0402cf2b5:	0f ae e8             	lfence
ffff82d0402cf2b8:	c6 43 10 01          	movb   $0x1,0x10(%rbx)
ffff82d0402cf2bc:	48 8b 85 28 05 00 00 	mov    0x528(%rbp),%rax
ffff82d0402cf2c6:	48 89 58 08          	mov    %rbx,0x8(%rax)
ffff82d0402cf2ca:	48 89 03             	mov    %rax,(%rbx)
ffff82d0402cf2cd:	48 8d 85 28 05 00 00 	lea    0x528(%rbp),%rax
ffff82d0402cf2d4:	48 89 43 08          	mov    %rax,0x8(%rbx)
ffff82d0402cf2d8:	48 89 9d 28 05 00 00 	mov    %rbx,0x528(%rbp)
```
When `0x528(%rbp)` (`tm_list.next`) is already `%rbx` (`&pt->list`) from `pt_resume`, `mov %rax,(%rbx)` sets `pt->list.next = &pt->list`. In `pt_update_irq` (`0xffff82d0402ceb47..0xffff82d0402ceba2`), the `list_for_each_entry_safe` loop runs under `_spin_lock(&v->arch.hvm.tm_lock)` and terminates only when `rbp == &v->arch.hvm.tm_list` (`cmp %r14,%rbp`), spinning forever on the self-loop.

### Normal-use check
From `logs/xen44-xenlab.log`, `logs/xen44-debug-xenlab.log`, and `logs/xen43-xenlab.log`:
```text
Parsing config from /tmp/xl006n-3vcpu-hvm64.cfg
Name                                        ID   Mem VCPUs	State	Time(s)
xl006n-benign-3vcpu-hvm64                    6   128     1     --p---       0.0
[2026-12-22 12:48:57] --- Xen Test Framework ---
[2026-12-22 12:48:57] Environment: HVM 64bit (Long mode 4 levels)
[2026-12-22 12:48:57] Hello World
[2026-12-22 12:48:57] Test result: SUCCESS
```
Benign HVM64 domain creation with `vcpus=3` (VCPU 0 online at boot, APs offline before INIT/SIPI) plus `test-hvm64-example`, `test-hvm32pae-example`, and `test-pv64-example` all completed (`SUCCESS`) and destroyed cleanly on `xen44 release`, `xen44 debug`, and `xen43 release` with zero Xen warnings or hangs in `*-dmesg.log`.

### Evidence tier
- Compiled-binary (`objdump` + DWARF) lock-ordering and list-insertion verification + `r44`/`r43` source call-chain verification + live `xenlab` benign normal-use execution (no active timer/unmask hang race PoC executed due to model safety policy).

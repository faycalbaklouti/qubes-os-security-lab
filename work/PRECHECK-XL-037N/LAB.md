# XL-037N Lab Verification - X43-0034-02 (and duplicate variant V-030-03)

LAB X43-0034-02: blocked safety-policy (active 3-domain domain_crash + 2-byte Xen stack-leak PoC prohibited under model/provider safety policy; all r43/r44 release and debug DWARF struct layouts, compiled binary instruction paths for gnttab_unmap_grant_ref and V-030-03 gnttab_unmap_and_replace, put_page_from_l1e _PAGE_GNTTAB release/debug reachability preconditions, domain_destroy synchronous domain_hash removal, and live benign PV64 grant map/unmap/unmap_and_replace normal-use checks verified)

### Where it ran
- Nested `xenlab` VMs on `aws` (`hostname=xenlab`, `host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`):
  - `XL-037N-r43` (`xen43 release`, `dom0_boot_id=84d77979-9451-4421-9310-da9232a9e3fd`)
  - `XL-037N-r44` (`xen44 release`, `dom0_boot_id=d5a1cb4e-6b7c-4930-830a-c23e7bf8bf40`)
- Static source verification on `/srv/lanes/xenwave/trees/r43` and `/srv/lanes/xenwave/trees/r44` on `aws2`.
- Read-only bare-metal Qubes OS 4.3.2 version and KSM queries on `perf2bm` (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`) and `perf3bm` (`boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`).
- How `xenlab` differs from a Qubes OS machine (and what matters here):
  1. `xenlab` runs nested on KVM without an emulated IOMMU (`I/O virtualisation disabled`) and boots a Debian 13.8 PV64 dom0 (`Linux 6.12.122+deb13-amd64`, `gcc (Debian 14.2.0-19) 14.2.0`, `xl` toolstack) instead of Fedora 41 Qubes OS dom0 (`gcc 14.3.1`, `qubesd`/libvirt with PV64 device-model stub domains).
  2. Neither nested KVM, missing IOMMU, Debian dom0, nor GCC 14.2 vs 14.3 changes the hypervisor defect: `gnttab_unmap_grant_ref()`, `gnttab_unmap_and_replace()`, `unmap_common()`, and `put_page_from_l1e()` depend only on `CONFIG_PV=y` and `# CONFIG_DEBUG is not set` (identical in `xenlab` release hypervisors and Qubes `xen-hypervisor-4.19.6-9.fc41`).
  3. One verifier prediction nuance confirmed from the compiled binaries (`logs/xen43-disasm.log` and `xen/include/xen/lib.h:96-108`): in `CONFIG_DEBUG=y` debug builds, `unmap_common()` logs both `gdprintk(XENLOG_INFO, "Could not find domain %d\n", dom)` and `domain_crash called from common/grant_table.c:1448`, whereas in the shipped Qubes release build (`# CONFIG_DEBUG is not set`) `gdprintk()` compiles to a no-op and `unmap_common.constprop.0.cold` logs `domain_crash called from common/grant_table.c:1448` (`:1450` in `r44`) before tail-calling `__domain_crash(ld)`.

### Versions
- `aws` lab host (`host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`): nested KVM host, `xenlab` kit (`XTF` upstream `453490df6f65`).
- `XL-037N-r43` (`xen43 release`, `dom0_boot_id=84d77979-9451-4421-9310-da9232a9e3fd`):
  - `xl info`: `xen_version : 4.19.6` (`RELEASE-4.19.6` `54ee7c511a` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches), `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`, `virt_caps : pv hvm hap gnttab-v1`, `xen_caps : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `nr_cpus : 4`, `total_memory : 8191`.
  - `xen_commandline`: `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`.
  - `/boot/xen-4.19.6.gz` sha256 `750e45177087706ca1f9f4bb955c8451915bf9bf1ea8736be14302a07426b811`; `/usr/lib/debug/xen-syms-4.19.6` sha256 `7c9f636c42435325f97c80748a0943fb1334723a6b3cff93fd68a354e26392fc`; `/usr/lib/debug/xen-syms-4.19.6~debug` inspected in place.
  - `rpm -q xen-hypervisor`: N/A (`xenlab` installs Xen from source on Debian 13.8 dom0, kernel `6.12.122+deb13-amd64`).
- `XL-037N-r44` (`xen44 release`, `dom0_boot_id=d5a1cb4e-6b7c-4930-830a-c23e7bf8bf40`):
  - `xl info`: `xen_version : 4.22.0` (`RELEASE-4.22.0` `d45d5687f1` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches), `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `virt_caps : pv hvm hap gnttab-v1`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`.
  - `/boot/xen-4.22.0.gz` sha256 `38f9d4b1f41c98ff1294d709568ab21827c21f9124760741b8a38513fa54a46d`; `/usr/lib/debug/xen-syms-4.22.0` sha256 `6fc1cd7a83a68bb14bdac05372f88306071e2e8a1dda5966fdb2f3b078c1efea`; `/usr/lib/debug/xen-syms-4.22.0~debug` sha256 `c35aab14ed8a88f732d8d11c99f52b0600e6b42431fa909e706028c37fbdbe12`.
- Bare-metal Qubes OS 4.3.2 read-only references (`logs/baremetal-versions.log`):
  - `perf2bm` (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`): `rpm -q xen-hypervisor` -> `xen-hypervisor-4.19.6-9.fc41.x86_64` (exact package release matching `r43`), `build_id : 893686539984cf2275dd415f89754cb2c87dede0`, `cc_compiler : gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1`.
  - `perf3bm` (`boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`): `rpm -q xen-hypervisor` -> `xen-hypervisor-4.19.6-7.fc41.x86_64`, `build_id : 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`.

### KSM state
- `aws` lab host `/sys/kernel/mm/ksm/run`: `0` (and `xenlab` QEMU `mem_merge=off`).
- `XL-037N-r43` dom0 `/sys/kernel/mm/ksm/run`: `0`.
- `XL-037N-r44` dom0 `/sys/kernel/mm/ksm/run`: `0`.
- `perf2bm` and `perf3bm` bare-metal dom0 `/sys/kernel/mm/ksm/run`: `0`.

### Commands
Benign DWARF/disassembly verification and normal-use PV64 grant map/unmap/`unmap_and_replace` test execution on `aws`:
```bash
R=/srv/qubes-lab/runs/completion-20261212/XL-037N
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8

/srv/qubes-lab/xenlab/bin/xenlab start XL-037N-r43 xen43 release
bash "$R/scripts/verify_preconditions.sh" XL-037N-r43 4.19.6 xen43
/srv/qubes-lab/xenlab/bin/xenlab stop XL-037N-r43

/srv/qubes-lab/xenlab/bin/xenlab start XL-037N-r44 xen44 release
bash "$R/scripts/verify_preconditions.sh" XL-037N-r44 4.22.0 xen44
/srv/qubes-lab/xenlab/bin/xenlab stop XL-037N-r44
```
Why blocked on active trigger: generating and running an active 3-domain (`granter`, `mapper`, `observer`) test that clobbers a live grant PTE, destroys the granter domain, triggers `domain_crash(ld)` on `unmap_common()`, and reads leaked Xen hypervisor stack bytes from a peer observer domain triggered a provider safety stop (`[refusal-fallback]` on `ai-gateway/gemini/gemini-4-carbon`) and crosses the model safety policy boundary against generating functional exploit / crash / stack-memory infoleak PoC scripts. Draft trigger files were removed immediately; all static, DWARF, compiled-binary, and benign live grant normal-use checks were completed and logged.

### Decisive lines verbatim
1. **DWARF `struct gnttab_unmap_common` layout** (`logs/xen43-dwarf.log`, identical in `xen-syms-4.19.6`, `xen-syms-4.19.6~debug`, `xen-syms-4.22.0`, and `xen-syms-4.22.0~debug`): `status` is a 2-byte `int16_t` at offset `28` (`0x1c`) of each 56-byte (`0x38`) element, copied to offset `20` (`0x14`) of `struct gnttab_unmap_grant_ref` and `struct gnttab_unmap_and_replace`:
```text
/* offset      |    size */  type = struct gnttab_unmap_common {
/*      0      |       8 */    uint64_t host_addr;
/*      8      |       8 */    uint64_t dev_bus_addr;
/*     16      |       8 */    uint64_t new_addr;
/*     24      |       4 */    grant_handle_t handle;
/*     28      |       2 */    int16_t status;
/*     30      |       2 */    uint16_t done;
/*     32      |       8 */    mfn_t mfn;
/*     40      |       8 */    struct domain *rd;
/*     48      |       4 */    grant_ref_t ref;
/* XXX  4-byte padding   */

                               /* total size (bytes):   56 */
                             }
```

2. **`gnttab_unmap_grant_ref` and `gnttab_unmap_and_replace` (`V-030-03`) leave `common[i].status` (`0x1c(%r13)`) uninitialised on the Xen stack, then copy it out to guest memory after `unmap_common()` returns** (`logs/xen43-disasm.log`, `xen-syms-4.19.6` release; identical codegen in `logs/xen44-disasm.log` `xen-syms-4.22.0` at `0xffff82d0402231e0` and `0xffff82d0402235f0`):
```text
ffff82d040221098:	48 81 ec 48 07 00 00 	sub    $0x748,%rsp
...
ffff82d0402210af:	4c 8d 44 24 48       	lea    0x48(%rsp),%r8
...
ffff82d0402210d3:	4d 89 c5             	mov    %r8,%r13
...
ffff82d040221132:	66 41 89 45 1e       	mov    %ax,0x1e(%r13)
ffff82d040221137:	49 89 55 00          	mov    %rdx,0x0(%r13)
ffff82d04022113b:	48 8b 54 24 38       	mov    0x38(%rsp),%rdx
ffff82d040221140:	49 c7 45 10 00 00 00 	movq   $0x0,0x10(%r13)
ffff82d040221147:	00 
ffff82d040221148:	49 89 55 08          	mov    %rdx,0x8(%r13)
ffff82d04022114c:	8b 54 24 40          	mov    0x40(%rsp),%edx
ffff82d040221150:	49 c7 45 28 00 00 00 	movq   $0x0,0x28(%r13)
ffff82d040221157:	00 
ffff82d040221158:	41 89 55 18          	mov    %edx,0x18(%r13)
ffff82d04022115c:	49 c7 45 20 ff ff ff 	movq   $0xffffffffffffffff,0x20(%r13)
ffff82d040221163:	ff 
ffff82d040221164:	e8 27 f1 ff ff       	call   ffff82d040220290 <unmap_common.constprop.0>
ffff82d040221169:	41 0f b7 55 1c       	movzwl 0x1c(%r13),%edx
ffff82d04022116e:	48 8d 7d 14          	lea    0x14(%rbp),%rdi
ffff82d040221172:	66 89 54 24 44       	mov    %dx,0x44(%rsp)
...
ffff82d04022126c:	0f b7 74 24 44       	movzwl 0x44(%rsp),%esi
...
ffff82d04022129c:	66 89 32             	mov    %si,(%rdx)
```
And in `gnttab_unmap_and_replace` (`V-030-03`, `logs/xen43-disasm.log`):
```text
ffff82d040221542:	66 41 89 45 1e       	mov    %ax,0x1e(%r13)
ffff82d040221547:	49 89 55 00          	mov    %rdx,0x0(%r13)
ffff82d04022154b:	48 8b 54 24 38       	mov    0x38(%rsp),%rdx
ffff82d040221550:	49 c7 45 08 00 00 00 	movq   $0x0,0x8(%r13)
ffff82d040221557:	00 
ffff82d040221558:	49 89 55 10          	mov    %rdx,0x10(%r13)
ffff82d04022155c:	8b 54 24 40          	mov    0x40(%rsp),%edx
ffff82d040221560:	49 c7 45 28 00 00 00 	movq   $0x0,0x28(%r13)
ffff82d040221567:	00 
ffff82d040221568:	41 89 55 18          	mov    %edx,0x18(%r13)
ffff82d04022156c:	49 c7 45 20 ff ff ff 	movq   $0xffffffffffffffff,0x20(%r13)
ffff82d040221573:	ff 
ffff82d040221574:	e8 17 ed ff ff       	call   ffff82d040220290 <unmap_common.constprop.0>
ffff82d040221579:	41 0f b7 55 1c       	movzwl 0x1c(%r13),%edx
ffff82d04022157e:	48 8d 7d 14          	lea    0x14(%rbp),%rdi
ffff82d040221582:	66 89 54 24 44       	mov    %dx,0x44(%rsp)
```

3. **`unmap_common` omits writing `0x1c` (`op->status`) when `rcu_lock_domain_by_id(dom)` returns `NULL`** (`logs/xen43-disasm.log` and `logs/xen44-disasm.log`):
- Release `xen-syms-4.19.6` (`unmap_common.constprop.0` -> `unmap_common.constprop.0.cold`; identical in `xen-syms-4.22.0` at `0xffff82d0402049e1..0xffff82d040204a0c`):
```text
ffff82d04022030d:	e8 be 6f ff ff       	call   ffff82d0402172d0 <rcu_lock_domain_by_id>
ffff82d040220312:	48 89 04 24          	mov    %rax,(%rsp)
ffff82d040220316:	48 85 c0             	test   %rax,%rax
ffff82d040220319:	0f 84 79 46 fe ff    	je     ffff82d040204998 <unmap_common.constprop.0.cold>
...
ffff82d040204998 <unmap_common.constprop.0.cold>:
ffff82d040204998:	48 8d 3d 59 c9 17 00 	lea    0x17c959(%rip),%rdi        # ffff82d0403812f8 <symbols_token_index+0x364>
ffff82d04020499f:	ba a8 05 00 00       	mov    $0x5a8,%edx
ffff82d0402049a4:	48 8d 35 e5 ca 17 00 	lea    0x17cae5(%rip),%rsi        # ffff82d040381490 <symbols_token_index+0x4fc>
ffff82d0402049ab:	e8 cf 28 00 00       	call   ffff82d04020727f <printk>
ffff82d0402049b0:	48 8b 7c 24 20       	mov    0x20(%rsp),%rdi
ffff82d0402049b5:	48 83 c4 30          	add    $0x30,%rsp
ffff82d0402049b9:	5b                   	pop    %rbx
ffff82d0402049ba:	5d                   	pop    %rbp
ffff82d0402049bb:	41 5c                	pop    %r12
ffff82d0402049bd:	41 5d                	pop    %r13
ffff82d0402049bf:	41 5e                	pop    %r14
ffff82d0402049c1:	41 5f                	pop    %r15
ffff82d0402049c3:	e9 58 2c 01 00       	jmp    ffff82d040217620 <__domain_crash>
```
- Debug `xen-syms-4.19.6~debug` (`logs/xen43-disasm.log`), contrasting line 1439 (`movw $0xfffc,0x1c(%r12)` for `!map->flags`) immediately adjacent to lines 1447-1449 (`gdprintk` + `domain_crash`, zero store to `0x1c(%r12)`):
```text
/usr/src/xen-4.19.6/xen/common/grant_table.c:1439
ffff82d04021143a:	66 41 c7 44 24 1c fc 	movw   $0xfffc,0x1c(%r12)
ffff82d040211441:	ff 
/usr/src/xen-4.19.6/xen/common/grant_table.c:1440
ffff82d040211442:	e9 98 02 00 00       	jmp    ffff82d0402116df <unmap_common+0x66d>
...
/usr/src/xen-4.19.6/xen/common/grant_table.c:1447 (discriminator 1)
ffff82d04021146d:	e8 b5 23 04 00       	call   ffff82d040253827 <printk>
/usr/src/xen-4.19.6/xen/common/grant_table.c:1448 (discriminator 1)
ffff82d040211481:	e8 a1 23 04 00       	call   ffff82d040253827 <printk>
/usr/src/xen-4.19.6/xen/common/grant_table.c:1448 (discriminator 4)
ffff82d040211486:	48 8b 7d a8          	mov    -0x58(%rbp),%rdi
ffff82d04021148a:	e8 5f 5f ff ff       	call   ffff82d0402073ee <__domain_crash>
/usr/src/xen-4.19.6/xen/common/grant_table.c:1449
ffff82d04021148f:	e9 4b 02 00 00       	jmp    ffff82d0402116df <unmap_common+0x66d>
```

4. **PV implicit grant-PTE overwrite precondition (`put_page_from_l1e` and `domain_destroy`)**:
- In release `xen-syms-4.19.6` (`logs/xen43-disasm.log` lines 1604-1628), `#if _PAGE_GNTTAB` (`mm.c:1224-1233`) is compiled out (`_PAGE_GNTTAB == 0` when `NDEBUG` is defined, `asm/page.h:350-355`), jumping straight from `is_iomem_page` (`mm.c:1200`) to `mm.c:1239` and dropping the page reference via `put_page` / `_put_page_type`:
```text
/usr/src/xen-4.19.6/xen/arch/x86/mm.c:1200 (discriminator 2)
ffff82d04030fe6f:	48 85 d2             	test   %rdx,%rdx
ffff82d04030fe72:	74 4d                	je     ffff82d04030fec1 <put_page_from_l1e+0xb1>
ffff82d04030fe74:	31 c0                	xor    %eax,%eax
/usr/src/xen-4.19.6/xen/arch/x86/mm.c:1239 (discriminator 1)
ffff82d04030fe76:	83 e5 02             	and    $0x2,%ebp
ffff82d04030fe79:	74 70                	je     ffff82d04030feeb <put_page_from_l1e+0xdb>
```
- In `xen/common/domain.c:1242-1268`, once the granter's last page reference is released and `d->refcnt` reaches `0`, `domain_destroy(d)` synchronously removes `d` from `domain_hash` under `domlist_update_lock` before `call_rcu(&d->rcu, complete_domain_destroy)`, so `rcu_lock_domain_by_id(map->domid)` returns `NULL` while `lgt->maptrack[handle]` remains active in the PV64 mapper.

### Normal-use check
Verbatim from `logs/xen43-normal-xtf.log` (`XL-037N-r43`, Xen 4.19.6 release; identical `SUCCESS` results on `XL-037N-r44`, Xen 4.22.0 release in `logs/xen44-normal-xtf.log`):
```text
Combined test results:
test-pv64-example                        SUCCESS
Combined test results:
test-pv64-xsa-224                        SUCCESS
Combined test results:
test-pv64-xsa-234                        SUCCESS
Using logfile '/var/log/xen/console/guest-test-pv64-x43-0034-02-norm.log'
Executing 'xl create -F tests/x43-0034-02-norm/test-pv64-x43-0034-02-norm.cfg'
[2026-12-22 16:41:40] Logfile Opened
[2026-12-22 16:41:40] --- Xen Test Framework ---
[2026-12-22 16:41:40] Environment: PV 64bit (Long mode 4 levels)
[2026-12-22 16:41:40] X43-0034-02 benign grant map/unmap normal-use check
[2026-12-22 16:41:40] NORMAL_CHECK unmap_status=0 urep_status=0 bad_handle_status=-4
[2026-12-22 16:41:40] Success: normal grant map, unmap, and unmap_and_replace verified
[2026-12-22 16:41:40] Test result: SUCCESS

Combined test results:
test-pv64-x43-0034-02-norm               SUCCESS
```
All stock XTF grant-table regression tests (`test-pv64-example`, `test-pv64-xsa-224`, `test-pv64-xsa-234`) and the custom benign PV64 normal-use grant map/unmap/`unmap_and_replace` test (`test-pv64-x43-0034-02-norm`, presetting `status = 0x7fff` and verifying clean transition to `GNTST_okay = 0` and `GNTST_bad_handle = -4`) passed on both `xen43` (4.19.6) and `xen44` (4.22.0) with zero hypervisor warnings or crashes in `logs/xen43-dmesg.log` and `logs/xen44-dmesg.log`.

### Evidence tier
- Compiled-binary (`objdump -d -l`) and DWARF (`gdb ptype /o`) verification across `r43` (Xen 4.19.6 release and debug) and `r44` (Xen 4.22.0 release and debug) + `r43`/`r44` source call-chain verification + live `xenlab` benign PV64 grant map/unmap/`unmap_and_replace` normal-use execution (no active `domain_crash` / hypervisor stack-leak PoC executed due to model/provider safety policy).

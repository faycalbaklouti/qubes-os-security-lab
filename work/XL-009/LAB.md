# XL-009 lab results: X44-0075-01

Summary:
- `X44-0075-01`: **reproduced** 3/3 with `fsts (%rbx)` (`d9 13`) and 1/1 with `fnstcw (%rbx)` (`d9 3b`, FPU-control path) on stock `xen44` release (Xen 4.22.0, `debug=n`), and **reproduced** 3/3 with `fsts (%rbx)` and 1/1 with `fnstcw (%rbx)` on stock `xen43` release (Xen 4.19.6, `debug=n`). Every run panicked Xen immediately at `RIP: e008:[<0000000000000000>]`, `cr2: 0000000000000000`, `error_code=0010` (`FATAL PAGE FAULT` in Ring-0 hypervisor context) via `x86_emulate.c#put_fpu` <- `x86_emulate` <- `pv_ro_page_fault`. Normal-use checks (`test-pv64-example` and `test-pv64-xl009-fpu-ptwr~normal`, exercising `VMASST_TYPE_writable_pagetables`, `ptwr_do_page_fault()` with `movq`, and x87 `fsts`/`fnstcw` to writable RAM) passed (`SUCCESS`) on all 8 boots before the trigger ran.

## Shared lab environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Lab host (`aws`) | Nested KVM on Intel Family 6 (`0x6`), Model 173 (`0xad`), Stepping 1 (`raw 000a06d1`), microcode `0x01000434`; `aws` `boot_id`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`; `/sys/kernel/mm/ksm/run = 0` |
| Nested Xen kit (`xenlab` on `aws`) | `/srv/qubes-lab/xenlab` (`mem-merge=off`, 4 vCPUs, 8191 MiB RAM, `noreboot`, no IOMMU). Debian 13.8 dom0 (`Linux 6.12.122+deb13-amd64`), GCC `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`. `rpm` is not installed in Debian `xenlab` dom0 (Xen is installed via `make install-tools` and `/boot/xen-*.gz`). |
| `xen44` release build | Built from tree `r44` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches). `xl info`: `xen_version : 4.22.0`, `debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b`, `virt_caps : pv hvm hap gnttab-v1`, `xen_scheduler : credit2`. |
| `xen43` release build | Built from tree `r43` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches). `xl info`: `xen_version : 4.19.6`, `debug=n`, `build_id : 2b40b081744b307f192b91d250575de2a446fa9b`, `virt_caps : pv hvm hap gnttab-v1`, `xen_scheduler : credit2`. |
| Xen command line | `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096` |
| CPU security features (SMEP / SMAP / CET-IBT) | **SMEP = 1, SMAP = 1, CET-IBT = 0.** From `xen-cpuid`: `Host 7b0 = f1bf07ab` (bit 7 `SMEP` = 1, bit 20 `SMAP` = 1); `Host 7d0 = bfc04400` on `xen44` and `bd804400` on `xen43` (bit 20 `CET_IBT` = 0). From Xen panic register dumps: `cr4 = 00000000003426e0` (`X86_CR4_SMEP = 0x00100000` set, `X86_CR4_SMAP = 0x00200000` set, `X86_CR4_CET = 0x00800000` clear). Both `r44` and `r43` `xen/.config` enable `CONFIG_XEN_IBT=y` and `CONFIG_INDIRECT_THUNK=y`, but nested KVM on `aws` does not expose `CET_IBT`. |
| KSM state | `aws` host `/sys/kernel/mm/ksm/run = 0`; `xenlab` QEMU uses `mem-merge=off`; all 8 nested dom0 boots checked `/sys/kernel/mm/ksm/run = 0`. |
| Kit differences vs Qubes OS | (1) Xen runs nested on KVM with `CET_IBT` masked off (so on bare metal with `CET_IBT=1`, the indirect call to `0x0` may trap as `#CP` or `#PF`, either way panicking Xen; this run tests only `#PF` with `CET_IBT=0`). (2) dom0 is Debian + `xl` instead of Qubes dom0 + `libvirt`/`qubesd`, and the PV64 guest is an XTF PV64 domain rather than a Qubes PV64 Linux stub domain (`*-dm`), exercising the identical Xen `handle_PF` -> `fixup_page_fault` -> `pv_ro_page_fault` -> `ptwr_do_page_fault` -> `x86_emulate(..., &ptwr_emulate_ops)` -> `x86emul_fpu` -> `put_fpu` path. (3) Compiler is Debian GCC 14.2.0 instead of Fedora GCC 14.3.1. (4) No IOMMU. |
| Cleanup | All `xenlab` VMs started by this lane (`XL-009-r44-1`, `XL-009-r44-2`, `XL-009-r44-fsts-1..3`, `XL-009-r44-fnstcw`, `XL-009-r43-fsts-1..3`, `XL-009-r43-fnstcw`) were stopped via `xenlab stop` and their `disk.qcow2` overlays deleted (`ls /srv/qubes-lab/xenlab/run/XL-009-*/disk.qcow2`: none; zero `XL-009` QEMU processes). |

---

## X44-0075-01

LAB X44-0075-01: reproduced

**Defect tested:** `get_fpu()` (`xen/arch/x86/x86_emulate/private.h:766-770` in `r44`, `:751-755` in `r43`) writes `fpu_type = (type)` before `x86emul_get_fpu()` validates `ops->get_fpu` (`x86_emulate.c:353` in `r44`, `:351` in `r43`) and `ops->put_fpu` (`:390` / `:388`). When a PV64 guest in kernel mode enables `VMASST_TYPE_writable_pagetables` and executes an x87 memory-store instruction accepted by `pv_emul_is_mem_write()` -> `x86_insn_is_mem_write()` (`util.c:194-238`, including `fsts` = `0xd9 /2` and `fnstcw` = `0xd9 /7`) against a read-only mapping of its own L1 page table, `ptwr_do_page_fault()` calls `x86_emulate(ctxt, &ptwr_emulate_ops)` where `ops->get_fpu == NULL` and `ops->put_fpu == NULL`. `x86emul_fpu()` returns `X86EMUL_UNHANDLEABLE` leaving `fpu_type == X86EMUL_FPU_fpu` and `state->fpu_ctrl == false` (even for `fnstcw`, whose `s->fpu_ctrl = true` at `fpu.c:212` runs only after `get_fpu()`). `x86_emulate()`'s `done:` label then calls `put_fpu()`, which enters the `type == X86EMUL_FPU_fpu && !state->fpu_ctrl` branch and performs an unchecked indirect call through `ops->put_fpu` (`NULL`) at `x86_emulate.c:493` (`r43`: `:491`).

### Where it ran (all 8 independent boots)

| Run | VM name | Image / build | Mode | `dom0_boot_id` | KSM (`aws`/dom0) | Normal checks | Trigger result | Log files |
|---|---|---|---|---|---|---|---|---|
| r44 fsts #1 | `XL-009-r44-fsts-1` | `xen44` release (`4.22.0`, `debug=n`) | `fsts` (`d9 13`) | `a1ac3121-e8c6-40cb-a7c3-5df0fea4287f` | `0` / `0` | `example` SUCCESS, `normal` SUCCESS | Panic on CPU 0 (`FATAL PAGE FAULT`, `RIP=0x0`, `put_fpu+0x100/0x20c`) | `logs/xen44-release-fsts-run1.{log,serial.log}` |
| r44 fsts #2 | `XL-009-r44-fsts-2` | `xen44` release (`4.22.0`, `debug=n`) | `fsts` (`d9 13`) | `2b3dd0cf-9ad4-46da-a853-f0021d310217` | `0` / `0` | `example` SUCCESS, `normal` SUCCESS | Panic on CPU 3 (`FATAL PAGE FAULT`, `RIP=0x0`, `put_fpu+0x100/0x20c`) | `logs/xen44-release-fsts-run2.{log,serial.log}` |
| r44 fsts #3 | `XL-009-r44-fsts-3` | `xen44` release (`4.22.0`, `debug=n`) | `fsts` (`d9 13`) | `868849b2-9a57-4512-b221-86695eadff63` | `0` / `0` | `example` SUCCESS, `normal` SUCCESS | Panic on CPU 0 (`FATAL PAGE FAULT`, `RIP=0x0`, `put_fpu+0x100/0x20c`) | `logs/xen44-release-fsts-run3.{log,serial.log}` |
| r44 fnstcw | `XL-009-r44-fnstcw` | `xen44` release (`4.22.0`, `debug=n`) | `fnstcw` (`d9 3b`) | `04306321-a589-4965-9597-691854322d9b` | `0` / `0` | `example` SUCCESS, `normal` SUCCESS | Panic on CPU 3 (`FATAL PAGE FAULT`, `RIP=0x0`, `put_fpu+0x100/0x20c`) | `logs/xen44-release-fnstcw-run1.{log,serial.log}` |
| r43 fsts #1 | `XL-009-r43-fsts-1` | `xen43` release (`4.19.6`, `debug=n`) | `fsts` (`d9 13`) | `bbce00bc-c777-4c20-a093-0365dc24d9fc` | `0` / `0` | `example` SUCCESS, `normal` SUCCESS | Panic on CPU 0 (`FATAL PAGE FAULT`, `RIP=0x0`, `put_fpu+0x100/0x210`) | `logs/xen43-release-fsts-run1.{log,serial.log}` |
| r43 fsts #2 | `XL-009-r43-fsts-2` | `xen43` release (`4.19.6`, `debug=n`) | `fsts` (`d9 13`) | `3956c08a-a57a-4358-a637-5b127c4bd7a0` | `0` / `0` | `example` SUCCESS, `normal` SUCCESS | Panic on CPU 0 (`FATAL PAGE FAULT`, `RIP=0x0`, `put_fpu+0x100/0x210`) | `logs/xen43-release-fsts-run2.{log,serial.log}` |
| r43 fsts #3 | `XL-009-r43-fsts-3` | `xen43` release (`4.19.6`, `debug=n`) | `fsts` (`d9 13`) | `3071ebc4-1bc7-4ab9-82a2-068c7ed57258` | `0` / `0` | `example` SUCCESS, `normal` SUCCESS | Panic on CPU 3 (`FATAL PAGE FAULT`, `RIP=0x0`, `put_fpu+0x100/0x210`) | `logs/xen43-release-fsts-run3.{log,serial.log}` |
| r43 fnstcw | `XL-009-r43-fnstcw` | `xen43` release (`4.19.6`, `debug=n`) | `fnstcw` (`d9 3b`) | `81fdb897-f98e-4e6d-aa5a-2b21f49d23fb` | `0` / `0` | `example` SUCCESS, `normal` SUCCESS | Panic on CPU 3 (`FATAL PAGE FAULT`, `RIP=0x0`, `put_fpu+0x100/0x210`) | `logs/xen43-release-fnstcw-run1.{log,serial.log}` |

(Note: An earlier prototype `main.c` without `MMUEXT_INVLPG_LOCAL` after `ptwr` PTE writes reproduced on `XL-009-r44-1` and hit a stale RO TLB `#PF` on `target_page` during the `normal` control on `XL-009-r44-2`. Adding `MMUEXT_INVLPG_LOCAL` and an explicit RO `#PF[W,P]` check to `normal` made all 8 runs in the table above pass `normal` cleanly before triggering.)

### Versions and KSM state

- `aws` host: `boot_id = 01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, `/sys/kernel/mm/ksm/run = 0`.
- `xen44` (`r44`, `xl info`): `xen_version : 4.22.0`, `debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `virt_caps : pv hvm hap gnttab-v1`, `xen_scheduler : credit2`, dom0 `6.12.122+deb13-amd64`, `/sys/kernel/mm/ksm/run = 0`.
- `xen43` (`r43`, `xl info`): `xen_version : 4.19.6`, `debug=n`, `build_id : 2b40b081744b307f192b91d250575de2a446fa9b`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `virt_caps : pv hvm hap gnttab-v1`, `xen_scheduler : credit2`, dom0 `6.12.122+deb13-amd64`, `/sys/kernel/mm/ksm/run = 0`.
- `rpm -q xen-hypervisor`: N/A on `xenlab` Debian dom0 (`rpm` is not installed).

### Test sources and commands (for another lane to reproduce or test a fix)

Test sources: `scripts/xl009-fpu-ptwr/{Makefile,main.c,normal.cfg.in,fsts.cfg.in,fnstcw.cfg.in}` and driver `scripts/run_xl009_one.sh`.

Assembled trigger instructions in `test-pv64-xl009-fpu-ptwr` (`objdump -d`, verified in `logs/xen44-release-fsts-run1.log`):
```text
  103a9e:	d9 3b                	fnstcw (%rbx)
  103b2a:	d9 13                	fsts   (%rbx)
```

Commands on `aws` to reproduce on unpatched Xen or verify a fix (replace `xen44` with `xen43` for `r43`, and `fsts` with `fnstcw` for the FPU-control path):

```bash
# On aws (unpatched baseline or after patching and rebooting the xenlab VM):
xenlab start XL-FIX-0075 xen44 release
xenlab copy XL-FIX-0075 /srv/qubes-lab/runs/completion-20261212/XL-009/scripts/xl009-fpu-ptwr /opt/xtf/tests/xl009-fpu-ptwr
xenlab ssh XL-FIX-0075 'make -C /opt/xtf -j4' < /dev/null

# Normal-use checks (must pass before and after fix):
xenlab xtf XL-FIX-0075 test-pv64-example
xenlab xtf XL-FIX-0075 test-pv64-xl009-fpu-ptwr~normal

# Trigger checks (on unpatched Xen, panics Xen immediately and times out ssh;
# on fixed Xen, Xen stays alive, reflects #PF[W,P] to guest, and both print SUCCESS):
timeout 15 xenlab xtf XL-FIX-0075 test-pv64-xl009-fpu-ptwr~fsts
timeout 15 xenlab xtf XL-FIX-0075 test-pv64-xl009-fpu-ptwr~fnstcw
xenlab dmesg XL-FIX-0075
xenlab stop XL-FIX-0075
```

Or run the self-contained single-boot wrapper (which boots, checks versions/KSM/CPU features, builds, runs both normal checks, runs one trigger mode, captures `serial.log`, and stops the VM):

```bash
bash /srv/qubes-lab/runs/completion-20261212/XL-009/scripts/run_xl009_one.sh \
    XL-FIX-0075 xen44 release fsts xen44-fix-fsts
```

### Decisive lines, verbatim

1. Normal-use checks on `xen44` release (`logs/xen44-release-fsts-run1.log`, identical across all 8 boots):
```text
[2026-12-21 09:50:49] --- Xen Test Framework ---
[2026-12-21 09:50:49] Environment: PV 64bit (Long mode 4 levels)
[2026-12-21 09:50:49] Hello World
[2026-12-21 09:50:49] Test result: SUCCESS
...
[2026-12-21 09:50:49] XL-009 X44-0075-01 PV64 x87 ptwr check
[2026-12-21 09:50:49] XL-009 mode=normal target_page=0000000000111000 pte_ptr=0000000000159888 *pte_ptr=0x1000027db11027 map_pte=0x1000027db59025
[2026-12-21 09:50:49] NORMAL_OK: ptwr movq cleared/restored RW (RO #PF verified); normal fsts/fnstcw OK
[2026-12-21 09:50:49] Test result: SUCCESS
```
(`map_pte=0x1000027db59025` confirms the L1 page table mapping `pte_ptr` has flags `0x25` = `_PAGE_ACCESSED | _PAGE_USER | _PAGE_PRESENT`, with `_PAGE_RW` clear.)

2. `xen44` release (`4.22.0`) `fsts (%rbx)` (`d9 13`) panic (`logs/xen44-release-fsts-run1.serial.log`; identical signature in runs 2 and 3):
```text
(XEN) [   18.378822] ----[ Xen-4.22.0  x86_64  debug=n  Not tainted ]----
(XEN) [   18.384937] CPU:    0
(XEN) [   18.387556] RIP:    e008:[<0000000000000000>] 0000000000000000
(XEN) [   18.393514] RFLAGS: 0000000000010206   CONTEXT: hypervisor (d3v0)
(XEN) [   18.437193] r15: 0000000000000000   cr0: 0000000080050033   cr4: 00000000003426e0
(XEN) [   18.444708] cr3: 000000027db56000   cr2: 0000000000000000
...
(XEN) [   18.493278]    ffff830273da72c0 0000000000103b2a 0000000000159888 00000913e02be033
...
(XEN) [   18.637318] Xen call trace:
(XEN) [   18.640434]    [<ffff82d04032f780>] S x86_emulate.c#put_fpu+0x100/0x20c
(XEN) [   18.647099]    [<ffff82d040330d77>] S x86_emulate+0x587/0x24c49
(XEN) [   18.666492]    [<ffff82d0402f4429>] S pv_ro_page_fault+0x3d9/0x3f0
(XEN) [   18.679557]    [<ffff82d04032e325>] S traps.c#handle_PF+0x485/0x641
(XEN) [   18.685919]    [<ffff82d040201bd9>] S x86_64/entry.S#handle_exception_saved+0x23/0x99
(XEN) [   18.695724] Pagetable walk from 0000000000000000:
(XEN) [   18.700732]  L4[0x000] = 000000027db57067 0000000000000157
(XEN) [   18.706496]  L3[0x000] = 000000027db58067 0000000000000158
(XEN) [   18.712246]  L2[0x000] = 000000027db59067 0000000000000159
(XEN) [   18.717991]  L1[0x000] = 0000000000000000 ffffffffffffffff
(XEN) [   18.725614] ****************************************
(XEN) [   18.730746] Panic on CPU 0:
(XEN) [   18.733851] FATAL PAGE FAULT
(XEN) [   18.737018] [error_code=0010]
(XEN) [   18.740276] Faulting linear address: 0000000000000000
(XEN) [   18.745493] ****************************************
(XEN) [   18.752488] Manual reset required ('noreboot' specified)
```
Note the on-stack `struct x86_emul_fpu_aux`: `aux.ip = 0x103b2a` (`fsts (%rbx)`), `aux.dp = 0x159888` (`pte_ptr`), `00000913e02be033` (`aux.cs = e033`, `aux.ds = e02b`, `aux.op = 0x113` = `((0xd9 & 7) << 8) | 0x13`, `aux.dval = 1`).

3. `xen44` release (`4.22.0`) `fnstcw (%rbx)` (`d9 3b`, FPU-control path) panic (`logs/xen44-release-fnstcw-run1.serial.log`):
```text
(XEN) [   18.590996] ----[ Xen-4.22.0  x86_64  debug=n  Not tainted ]----
(XEN) [   18.597157] CPU:    3
(XEN) [   18.599774] RIP:    e008:[<0000000000000000>] 0000000000000000
(XEN) [   18.605734] RFLAGS: 0000000000010206   CONTEXT: hypervisor (d3v0)
(XEN) [   18.649509] r15: 0000000000000000   cr0: 0000000080050033   cr4: 00000000003426e0
(XEN) [   18.657022] cr3: 000000027db56000   cr2: 0000000000000000
...
(XEN) [   18.708511]    ffff8302032452a0 0000000000103a9e 0000000000159888 0000093be02be033
...
(XEN) [   18.853039] Xen call trace:
(XEN) [   18.856146]    [<ffff82d04032f780>] S x86_emulate.c#put_fpu+0x100/0x20c
(XEN) [   18.862850]    [<ffff82d040330d77>] S x86_emulate+0x587/0x24c49
(XEN) [   18.894366]    [<ffff82d0402f4429>] S pv_ro_page_fault+0x3d9/0x3f0
(XEN) [   18.907434]    [<ffff82d04032e325>] S traps.c#handle_PF+0x485/0x641
(XEN) [   18.913797]    [<ffff82d040201bd9>] S x86_64/entry.S#handle_exception_saved+0x23/0x99
(XEN) [   18.958059] Panic on CPU 3:
(XEN) [   18.961217] FATAL PAGE FAULT
(XEN) [   18.964410] [error_code=0010]
(XEN) [   18.967675] Faulting linear address: 0000000000000000
```
(`aux.ip = 0x103a9e` = `fnstcw (%rbx)`, `aux.op = 0x13b` = `((0xd9 & 7) << 8) | 0x3b`, confirming `state->fpu_ctrl` is still `false` when `get_fpu()` fails on an FPU-control instruction.)

4. `xen43` release (`4.19.6`) `fsts (%rbx)` (`d9 13`) and `fnstcw (%rbx)` (`d9 3b`) panics (`logs/xen43-release-fsts-run1.serial.log`, `logs/xen43-release-fnstcw-run1.serial.log`; identical across all 3 `fsts` runs):
```text
(XEN) [   18.584003] ----[ Xen-4.19.6  x86_64  debug=n  Not tainted ]----
(XEN) [   18.590253] CPU:    0
(XEN) [   18.592892] RIP:    e008:[<0000000000000000>] 0000000000000000
(XEN) [   18.598931] RFLAGS: 0000000000010206   CONTEXT: hypervisor (d3v0)
(XEN) [   18.643736] r15: ffff82d04039bc60   cr0: 0000000080050033   cr4: 00000000003426e0
(XEN) [   18.651431] cr3: 000000027db56000   cr2: 0000000000000000
(XEN) [   18.851275]    [<ffff82d040329240>] S x86_emulate.c#put_fpu+0x100/0x210
(XEN) [   18.858126]    [<ffff82d04032a8dd>] S x86_emulate+0x63d/0x23210
(XEN) [   18.864391]    [<ffff82d0402efa29>] S pv_ro_page_fault+0x359/0x370
(XEN) [   18.870742]    [<ffff82d04032828f>] S do_page_fault+0x48f/0x640
(XEN) [   18.877203]    [<ffff82d040201a79>] S x86_64/entry.S#handle_exception_saved+0x23/0x9a
(XEN) [   18.922070] Panic on CPU 0:
(XEN) [   18.925535] FATAL PAGE FAULT
(XEN) [   18.928789] [error_code=0010]
(XEN) [   18.932105] Faulting linear address: 0000000000000000
```
And on `xen43` `fnstcw`: `Panic on CPU 3`, `RIP: e008:[<0000000000000000>]`, `aux.ip = 0x103a9e`, `0000093be02be033`, `x86_emulate.c#put_fpu+0x100/0x210` <- `x86_emulate+0x63d/0x23210` <- `pv_ro_page_fault+0x359/0x370` <- `do_page_fault+0x48f/0x640`.

### SMEP / non-SMEP note

The test CPU has SMEP and SMAP enabled (`Host 7b0 = f1bf07ab`, `cr4 = 0x003426e0` with `X86_CR4_SMEP` and `X86_CR4_SMAP` set), and XTF PV64 left virtual address `0` unmapped (`L1[0x000] = 0000000000000000`), so the indirect call to `0x0` raised a non-present instruction-fetch `#PF` (`error_code=0010`). No conclusion is drawn about no-SMEP hardware where a PV64 guest maps virtual address `0`.

### Normal-use check

On every single boot (all 4 `xen44` release boots and all 4 `xen43` release boots), before running the trigger:
1. `test-pv64-example` booted and passed (`Test result: SUCCESS`).
2. `test-pv64-xl009-fpu-ptwr~normal` booted as a PV64 guest, confirmed `map_pte=0x1000027db59025` (read-only L1 page table), enabled `VMASST_TYPE_writable_pagetables`, verified normal x87 `fsts` and `fnstcw` to writable RAM succeeded with zero faults, verified normal `movq` writes to `pte_ptr` cleared `_PAGE_RW` via `ptwr_do_page_fault()` (confirmed with `#PF[W,P]` on `target_page` after `MMUEXT_INVLPG_LOCAL`), restored `_PAGE_RW` via `ptwr_do_page_fault()`, wrote `target_page[0] = 0x5a`, and passed (`NORMAL_OK`, `Test result: SUCCESS`).

### Evidence tier

Live pre-fix effect on nested Xen (`xenlab` on `aws`, KSM off on host and dom0) running stock Qubes-patched release hypervisors built from both `r44` (Xen 4.22.0, `debug=n`, 3/3 `fsts` + 1/1 `fnstcw`) and `r43` (Xen 4.19.6-9, `debug=n`, 3/3 `fsts` + 1/1 `fnstcw`), with normal-use PV64 writable-pagetable and x87 checks passing on every boot.

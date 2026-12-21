# XL-024 lab results: X44-0179-01, X44-0180-01, X44-0180-02, X44-0181-01

Summary of verdicts (pre-fix verification only; no fix written):
- `X44-0179-01` (also covering duplicate `X44-0137-01`, `xen/include/xen/mm.h:607` in `r44`, `:596` in `r43`): **reproduced 3/3** on both `xen44 debug` (restored 10-bit debug `WRAP_MASK`) and `xen43 debug` (stock upstream 10-bit debug `WRAP_MASK`, `flushtlb.c` untouched).
- `X44-0180-01` (`xen/arch/x86/include/asm/processor.h:248` in `r44`, `:277` in `r43`): **reproduced 3/3** on both `xen44 debug` and `xen43 debug` under `invpcid=0`, with a **3/3 MATCH** negative control on `xen44 debug` under default `use_invpcid=1`.
- `X44-0180-02` (`xen/arch/x86/include/asm/spec_ctrl.h:141` in `r44`, `:144` in `r43`): **reproduced 3/3** on both `xen44 release` and `xen43 release` on an Intel eIBRS host (`100%` of idle exits returned with `MSR_SPEC_CTRL=0x0` vs expected `0x3`).
- `X44-0181-01` (`xen/arch/x86/include/asm/system.h:238` in `r44`, `:245` in `r43`): **not-reproduced** in shipped release `xen-syms` (`0` of `72` `local_irq_restore()` expansions in `r44` and `0` of `73` in `r43` moved a critical-section load or store past `popfq`, across both Fedora 41 GCC 14.3.1 and Debian 13 GCC 14.2.0 builds). Confirmed latent on a standalone GCC `-O2 -S` C unit; remains a hardening note.

## Shared lab environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Nested KVM host (`aws`) | Intel(R) Xeon(R) 6975P-C (32 vCPUs; exposes `ibrs`, `ibpb`, `stibp`, `ibrs_enhanced`, `fsgsbase`, `invpcid`, `vmx`, `ept`, `vpid`), `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM `/sys/kernel/mm/ksm/run = 0` (`logs/aws-host-meta.log`) |
| Nested Xen kit (`xenlab` on `aws`) | `/srv/qubes-lab/xenlab` (`mem-merge=off`, 4 vCPUs, 8191 MiB RAM, `noreboot`, `credit2`, `virt_caps: pv hvm hap gnttab-v1`), Debian 13.8 dom0 (`Linux 6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`. `rpm -q xen-hypervisor` is N/A on Debian kit dom0. |
| `xen44` base tree (`r44`) | `RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches (`4.22.0-1`). Stock release `build_id`: `4d65352013e26a85327393fa0e6cd257e0600d1b` (`boot_id` `80779129-58f1-4744-8287-27180ffabaec`, KSM `0`). |
| `xen43` base tree (`r43`) | `RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` patches (`4.19.6-9`). |
| Shipped Qubes Fedora 41 `xen-syms` & bare-metal Qubes OS 4.3.2 (read-only) | `XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms` (`sha256` `1ff7ff89abc5bdf963fc6b2a17d37353b0d4f1348c8a9178b54bcfdaa64c4392`, Fedora 41 GCC 14.3.1-4) and `build-r43/xen/xen-syms` (`sha256` `776543ed42845caacf460ebb716b5e8d54457dae80ba893d9aa0c0df55cf5d72`). Bare-metal `perf2bm` (`boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, KSM `0`, Intel Xeon E-2386G): `xen-hypervisor-4.19.6-9.fc41.x86_64` (`build_id` `893686539984cf2275dd415f89754cb2c87dede0`, matches `r43`); `perf3bm` (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`, KSM `0`, Intel Xeon E-2386G): `xen-hypervisor-4.19.6-7.fc41.x86_64` (`RDCL_NO EIBRS`, `BTI-Thunk: JMP`, `SPEC_CTRL: IBRS+ STIBP+`); `amd1bm` (`boot_id` `84cbc385-8dba-4510-a1cb-f7243acf8a93`, KSM `0`, Ryzen 7 9700X): `xen-hypervisor-4.19.6-9.fc41.x86_64` (`logs/baremetal-versions-ksm.log`). |
| Kit differences vs Qubes OS | Nested KVM on `aws` (`mwait-idle: Please enable MWAIT in BIOS SETUP`, so Xen uses `default_idle()` / `safe_halt()` without needing `max_cstate=0`; under KVM, Xen's `hypervisor_probe()` finds neither Xen nor Hyper-V, so `tlb_clk_enabled` stays `1`, matching bare metal); Debian 13 dom0 with `xl` rather than Qubes `qubesd`/`libvirt`; Debian GCC 14.2.0 vs Fedora GCC 14.3.1 (both audited for `X44-0181-01`). |
| Cleanup | All 5 VMs started by this lane (`XL-024-r44`, `XL-024-r43`, `XL-024-0180-r44`, `XL-024-0180-r43`, `XL-024-0180-ctrl`) were stopped via `xenlab stop` and their `disk.qcow2` overlays deleted; `/tmp/xl024*` temp files on `aws` were removed (`logs/cleanup.log`). |

---

## LAB X44-0179-01: reproduced

Also covers duplicate lead `X44-0137-01` (`xen/include/xen/mm.h:607` in `r44`, `:596` in `r43`), treated as one per `R/XV-019/VERIFY.md`.

### Where it ran

- `XL-024-r44` (`xen44 debug`) and `XL-024-r43` (`xen43 debug`) via `xenlab` on `aws`.

### Versions

- `XL-024-r44` (`xen44 debug`, read-only diagnostic patch `scripts/xl024-0179-01-diag-r44.patch`, which restores the upstream 10-bit debug `WRAP_MASK 0x3ffU` in `flushtlb.c` and adds read-only counters + debug keys `K`/`k` in `page_alloc.c`):
  - `xen_version : 4.22.0`, `debug=y`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : bf8e801e2c081c5e3abc5a47f4caec66f60408e4`
  - `dom0 boot_id`: `d61eb0b7-a325-401a-9e08-053ba3a01eea`, `rpm -q xen-hypervisor`: N/A (Debian kit)
  - `xen_commandline`: `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`
- `XL-024-r43` (`xen43 debug`, read-only diagnostic patch `scripts/xl024-0179-01-diag-r43.patch`, which leaves `flushtlb.c` completely untouched because `r43` debug builds already define `WRAP_MASK (0x000003FFU)` and adds only read-only counters + debug keys `K`/`k` in `page_alloc.c`):
  - `xen_version : 4.19.6`, `debug=y`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : d4653dbbae56021e5235b20f7adc58e08dcb452d`
  - `dom0 boot_id`: `935ed430-7794-4ad9-ad32-2a2df114338f`, `rpm -q xen-hypervisor`: N/A (Debian kit)
- Bare-metal `r43` reference (`perf2bm`): `xen-hypervisor-4.19.6-9.fc41.x86_64`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`.

### KSM state

- `aws` host (`/sys/kernel/mm/ksm/run`): `0` (`xenlab` QEMU uses `mem-merge=off`)
- `XL-024-r44` dom0 (`/sys/kernel/mm/ksm/run`): `0`
- `XL-024-r43` dom0 (`/sys/kernel/mm/ksm/run`): `0`

### Commands

To reproduce (or test a fix against `accumulate_tlbflush()`):

```bash
# On aws (example for xen44; use xen43 / xen-4.19.6 / xl024-0179-01-diag-r43.patch for r43):
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab start XL-FIX-r44 xen44 debug
xenlab copy XL-FIX-r44 /srv/qubes-lab/runs/completion-20261212/XL-024/scripts/xl024-0179-01-diag-r44.patch /root/
xenlab copy XL-FIX-r44 /srv/qubes-lab/runs/completion-20261212/XL-024/scripts/xl024-memcycle /opt/xtf/tests/xl024-memcycle
xenlab copy XL-FIX-r44 /srv/qubes-lab/runs/completion-20261212/XL-024/scripts/run-0179-01.sh /root/run-0179-01.sh
xenlab ssh XL-FIX-r44 'set -e
  cd /usr/src/xen-4.22.0
  patch -p1 < /root/xl024-0179-01-diag-r44.patch
  make -C xen O=/usr/src/xen-build/debug -j4
  cp /usr/src/xen-build/debug/xen.gz /boot/xen-4.22.0~debug.gz
  make -C /opt/xtf -j4
' < /dev/null
xenlab reboot XL-FIX-r44 debug
xenlab ssh XL-FIX-r44 'sh /root/run-0179-01.sh' < /dev/null
xenlab stop XL-FIX-r44
```

`scripts/xl024-memcycle/{main.c,Makefile}` is a benign PV64 XTF fixture performing 25,000 standard post-creation balloon cycles (`XENMEM_decrease_reservation` + `XENMEM_populate_physmap` on 8 unused unmapped pages, so `MEMF_no_tlbflush == 0`) while two background dom0 `/bin/true` loops advance `tlbflush_clock` across wraps. After fixing `accumulate_tlbflush()`, `alloc_skipped_total`, `alloc_skipped_filter_nonempty`, and `alloc_skipped_stale_cpu` should all remain `0`.

### Decisive lines verbatim

From `logs/x44-0179-01-xen44-debug.log` (Xen 4.22.0 debug, 3/3 runs):

```text
=== RUN 1 ===
[2026-12-21 14:44:35] XL024-MEMCYCLE: completed 25000 benign balloon cycles
[2026-12-21 14:44:35] Test result: SUCCESS
(XEN) [  315.014061] XL024-0179-01 SUMMARY: tlb_clk_enabled=1 tlbflush_clock=772 wrap_pages_skipped=844 alloc_skipped_total=844 alloc_skipped_filter_nonempty=844 alloc_skipped_stale_cpu=0 normal_flushes=198925

=== RUN 2 ===
[2026-12-21 14:44:38] XL024-MEMCYCLE: completed 25000 benign balloon cycles
[2026-12-21 14:44:38] Test result: SUCCESS
(XEN) [  318.084682] XL024-0179-01 SUMMARY: tlb_clk_enabled=1 tlbflush_clock=941 wrap_pages_skipped=878 alloc_skipped_total=878 alloc_skipped_filter_nonempty=878 alloc_skipped_stale_cpu=0 normal_flushes=198923

=== RUN 3 ===
[2026-12-21 14:44:41] XL024-MEMCYCLE: completed 25000 benign balloon cycles
[2026-12-21 14:44:41] Test result: SUCCESS
(XEN) [  318.966476] XL024-0179-01: SKIPPED FLUSH cpu=1 dom=98 order=0 clk_now=0 pg_ts=1023 fmask=f stale_mask=b cpu_stamps=[1021,1019,0,1023]
(XEN) [  321.148442] XL024-0179-01 SUMMARY: tlb_clk_enabled=1 tlbflush_clock=675 wrap_pages_skipped=917 alloc_skipped_total=917 alloc_skipped_filter_nonempty=917 alloc_skipped_stale_cpu=1 normal_flushes=198945
```

From `logs/x44-0179-01-xen43-debug.log` (Xen 4.19.6 debug, stock `flushtlb.c` untouched, 3/3 runs):

```text
=== RUN 1 ===
(XEN) [  155.253402] XL024-0179-01: SKIPPED FLUSH cpu=0 dom=11 order=0 clk_now=0 pg_ts=1021 fmask=f stale_mask=4 cpu_stamps=[1022,0,1021,0]
(XEN) [  155.318881] XL024-0179-01: SKIPPED FLUSH cpu=3 dom=11 order=0 clk_now=0 pg_ts=1022 fmask=f stale_mask=4 cpu_stamps=[0,0,1022,1023]
(XEN) [  157.427444] XL024-0179-01 SUMMARY: tlb_clk_enabled=1 tlbflush_clock=478 wrap_pages_skipped=906 alloc_skipped_total=906 alloc_skipped_filter_nonempty=906 alloc_skipped_stale_cpu=2 normal_flushes=198918

=== RUN 2 ===
(XEN) [  158.300626] XL024-0179-01: SKIPPED FLUSH cpu=3 dom=12 order=0 clk_now=0 pg_ts=1023 fmask=f stale_mask=b cpu_stamps=[1023,1021,0,1018]
(XEN) [  160.497584] XL024-0179-01 SUMMARY: tlb_clk_enabled=1 tlbflush_clock=208 wrap_pages_skipped=843 alloc_skipped_total=843 alloc_skipped_filter_nonempty=843 alloc_skipped_stale_cpu=1 normal_flushes=198929

=== RUN 3 ===
(XEN) [  161.174705] XL024-0179-01: SKIPPED FLUSH cpu=0 dom=13 order=0 clk_now=0 pg_ts=1023 fmask=f stale_mask=f cpu_stamps=[1020,1021,1023,1022]
(XEN) [  163.592482] XL024-0179-01 SUMMARY: tlb_clk_enabled=1 tlbflush_clock=375 wrap_pages_skipped=909 alloc_skipped_total=909 alloc_skipped_filter_nonempty=909 alloc_skipped_stale_cpu=1 normal_flushes=198926
```

In every logged `SKIPPED FLUSH` event, `pg_ts` was non-zero (`1021..1023`), `clk_now` was `0`, `tlbflush_filter()` returned `fmask=f` (all 4 online CPUs), `stale_mask` confirmed live online CPUs whose `per_cpu(tlbflush_time, cpu)` was strictly in `1..pg_ts` (including `stale_mask=f cpu_stamps=[1020,1021,1023,1022]` on `xen43` Run 3 where none of the 4 CPUs had flushed since the free), yet `accumulate_tlbflush()` evaluated `pg_ts <= 0` as false and `alloc_heap_pages()` skipped `filtered_flush_tlb_mask()`.

### Normal-use check

- On both `xen44` and `xen43`, outside the wrap window (`tlbflush_clock != 0`), `alloc_heap_pages()` executed `filtered_flush_tlb_mask()` normally (`normal_flushes=198925/198923/198945` on `xen44`; `198918/198929/198926` on `xen43`).
- Stock XTF `test-pv64-example` (`SUCCESS`) and `test-hvm64-example` (`SUCCESS`) passed on both `xen44` and `xen43` (`logs/x44-0179-01-xen44-debug.log`, `logs/x44-0179-01-xen43-debug.log`).

### Evidence tier

Live nested-Xen diagnostic counter observation with 10-bit debug `tlbflush_clock` wrap period (stock in `r43` debug; restored in `r44` debug) and benign PV64 ballooning (`xl024-memcycle`), no guest exploit.

---

## LAB X44-0180-01: reproduced

### Where it ran

- `XL-024-0180-r44` (`xen44 debug`, `XEN_ARGS="invpcid=0"`), `XL-024-0180-r43` (`xen43 debug`, `XEN_ARGS="invpcid=0"`), and negative control `XL-024-0180-ctrl` (`xen44 debug`, default `use_invpcid=1`) via `xenlab` on `aws`.

### Versions

- `XL-024-0180-r44` (`xen44 debug`, `scripts/xl024-0180-01-diag-r44.patch`):
  - `xen_version : 4.22.0`, `debug=y`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : f51bf4585d94308fe6423c487685649de915e610`
  - `dom0 boot_id`: `5d0b1903-9355-47a6-946a-f79e5f4f3dad`, `rpm -q xen-hypervisor`: N/A (Debian kit)
  - `xen_commandline`: `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 invpcid=0`
- `XL-024-0180-r43` (`xen43 debug`, `scripts/xl024-0180-01-diag-r43.patch`):
  - `xen_version : 4.19.6`, `debug=y`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : b5137d8d60f7beb49382e08c39ad9735031f04e7`
  - `dom0 boot_id`: `6bdcf19d-2947-4966-9f45-f05d216ce85b`, `rpm -q xen-hypervisor`: N/A (Debian kit)
  - `xen_commandline`: same as above with `invpcid=0`
- `XL-024-0180-ctrl` (`xen44 debug`, `scripts/xl024-0180-01-diag-r44.patch`, default command line without `invpcid=0`):
  - `xen_version : 4.22.0`, `debug=y`, `build_id : 5943bd311be06676267c343744fcdb79661f6784`, `dom0 boot_id`: `d875b827-d1df-44ff-870c-1d5b66b01797`

### KSM state

- `aws` host (`/sys/kernel/mm/ksm/run`): `0` (`xenlab` QEMU uses `mem-merge=off`)
- `XL-024-0180-r44`, `XL-024-0180-r43`, and `XL-024-0180-ctrl` dom0 (`/sys/kernel/mm/ksm/run`): `0`

### Commands

```bash
# On aws (example for xen44; use xen43 / xen-4.19.6 / xl024-0180-01-diag-r43.patch for r43):
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
XEN_ARGS="invpcid=0" xenlab start XL-FIX-0180-r44 xen44 debug
xenlab copy XL-FIX-0180-r44 /srv/qubes-lab/runs/completion-20261212/XL-024/scripts/xl024-0180-01-diag-r44.patch /root/
xenlab copy XL-FIX-0180-r44 /srv/qubes-lab/runs/completion-20261212/XL-024/scripts/xl024-memcycle /opt/xtf/tests/xl024-memcycle
xenlab copy XL-FIX-0180-r44 /srv/qubes-lab/runs/completion-20261212/XL-024/scripts/run-0180-01.sh /root/run-0180-01.sh
xenlab ssh XL-FIX-0180-r44 'set -e
  cd /usr/src/xen-4.22.0
  patch -p1 < /root/xl024-0180-01-diag-r44.patch
  make -C xen O=/usr/src/xen-build/debug -j4
  cp /usr/src/xen-build/debug/xen.gz /boot/xen-4.22.0~debug.gz
  make -C /opt/xtf -j4
' < /dev/null
xenlab reboot XL-FIX-0180-r44 debug
xenlab ssh XL-FIX-0180-r44 'sh /root/run-0180-01.sh' < /dev/null
xenlab stop XL-FIX-0180-r44
```

`scripts/xl024-0180-01-diag-{r44,r43}.patch` leaves `write_cr4()`'s three CR4/shadow operations and `do_tlb_flush()`'s `write_cr4()` logic intact, inserts an IRQ-enabled spin hook between `mov %[val], %%cr4` and `info->cr4 = val` only when `emul-priv-op.c` (`write_cr` case 4) transitions `FSGSBASE` from `0` to `1` with IRQs enabled, waits for a real hardware `INVALIDATE_TLB_VECTOR` (`do_tlb_flush()`) IPI generated by background `xl024-memcycle` allocations, compares `info->cr4` against hardware `mov %%cr4, %0` immediately after `write_cr4()` returns, logs `DESYNC` or `MATCH`, and immediately restores hardware `%cr4` so no Ring-0 `#UD` panic occurs. The guest triggering CR4 emulation is the unmodified upstream XTF test `test-pv64-pv-fsgsbase`. After a fix (disabling interrupts around `write_cr4()` or masking IRQs in the CR4 update), `desyncs` should drop to `0` (`MATCH` 3/3) under `invpcid=0` (and `irq_on=0` or `ipi_hit=0` if IRQs are masked across the CR4 update).

### Decisive lines verbatim

From `logs/x44-0180-01-xen44-debug-invpcid0.log` (`xen44 debug`, `invpcid=0`, 3/3 runs; also triggered on PV dom0 secondary-CPU boot at `t=4.401s`, `4.425s`):

```text
(XEN) [    4.401336] XL024-0180-01: DESYNC dom=0 cpu=1 irq_on=1 use_invpcid=0 xpti=0 pcid=0 old_cr4=0x3426e0 new_cr4=0x3526e0 ipi_hit=1 ipi_in_irq=1 ipi_invpcid=0 ipi_cr4=0x3426e0 info_cr4=0x3526e0(FSGSBASE=1) hw_cr4=0x3426e0(FSGSBASE=0) repaired=1
(XEN) [    4.425815] XL024-0180-01: DESYNC dom=0 cpu=2 irq_on=1 use_invpcid=0 xpti=0 pcid=0 old_cr4=0x3426e0 new_cr4=0x3526e0 ipi_hit=1 ipi_in_irq=1 ipi_invpcid=0 ipi_cr4=0x3426e0 info_cr4=0x3526e0(FSGSBASE=1) hw_cr4=0x3426e0(FSGSBASE=0) repaired=1

=== RUN 1 ===
[2026-12-21 14:51:35] Test result: SUCCESS
(XEN) [   21.433124] XL024-0180-01: DESYNC dom=2 cpu=2 irq_on=1 use_invpcid=0 xpti=0 pcid=0 old_cr4=0x3426e0 new_cr4=0x3526e0 ipi_hit=1 ipi_in_irq=1 ipi_invpcid=0 ipi_cr4=0x3426e0 info_cr4=0x3526e0(FSGSBASE=1) hw_cr4=0x3426e0(FSGSBASE=0) repaired=1
(XEN) [   21.712144] XL024-0180-01 SUMMARY: use_invpcid=0 transitions=1 ipi_hits=1 desyncs=1 matches=0

=== RUN 2 ===
[2026-12-21 14:51:36] Test result: SUCCESS
(XEN) [   22.373881] XL024-0180-01: DESYNC dom=4 cpu=3 irq_on=1 use_invpcid=0 xpti=0 pcid=0 old_cr4=0x3426e0 new_cr4=0x3526e0 ipi_hit=1 ipi_in_irq=1 ipi_invpcid=0 ipi_cr4=0x3426e0 info_cr4=0x3526e0(FSGSBASE=1) hw_cr4=0x3426e0(FSGSBASE=0) repaired=1
(XEN) [   22.571507] XL024-0180-01 SUMMARY: use_invpcid=0 transitions=1 ipi_hits=1 desyncs=1 matches=0

=== RUN 3 ===
[2026-12-21 14:51:37] Test result: SUCCESS
(XEN) [   23.227088] XL024-0180-01: DESYNC dom=6 cpu=2 irq_on=1 use_invpcid=0 xpti=0 pcid=0 old_cr4=0x3426e0 new_cr4=0x3526e0 ipi_hit=1 ipi_in_irq=1 ipi_invpcid=0 ipi_cr4=0x3426e0 info_cr4=0x3526e0(FSGSBASE=1) hw_cr4=0x3426e0(FSGSBASE=0) repaired=1
(XEN) [   23.425720] XL024-0180-01 SUMMARY: use_invpcid=0 transitions=1 ipi_hits=1 desyncs=1 matches=0
```

From `logs/x44-0180-01-xen43-debug-invpcid0.log` (`xen43 debug`, `invpcid=0`, 3/3 runs):

```text
=== RUN 1 ===
(XEN) [   21.197858] XL024-0180-01: DESYNC dom=2 cpu=2 irq_on=1 use_invpcid=0 xpti=0 pcid=0 old_cr4=0x3426e0 new_cr4=0x3526e0 ipi_hit=1 ipi_in_irq=1 ipi_invpcid=0 ipi_cr4=0x3426e0 info_cr4=0x3526e0(FSGSBASE=1) hw_cr4=0x3426e0(FSGSBASE=0) repaired=1
(XEN) [   21.606230] XL024-0180-01 SUMMARY: use_invpcid=0 transitions=1 ipi_hits=1 desyncs=1 matches=0

=== RUN 2 ===
(XEN) [   22.282993] XL024-0180-01: DESYNC dom=4 cpu=3 irq_on=1 use_invpcid=0 xpti=0 pcid=0 old_cr4=0x3426e0 new_cr4=0x3526e0 ipi_hit=1 ipi_in_irq=1 ipi_invpcid=0 ipi_cr4=0x3426e0 info_cr4=0x3526e0(FSGSBASE=1) hw_cr4=0x3426e0(FSGSBASE=0) repaired=1
(XEN) [   22.560617] XL024-0180-01 SUMMARY: use_invpcid=0 transitions=1 ipi_hits=1 desyncs=1 matches=0

=== RUN 3 ===
(XEN) [   23.232832] XL024-0180-01: DESYNC dom=6 cpu=0 irq_on=1 use_invpcid=0 xpti=0 pcid=0 old_cr4=0x3426e0 new_cr4=0x3526e0 ipi_hit=1 ipi_in_irq=1 ipi_invpcid=0 ipi_cr4=0x3426e0 info_cr4=0x3526e0(FSGSBASE=1) hw_cr4=0x3426e0(FSGSBASE=0) repaired=1
(XEN) [   23.480520] XL024-0180-01 SUMMARY: use_invpcid=0 transitions=1 ipi_hits=1 desyncs=1 matches=0
```

Negative control from `logs/x44-0180-01-xen44-debug-ctrl-invpcid1.log` (`xen44 debug`, default `use_invpcid=1`, 3/3 runs):

```text
(XEN) [   15.137654] XL024-0180-01: MATCH dom=2 cpu=3 irq_on=1 use_invpcid=1 xpti=0 pcid=0 old_cr4=0x3426e0 new_cr4=0x3526e0 ipi_hit=1 ipi_in_irq=1 ipi_invpcid=1 ipi_cr4=0x3426e0 info_cr4=0x3526e0(FSGSBASE=1) hw_cr4=0x3526e0(FSGSBASE=1) repaired=0
(XEN) [   16.197349] XL024-0180-01: MATCH dom=4 cpu=1 irq_on=1 use_invpcid=1 xpti=0 pcid=0 old_cr4=0x3426e0 new_cr4=0x3526e0 ipi_hit=1 ipi_in_irq=1 ipi_invpcid=1 ipi_cr4=0x3426e0 info_cr4=0x3526e0(FSGSBASE=1) hw_cr4=0x3526e0(FSGSBASE=1) repaired=0
(XEN) [   17.035659] XL024-0180-01: MATCH dom=6 cpu=1 irq_on=1 use_invpcid=1 xpti=0 pcid=0 old_cr4=0x3426e0 new_cr4=0x3526e0 ipi_hit=1 ipi_in_irq=1 ipi_invpcid=1 ipi_cr4=0x3426e0 info_cr4=0x3526e0(FSGSBASE=1) hw_cr4=0x3526e0(FSGSBASE=1) repaired=0
```

### Normal-use check

- Negative control (`use_invpcid=1`): the identical real `INVALIDATE_TLB_VECTOR` IPI landed in the identical window (`ipi_hit=1 ipi_in_irq=1 ipi_invpcid=1`) on 3/3 runs and produced `MATCH` (`desyncs=0`), confirming `!use_invpcid` is required.
- Stock XTF `test-pv64-example`, `test-hvm64-example`, and `test-pv64-pv-fsgsbase` all reported `SUCCESS` on all three VMs (`XL-024-0180-r44`, `XL-024-0180-r43`, `XL-024-0180-ctrl`).

### Evidence tier

Live nested-Xen lab-assisted race-window observation: unmodified upstream `test-pv64-pv-fsgsbase` + real hardware `INVALIDATE_TLB_VECTOR` (`do_tlb_flush()`) IPI with a hypervisor-side diagnostic wait between `mov %[val], %%cr4` and `info->cr4 = val` and immediate `%cr4` self-repair after logging the hardware mismatch (no guest DoS loop or release-build Ring-0 `#UD` panic attempted).

---

## LAB X44-0180-02: reproduced

### Where it ran

- `XL-024-r44` (`xen44 release`) and `XL-024-r43` (`xen43 release`) via `xenlab` on `aws` (Intel Xeon 6975P-C exposing `RDCL_NO`, `EIBRS`, `IBRS`, `STIBP`).

### Versions

- `XL-024-r44` (`xen44 release`, read-only diagnostic patch `scripts/xl024-0180-02-diag-r44.patch`):
  - `xen_version : 4.22.0`, `debug=n`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : 96bc5a5facd7ac033a507c26e0f90c89ac2041a1`
  - `dom0 boot_id`: `5f039dff-34af-4860-a0dd-aab1ade3a77f`, `rpm -q xen-hypervisor`: N/A (Debian kit)
  - `xen_commandline`: `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`
- `XL-024-r43` (`xen43 release`, read-only diagnostic patch `scripts/xl024-0180-02-diag-r43.patch`):
  - `xen_version : 4.19.6`, `debug=n`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : 5a17cb00e9cd350ce8a5911cf3bd1483a6313e42`
  - `dom0 boot_id`: `4381aafa-c279-49d3-807e-3605af0e63b2`, `rpm -q xen-hypervisor`: N/A (Debian kit)
- Bare-metal Intel eIBRS reference (`perf3bm` / `perf2bm`): Intel Xeon E-2386G with `xen-hypervisor-4.19.6-7` / `-9.fc41.x86_64`, `RDCL_NO EIBRS`, `BTI-Thunk: JMP`, `SPEC_CTRL: IBRS+ STIBP+`, `smt=off` (`logs/baremetal-versions-ksm.log`).

### KSM state

- `aws` host (`/sys/kernel/mm/ksm/run`): `0` (`xenlab` QEMU uses `mem-merge=off`)
- `XL-024-r44` dom0 (`/sys/kernel/mm/ksm/run`): `0`
- `XL-024-r43` dom0 (`/sys/kernel/mm/ksm/run`): `0`

### Commands

```bash
# On aws (example for xen44; use xen43 / xen-4.19.6 / xl024-0180-02-diag-r43.patch for r43):
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab start XL-FIX-0180-02-r44 xen44 release
xenlab copy XL-FIX-0180-02-r44 /srv/qubes-lab/runs/completion-20261212/XL-024/scripts/xl024-0180-02-diag-r44.patch /root/
xenlab copy XL-FIX-0180-02-r44 /srv/qubes-lab/runs/completion-20261212/XL-024/scripts/run-0180-02.sh /root/run-0180-02.sh
xenlab ssh XL-FIX-0180-02-r44 'set -e
  cd /usr/src/xen-4.22.0
  patch -p1 < /root/xl024-0180-02-diag-r44.patch
  make -C xen O=/usr/src/xen-build/release -j4
  cp /usr/src/xen-build/release/xen.gz /boot/xen-4.22.0.gz
' < /dev/null
xenlab reboot XL-FIX-0180-02-r44 release
xenlab ssh XL-FIX-0180-02-r44 'sh /root/run-0180-02.sh' < /dev/null
xenlab stop XL-FIX-0180-02-r44
```

On bare-metal Intel eIBRS hardware where MWAIT is enabled, boot with `max_cstate=0` to force the `safe_halt()` path (on `xenlab`, KVM does not expose MWAIT so `mwait-idle` already falls back to `domain.c#default_idle`). After fixing `__spec_ctrl_enter_idle()` so `SCF_use_shadow` is not set when `X86_FEATURE_SC_MSR_IDLE` is clear, `exit_zero`, `exit_mismatch`, and `softirq_zero` should all remain `0` while `exit_match == exit_total`.

### Decisive lines verbatim

From `logs/x44-0180-02-xen44-default.log` (`xen44 release`, 3/3 runs):

```text
(XEN) [000000034f000981] Speculative mitigation facilities:
(XEN) [000000034fb498cf]   Hardware hints: RDCL_NO EIBRS SKIP_L1DFL MDS_NO SBDR_SSDP_NO FBSDP_NO PSDP_NO PBRSB_NO GDS_NO
(XEN) [00000003511daefd]   Hardware features: IBPB IBRS STIBP SSBD L1D_FLUSH MD_CLEAR
(XEN) [0000000353b05e2d]   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD-, Other: IBPB-ctxt BRANCH_HARDEN
(XEN) [    1.485672] mwait-idle: Please enable MWAIT in BIOS SETUP

=== RUN 1 ===
(XEN) [   60.417964] XL024-0180-02: idle_exit cpu=1 msr=0x0 expected=0x3 scf=0x6 sc_msr_idle=0 eibrs=1
(XEN) [   60.452663] XL024-0180-02: pre_softirq cpu=1 msr=0x0 expected=0x3 scf=0x6
(XEN) [   61.505031] XL024-0180-02 SUMMARY: cpu=0 non_idle_msr=0x3 xen_spec_ctrl=0x3 default_xen_spec_ctrl=0x3 default_scf=0x6 scf=0x6 ibrsb=1 eibrs=1 sc_msr_idle=0 pm_idle=domain.c#default_idle
(XEN) [   61.521247] XL024-0180-02 COUNTERS: exit_total=307 exit_zero=307 exit_mismatch=307 exit_match=0 softirq_total=307 softirq_zero=305 softirq_match=2

=== RUN 2 ===
(XEN) [   62.839057] XL024-0180-02 SUMMARY: cpu=1 non_idle_msr=0x3 xen_spec_ctrl=0x3 default_xen_spec_ctrl=0x3 default_scf=0x6 scf=0x6 ibrsb=1 eibrs=1 sc_msr_idle=0 pm_idle=domain.c#default_idle
(XEN) [   62.855456] XL024-0180-02 COUNTERS: exit_total=326 exit_zero=326 exit_mismatch=326 exit_match=0 softirq_total=326 softirq_zero=321 softirq_match=5

=== RUN 3 ===
(XEN) [   64.172797] XL024-0180-02 SUMMARY: cpu=0 non_idle_msr=0x3 xen_spec_ctrl=0x3 default_xen_spec_ctrl=0x3 default_scf=0x6 scf=0x6 ibrsb=1 eibrs=1 sc_msr_idle=0 pm_idle=domain.c#default_idle
(XEN) [   64.189021] XL024-0180-02 COUNTERS: exit_total=352 exit_zero=352 exit_mismatch=352 exit_match=0 softirq_total=352 softirq_zero=351 softirq_match=1
```

From `logs/x44-0180-02-xen43-default.log` (`xen43 release`, 3/3 runs):

```text
=== RUN 1 ===
(XEN) [   13.791580] XL024-0180-02: idle_exit cpu=0 msr=0x0 expected=0x3 scf=0x6 sc_msr_idle=0 eibrs=1
(XEN) [   13.821435] XL024-0180-02: pre_softirq cpu=0 msr=0x0 expected=0x3 scf=0x6
(XEN) [   14.886082] XL024-0180-02 SUMMARY: cpu=1 non_idle_msr=0x3 xen_spec_ctrl=0x3 default_xen_spec_ctrl=0x3 default_scf=0x6 scf=0x6 ibrsb=1 eibrs=1 sc_msr_idle=0 pm_idle=domain.c#default_idle
(XEN) [   14.902380] XL024-0180-02 COUNTERS: exit_total=369 exit_zero=369 exit_mismatch=369 exit_match=0 softirq_total=369 softirq_zero=367 softirq_match=2

=== RUN 2 ===
(XEN) [   16.228165] XL024-0180-02 SUMMARY: cpu=1 non_idle_msr=0x3 xen_spec_ctrl=0x3 default_xen_spec_ctrl=0x3 default_scf=0x6 scf=0x6 ibrsb=1 eibrs=1 sc_msr_idle=0 pm_idle=domain.c#default_idle
(XEN) [   16.246228] XL024-0180-02 COUNTERS: exit_total=843 exit_zero=843 exit_mismatch=843 exit_match=0 softirq_total=843 softirq_zero=841 softirq_match=2

=== RUN 3 ===
(XEN) [   17.569529] XL024-0180-02 SUMMARY: cpu=3 non_idle_msr=0x3 xen_spec_ctrl=0x3 default_xen_spec_ctrl=0x3 default_scf=0x6 scf=0x6 ibrsb=1 eibrs=1 sc_msr_idle=0 pm_idle=domain.c#default_idle
(XEN) [   17.586770] XL024-0180-02 COUNTERS: exit_total=558 exit_zero=558 exit_mismatch=558 exit_match=0 softirq_total=558 softirq_zero=553 softirq_match=5
```

100% of `spec_ctrl_exit_idle()` exits (`985/985` on `xen44`, `1770/1770` on `xen43`) left `MSR_SPEC_CTRL = 0x0` instead of `0x3` (`IBRS | STIBP`), and `977/985` (`xen44`) and `1761/1770` (`xen43`) still had `MSR_SPEC_CTRL = 0x0` upon entering `do_softirq()`.

### Normal-use check

- In normal non-idle Xen context (read inside keyhandler `'J'`), hardware `MSR_SPEC_CTRL` matched `info->xen_spec_ctrl` (`non_idle_msr=0x3 xen_spec_ctrl=0x3`) on every run of both `xen44` and `xen43`, confirming the MSR is properly maintained outside the idle path and cleared specifically on idle wake.
- Stock XTF `test-pv64-example` (`SUCCESS`) and `test-hvm64-example` (`SUCCESS`) passed on both `xen44` and `xen43`.

### Evidence tier

Live nested-Xen release-build read-only diagnostic MSR observation (no guest code, no transient-execution test, no hypervisor behavior modified).

---

## LAB X44-0181-01: not-reproduced

### Where it ran

- Exhaustive binary code-generation audit of all four release `xen-syms` binaries:
  - Shipped Qubes Fedora 41 GCC 14.3.1-4 builds on `aws` (`XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms` and `build-r43/xen/xen-syms`).
  - `xenlab` Debian 13 GCC 14.2.0 builds inside `XL-024-r44` (`/usr/lib/debug/xen-syms-4.22.0`) and `XL-024-r43` (`/usr/lib/debug/xen-syms-4.19.6`).
- Standalone GCC `-O2 -S` compiler-barrier check on `aws2` (`gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`, `scripts/test_irq_restore_barrier.c`).

### Versions

- Shipped Fedora 41 `build-r44/xen/xen-syms`: `sha256 1ff7ff89abc5bdf963fc6b2a17d37353b0d4f1348c8a9178b54bcfdaa64c4392`, `gcc 14.3.1-4.fc41`, `binutils 2.43.1-14`.
- Shipped Fedora 41 `build-r43/xen/xen-syms`: `sha256 776543ed42845caacf460ebb716b5e8d54457dae80ba893d9aa0c0df55cf5d72`, `gcc 14.3.1-4.fc41`, `binutils 2.43.1-14`.
- `xenlab` Debian 13 `xen-syms-4.22.0` (`XL-024-r44`, `build_id 4d65352013e26a85327393fa0e6cd257e0600d1b`) and `xen-syms-4.19.6` (`XL-024-r43`), `gcc (Debian 14.2.0-19) 14.2.0`.

### KSM state

- `aws` host: `0`; `XL-024-r44` and `XL-024-r43` dom0: `0` (static binary disassembly; unaffected by KSM).

### Commands

```bash
# Exhaustive audit of every popf/popfq and local_irq_restore() expansion across xen-syms:
python3 /srv/qubes-lab/runs/completion-20261212/XL-024/scripts/audit_irq_restore.py \
  /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms r44-fedora41-gcc14.3.1
python3 /srv/qubes-lab/runs/completion-20261212/XL-024/scripts/audit_irq_restore.py \
  /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-r43/xen/xen-syms r43-fedora41-gcc14.3.1
python3 /srv/qubes-lab/runs/completion-20261212/XL-024/scripts/dump_irq_restore_sites.py

# Standalone compiler-barrier check on Xen's local_irq_restore() macro without "memory":
gcc -O2 -S -o - /srv/qubes-lab/runs/completion-20261212/XL-024/scripts/test_irq_restore_barrier.c
```

### Decisive lines verbatim

From `logs/x44-0181-01-r44-fedora-audit.txt` and `logs/x44-0181-01-r43-fedora-audit.txt` (identical site counts in `logs/x44-0181-01-r44-debian-audit.txt` and `logs/x44-0181-01-r43-debian-audit.txt`):

```text
=== Auditing r44-fedora41-gcc14.3.1: /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms ===
Total functions disassembled: 5235
Total popf/popfq instructions in binary: 300
Total local_irq_restore() sites found: 72
  pattern  225: and ; pop ; or ; popf
  pattern   72: local_irq_restore
  pattern    1: jmp ; pushf ; andb ; popf
  pattern    1: mov ; mov ; push ; popf
  pattern    1: lea ; mov ; push ; popf
Sites with non-stack mem ops after popfq (before branch/call/ret): 7
Sites with non-stack mem DWARF line inversion after popfq: 1

=== Auditing r43-fedora41-gcc14.3.1: /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-r43/xen/xen-syms ===
Total functions disassembled: 4996
Total popf/popfq instructions in binary: 295
Total local_irq_restore() sites found: 73
  pattern  219: and ; pop ; or ; popf
  pattern   73: local_irq_restore
  pattern    1: jmp ; pushf ; andb ; popf
  pattern    1: mov ; mov ; push ; popf
  pattern    1: lea ; call ; push ; popf
Sites with non-stack mem ops after popfq (before branch/call/ret): 6
Sites with non-stack mem DWARF line inversion after popfq: 1
```

Manual inspection of all `72` sites in `r44` (`logs/x44-0181-01-r44-all-sites.txt`) and all `73` sites in `r43` (`logs/x44-0181-01-r43-all-sites.txt`), plus all `228`/`222` other `popf` instructions (`223` in `x86_emulate.c`, `2` in `fpu.c`, `1` each in `entry.S`, `boot/x86_64.S`, `efi/efi-boot.h`), confirmed **0** critical-section loads or stores moved past `popfq`:
- The single automated DWARF line-inversion flag in `evtchn_close` (`rwlock.h:261` -> `rwlock.h:175`) is not a reordering: `rwlock.h:175` is the next `write_lock()` call occurring after `write_unlock_irqrestore()` in source.
- The other post-`popfq` memory accesses (`csched2_sys_cntl`, `_ehci_dbgp_poll`, `init_percpu_time`, `timer_irq_works`, `enter_state_helper.cold`) all correspond to C statements written after `local_irq_restore()` in source.
- All lock-free guest-reachable critical sections (`call_rcu`, `vmx_load_vmcs`, `dpci_softirq`, `hvm_do_IRQ_dpci`, `map_domain_page`, `unmap_domain_page`, `switch_cr3_cr4`, `flush_area_local`, `handle_PF`/`do_page_fault`, `reprogram_hpet_evt_channel`, `resource_access`, `_rspin_unlock_irqrestore`) emitted every critical-section load and store before `pushf; andq; or; popf`.

Standalone GCC `-O2 -S` check (`logs/x44-0181-01-gcc-repro.log`) confirms the missing `"memory"` clobber is a real latent compiler-barrier omission (`b = shared_var` after `local_irq_restore_xen(flags)` was eliminated and folded into `addl $1, %eax`):

```text
	movl	shared_var(%rip), %eax
	andl	$512, %edx
	movl	$1, shared_var(%rip)
#APP
	pushfq
	andq $-513, (%rsp)
	orq  %rdx, (%rsp)
	popfq
#NO_APP
	addl	$1, %eax
	ret
```

As `R/XV-019/VERIFY.md` noted, because no expansion in the shipped `r44` or `r43` release `xen-syms` actually reorders a critical-section load or store across `popfq`, the defect stays latent in current builds and adding `"memory"` is a hardening note.

### Normal-use check

- All `300` `popf/popfq` instructions in `r44` and `295` in `r43` were accounted for, and every `local_irq_restore()` expansion (`72` in `r44`, `73` in `r43`) was verified directly from `objdump -d -l --no-show-raw-insn` against the C source in `/srv/lanes/xenwave/trees/{r44,r43}`.

### Evidence tier

Exhaustive static disassembly (`objdump -d -l`) of shipped Fedora 41 GCC 14.3.1 and `xenlab` Debian 13 GCC 14.2.0 release `xen-syms` binaries, plus a standalone GCC `-O2 -S` compiler-barrier check.

# XL-059 lab results: V-001B-04

## Overview

- `V-001B-04` (`xen/common/event_2l.c:36-37` in `evtchn_2l_set_pending()` and `:63-64` in `evtchn_2l_unmask()`, identical in `r44` and `r43`): **reproduced** 3/3 on stock unmodified `xen44` (`r44`, Xen 4.22.0-1 release) and 3/3 on stock unmodified `xen43` (`r43`, Xen 4.19.6-9 release), across HVM64, PVH64, PVH32 (32-bit `shared_info`), and PV64->HVM64 domain-type variations, plus a secondary read-only diagnostic branch trace on both trees proving that `guest_test_and_set_bit()` returns `1` on Domain B's unregistered vCPU 32 for selector words mutated by Domain A and suppresses `vcpu_mark_events_pending(v)`.
- All normal-use controls passed on every run (`test-hvm64-xl059-ctrl`, `test-pv64-xl059-ctrl`, `test-hvm64-example`, `test-pv64-example`): a 33-vCPU domain that registers `vcpu_info` for vCPU 32 via `VCPUOP_register_vcpu_info` is unaffected by prior `dummy_vcpu_info` mutations and receives 2/2 vLAPIC upcall vector interrupts on vCPU 32 (one via `evtchn_2l_set_pending()` on word 0, one via `evtchn_2l_unmask()` on word 2).
- No fix code was written, nothing was queued in `JUDGE-QUEUE`, and both `xenlab` VMs started by this lane (`XL-059-r44` and `XL-059-r43`) were stopped and their overlays deleted.

## Shared lab environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Nested KVM lab host (`aws`) | `hostname=xenlab`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, KSM `/sys/kernel/mm/ksm/run = 0` (`logs/00-host-and-capacity.log`) |
| Agent host (`aws2`, script authoring only; no test ran here) | `hostname=qubes-lab-aws2`, `boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636`, KSM `/sys/kernel/mm/ksm/run = 1` |
| Shared `xenlab` kit | `/srv/qubes-lab/xenlab` (`mem_merge=off`, 4 vCPUs, 8191 MiB RAM, `noreboot`, no IOMMU), Debian 13.8 PV64 dom0 (`Linux 6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65` (`rpm -q xen-hypervisor` is N/A on Debian kit dom0) |
| `XL-059-r44` (`xen44` release) | Image `xen44` (`sha512` `78fc8a0fd36dd1ab...bab0e159f3`, `logs/01-xenlab-r44-info.txt`), built from `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches). Stock release `Xen 4.22.0` `build_id=1732212c769a56f201d9028c8c9b09debda9d5bd` (Run 1 `dom0_boot_id=3c0480fc-5ab1-4b0a-9986-9937574c82ce`, Run 2 `d85bd060-11e1-409f-9d86-b979b86cb850`, Run 3 `8e8dd83a-8910-4b78-b80c-38912fbc592b`, PV64->HVM64 `f711072c-a05e-444c-8254-8f82e7f33f90`, PVH64 `0b306d8e-448d-4605-aaae-34228c34ec90`, PVH32 `7a8fd1a0-6463-412b-b831-211af3372952`; KSM `0` in all boots). Secondary read-only diagnostic trace build `build_id=7363e774e54f2c52a497a67f86ab04fa554ad35e` (`dom0_boot_id=31b203d7-c502-413f-a6d8-d754c0b45c38`, KSM `0`). |
| `XL-059-r43` (`xen43` release) | Image `xen43` (`sha512` `6cc2b0cfaabb7ea9...8e06e29305c907bd`, `logs/10-xenlab-r43-info.txt`), built from `/srv/lanes/xenwave/trees/r43` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches). Stock release `Xen 4.19.6` `build_id=0197736936f768bd466f80b4a49c0c845a8c27c2` (Run 1 `dom0_boot_id=f41d5d34-ea83-427b-b212-bd307e66e11d`, Run 2 `a118634a-5805-4132-82ab-dca4add22079`, Run 3 `d03f8b87-d5ea-413d-a1ee-36542411aabb`, PV64->HVM64 `901754ea-9828-4b6e-a9ff-81f8ed16eadf`, PVH64 `a5a76731-4314-4e52-b5ca-3ccfea9db88f`; KSM `0` in all boots). Secondary read-only diagnostic trace build `build_id=90f92f3f1d90bd1ad588e1f5836d3b4be4e41b3d` (`dom0_boot_id=6a1c8651-991c-4e06-b209-9c52024e70b7`, KSM `0`). |
| Bare-metal Qubes OS 4.3.2 version cross-check (read-only) | `perf2bm` runs `xen-hypervisor-4.19.6-9.fc41.x86_64` (KSM `0`, matching `r43`); `perf3bm` runs `xen-hypervisor-4.19.6-7.fc41.x86_64` (KSM `0`). No bare-metal state was modified because this test mutates host-global `dummy_vcpu_info` until reboot. |
| Kit differences vs Qubes OS | Xen runs nested under KVM on `aws` (no IOMMU); dom0 is Debian 13 with `xl`/`libxl` rather than Qubes Fedora dom0 with `libvirt`/`qubesd`; HVM device models run in dom0 rather than stub domains; `xenlab` builds with Debian GCC 14.2.0 instead of Fedora GCC 14.3.1. None of these differences affect `xen/common/event_2l.c`, which executes purely in common hypervisor code on `v->vcpu_info_area.map == &dummy_vcpu_info` for any domain configured with `vcpus >= 33`. |

---

## V-001B-04 (`xen/common/event_2l.c:37,64`, `evtchn_2l_set_pending` and `evtchn_2l_unmask` mutate global `dummy_vcpu_info.evtchn_pending_sel`)

LAB V-001B-04: reproduced

- **Where it ran:**
  - Primary stock unmodified hypervisor runs (6 clean-boot HVM64 runs + 5 domain-type variation runs across both trees, all on `aws` `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`):
    - `XL-059-r44` (`xen44` release):
      - HVM64 -> HVM64 Run 1 (`logs/02-xen44-release-run1.log`), Run 2 (`logs/03-xen44-release-run2.log`), Run 3 (`logs/04-xen44-release-run3.log`).
      - PV64 -> HVM64 variation (`logs/05-xen44-release-var-pv64-to-hvm64.log`).
      - PVH64 -> PVH64 variation (`logs/07-xen44-release-var-pvh64.log`).
      - PVH32 -> PVH32 variation (`BITS_PER_EVTCHN_WORD(d) == 32`, `logs/08-xen44-release-var-pvh32.log`).
      - HVM32 -> HVM32 attempt (`logs/06-xen44-release-var-hvm32.log`): QEMU ioreq setup already consumed ports `1..36` (exhausting 32-bit word 0 `1..31`), so `bind_ipi_in_word(32, 0, 32)` returned `-ENOSPC` (`-28`); PVH32 (no QEMU ioreq ports) cleanly covered 32-bit word 0 (port `3`/`4`) and word 2 (port `64`).
    - `XL-059-r43` (`xen43` release):
      - HVM64 -> HVM64 Run 1 (`logs/11-xen43-release-run1.log`), Run 2 (`logs/12-xen43-release-run2.log`), Run 3 (`logs/13-xen43-release-run3.log`).
      - PV64 -> HVM64 variation (`logs/14-xen43-release-var-pv64-to-hvm64.log`).
      - PVH64 -> PVH64 variation (`logs/15-xen43-release-var-pvh64.log`).
  - Secondary read-only diagnostic branch-trace confirmation (zero behavior change, `scripts/xl059-event2l-ro-trace.patch`):
    - `XL-059-r44` (`logs/09-xen44-ro-trace-run.log`, build in `logs/09-xen44-ro-trace-build.log`).
    - `XL-059-r43` (`logs/16-xen43-ro-trace-run.log`, build in `logs/16-xen43-ro-trace-build.log`).
- **Versions:**
  - `xen44`: `xen_version : 4.22.0`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, stock release `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, read-only trace `build_id : 7363e774e54f2c52a497a67f86ab04fa554ad35e`, `xen_commandline : placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`. `rpm -q xen-hypervisor`: N/A (Debian `xenlab` dom0).
  - `xen43`: `xen_version : 4.19.6`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, stock release `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`, read-only trace `build_id : 90f92f3f1d90bd1ad588e1f5836d3b4be4e41b3d`, identical `xen_commandline`. `rpm -q xen-hypervisor`: N/A (Debian `xenlab` dom0; matches `xen-hypervisor-4.19.6-9.fc41.x86_64` on Qubes 4.3.2 `perf2bm`).
- **KSM state:**
  - `aws` KVM host: `/sys/kernel/mm/ksm/run = 0`.
  - `xenlab` QEMU VMs: `mem_merge=off`.
  - `XL-059-r44` dom0 (every boot): `/sys/kernel/mm/ksm/run = 0`.
  - `XL-059-r43` dom0 (every boot): `/sys/kernel/mm/ksm/run = 0`.
- **What the test showed (all 6/6 stock HVM64 runs + all 5/5 PV64/PVH64/PVH32 variation runs + 2/2 read-only branch-trace runs):**
  1. **Stock `xen44` and `xen43` — cross-domain mutation via `evtchn_2l_set_pending()` (`event_2l.c:37`):** Domain B (33 vCPUs, vCPU 32 unregistered so `v->vcpu_info_area.map == &dummy_vcpu_info`) binds four IPI ports on vCPU 32 in selector words 0, 1, 2, 3 (`p0=38`, `p1=64`, `p2=128`, `p3=192` in HVM64; `p0=4`, `p1=64`, `p2=128`, `p3=192` in PVH64; `p0=4`, `p1=32`, `p2=64`, `p3=96` in PVH32) without sending any event. Before Domain A runs (Stage 0), `xl debug-keys e` reports `[0/0/0]` (`s=0`) on all four of Domain B's vCPU-32 ports (and `[0/1/0]` on QEMU's HVM64 ioreq channel port `36` bound to vCPU 32). After unprivileged Domain A (33 vCPUs, vCPU 32 unregistered) calls `EVTCHNOP_send` on its own word-0 vCPU-32 IPI port (Stage 1) and exits, Domain B's word-0 ports (`36` and `38` in HVM64; `4` in PVH64/PVH32) immediately flip to `s=1` (`[0/0/1]` and `[0/1/1]`), while Domain B's ports in words 1, 2, and 3 remain `[0/0/0]`.
  2. **Stock `xen44` and `xen43` — cross-domain mutation via `evtchn_2l_unmask()` (`event_2l.c:64`) with masked-send negative control:** In Stage 2, Domain A binds port `128` (word 2) on its vCPU 32, sets `shared_info.evtchn_mask[128] = 1`, and calls `EVTCHNOP_send(128)` without unmasking; `evtchn_2l_set_pending()` skips `evtchn_pending_sel` because the port is masked, and Domain B's port `128` stays `[0/0/0]`. In Stage 3, Domain A performs the same masked send and then calls `EVTCHNOP_unmask(128)`; `evtchn_2l_unmask()` sets bit 2 in global `dummy_vcpu_info.evtchn_pending_sel`, and Domain B's port `128` flips `[0/0/0] -> [0/0/1]`, while unpoisoned words 1 (`64`) and 3 (`192`) remain `[0/0/0]`.
  3. **Persistence across domain destruction (Stage 4):** After both Domain A and Domain B exit, a newly created 33-vCPU Domain B2 starts with selector bits 0 and 2 already `[0/0/1]` (and `VCPU32 upcall_pend=01`) before sending any event, because no guest maps `dummy_vcpu_info` and Xen never clears it.
  4. **PV64 sender reachability:** Even a 33-vCPU PV64 Domain A (which `common_vcpu_op()` forbids from running `VCPUOP_initialise` on vCPU 32 before `VCPUOP_register_vcpu_info`) can bind an IPI to uninitialized vCPU 32 (`EVTCHNOP_bind_ipi(32)`) and invoke `EVTCHNOP_send` / `EVTCHNOP_unmask` from vCPU 0, mutating `dummy_vcpu_info.evtchn_pending_sel` for HVM64 Domain B identically on both `xen44` and `xen43`.
  5. **Direct branch-suppression confirmation (secondary read-only diagnostic trace on `xen44` and `xen43`):** After Domain A sets word 0 via `evtchn_2l_set_pending()` and word 2 via `evtchn_2l_unmask()`, when Domain B invokes `EVTCHNOP_send` on words 0 and 1 and masked-send + `EVTCHNOP_unmask` on words 2 and 3, Xen logs verbatim that:
     - word 0 (`evtchn_2l_set_pending`, `port=38`): `is_dummy=1 old_sel=1 call_mark=0` (`vcpu_mark_events_pending()` suppressed);
     - word 1 (`evtchn_2l_set_pending`, `port=64`): `is_dummy=1 old_sel=0 call_mark=1` (unpoisoned control word still calls `vcpu_mark_events_pending()`);
     - word 2 (`evtchn_2l_unmask`, `port=128`): `is_dummy=1 old_sel=1 call_mark=0` (`vcpu_mark_events_pending()` suppressed);
     - word 3 (`evtchn_2l_unmask`, `port=192`): `is_dummy=1 old_sel=0 call_mark=1` (unpoisoned control word still calls `vcpu_mark_events_pending()`);
     - normal-use Domain C (`test-hvm64-xl059-ctrl`, registered `vcpu_info` on vCPU 32): `is_dummy=0 old_sel=0 call_mark=1` for both word 0 (`port=37`) and word 2 (`port=128`).
  6. **Note for a future Claude writer lane (no fix written here):** Guard `evtchn_2l_set_pending()` and `evtchn_2l_unmask()` (or `vcpu_info_area.map == &dummy_vcpu_info` across `event_2l.c` and `vcpu_mark_events_pending()`) so Xen never writes to or relies on mutable global `dummy_vcpu_info` (e.g., reject/skip setting `evtchn_pending_sel` and `evtchn_upcall_pending` when `v->vcpu_info_area.map == &dummy_vcpu_info`, or make `dummy_vcpu_info` read-only after ensuring no writer touches it).

- **Commands (reproduction and how another lane tests a fix against it):**
```bash
# On aws (/srv/qubes-lab/runs/completion-20261212/XL-059):
R=/srv/qubes-lab/runs/completion-20261212/XL-059
xenlab start XL-059-fixcheck xen44 release   # or: xen43 release

# Copy and build the three XTF test domains (33 vCPUs each):
xenlab copy XL-059-fixcheck "$R/scripts/xtf-tests/xl059-doma" /opt/xtf/tests/
xenlab copy XL-059-fixcheck "$R/scripts/xtf-tests/xl059-domb" /opt/xtf/tests/
xenlab copy XL-059-fixcheck "$R/scripts/xtf-tests/xl059-ctrl" /opt/xtf/tests/
xenlab copy XL-059-fixcheck "$R/scripts/run_dom0_suite.sh" /root/run_dom0_suite.sh
xenlab ssh XL-059-fixcheck 'chmod +x /root/run_dom0_suite.sh && make -C /opt/xtf -j4 TESTS="tests/xl059-doma tests/xl059-domb tests/xl059-ctrl"' < /dev/null

# 1. Stock pre-fix run (must be on a fresh boot because dummy_vcpu_info persists until reboot):
xenlab ssh XL-059-fixcheck '/root/run_dom0_suite.sh hvm64 hvm64' < /dev/null
#    Pre-fix expectation:
#      STAGE0_BEFORE_A: Domain B ports 38, 64, 128, 192 all show [0/0/0].
#      STAGE1_AFTER_A_SET_PENDING_W0: Domain B port 38 flips to [0/0/1] (and ioreq port 36 flips [0/1/0]->[0/1/1]); 64/128/192 stay [0/0/0].
#      STAGE2_AFTER_A_MASKED_SEND_W2: Domain B port 128 stays [0/0/0].
#      STAGE3_AFTER_A_UNMASK_W2: Domain B port 128 flips to [0/0/1]; 64/192 stay [0/0/0].
#      STAGE4_NEW_DOMAIN_B2_PERSISTENCE: Fresh Domain B2 already shows [0/0/1] on ports 38 and 128.
#      STAGE5: test-hvm64-xl059-ctrl, test-pv64-xl059-ctrl, test-hvm64-example, test-pv64-example all SUCCESS.
#    Post-fix expectation (after applying a fix to /usr/src/xen-4.22.0 or xen-4.19.6, rebuilding xen.gz, and running xenlab reboot):
#      STAGE0 through STAGE4: Domain B and B2 ports 36, 38, 64, 128, 192 ALL remain s=0 ([0/0/0] / [0/1/0]) and VCPU32 upcall_pend stays 00.
#      STAGE5: test-hvm64-xl059-ctrl and test-pv64-xl059-ctrl still pass (2/2 upcalls on registered vCPU 32) alongside test-*-example.

# 2. Optional variations (fresh boot before each):
xenlab reboot XL-059-fixcheck && xenlab ssh XL-059-fixcheck '/root/run_dom0_suite.sh pv64 hvm64' < /dev/null
xenlab copy XL-059-fixcheck "$R/scripts/run_pvh_variation.sh" /root/run_pvh_variation.sh
xenlab reboot XL-059-fixcheck && xenlab ssh XL-059-fixcheck 'chmod +x /root/run_pvh_variation.sh && /root/run_pvh_variation.sh' < /dev/null

# 3. Optional read-only branch-trace check (verify evtchn_2l_set_pending/evtchn_2l_unmask branch suppression):
xenlab copy XL-059-fixcheck "$R/scripts/xl059-event2l-ro-trace.patch" /root/
xenlab copy XL-059-fixcheck "$R/scripts/run_diag_branch_trace.sh" /root/
#    Apply xl059-event2l-ro-trace.patch, rebuild xen.gz, xenlab reboot, run /root/run_diag_branch_trace.sh.

# Cleanup:
xenlab stop XL-059-fixcheck
```

- **Decisive lines, verbatim:**

Stock `xen44` release Run 1 (`logs/02-xen44-release-run1.log`, `dom0_boot_id=3c0480fc-5ab1-4b0a-9986-9937574c82ce`, `Xen 4.22.0`, `build_id=1732212c769a56f201d9028c8c9b09debda9d5bd`):
```text
=== STAGE 0: BEFORE DOMAIN A ===
[2026-12-22 12:34:04] XL059-B READY env=HVM 64bit (Long mode 4 levels) word_bits=64 pv0=37 p0=38 p1=64 p2=128 p3=192
--- evtchn dump (STAGE0_BEFORE_A, domid=3) ---
(XEN) [   11.087938]     port [p/m/s]
(XEN) [   11.121246]       36 [0/1/0]: s=3 n=32 x=1 d=0 p=86
(XEN) [   11.122934]       38 [0/0/0]: s=6 n=32 x=0
(XEN) [   11.123723]       64 [0/0/0]: s=6 n=32 x=0
(XEN) [   11.124513]      128 [0/0/0]: s=6 n=32 x=0
(XEN) [   11.125311]      192 [0/0/0]: s=6 n=32 x=0
(XEN) [   11.610321]     VCPU32: CPU3 [has=F] poll=0 upcall_pend=00 upcall_mask=00 
=== STAGE 1: DOMAIN A evtchn_2l_set_pending (word 0, vcpu 32) ===
[2026-12-22 12:34:06] XL059-A set_pending word=0 port=37 vcpu=32 sent rc=0
--- evtchn dump (STAGE1_AFTER_A_SET_PENDING_W0, domid=3) ---
(XEN) [   12.723835]       36 [0/1/1]: s=3 n=32 x=1 d=0 p=86
(XEN) [   12.725577]       38 [0/0/1]: s=6 n=32 x=0
(XEN) [   12.726388]       64 [0/0/0]: s=6 n=32 x=0
(XEN) [   12.727195]      128 [0/0/0]: s=6 n=32 x=0
(XEN) [   12.728004]      192 [0/0/0]: s=6 n=32 x=0
(XEN) [   13.200391]     VCPU32: CPU3 [has=F] poll=0 upcall_pend=01 upcall_mask=00 
=== STAGE 2: DOMAIN A masked EVTCHNOP_send (word 2, vcpu 32, no unmask) ===
[2026-12-22 12:34:07] XL059-A masked_send_only word=2 port=128 vcpu=32 pending=1 mask=1
--- evtchn dump (STAGE2_AFTER_A_MASKED_SEND_W2, domid=3) ---
(XEN) [   14.188500]       38 [0/0/1]: s=6 n=32 x=0
(XEN) [   14.189277]       64 [0/0/0]: s=6 n=32 x=0
(XEN) [   14.190054]      128 [0/0/0]: s=6 n=32 x=0
(XEN) [   14.190819]      192 [0/0/0]: s=6 n=32 x=0
=== STAGE 3: DOMAIN A evtchn_2l_unmask (word 2, vcpu 32) ===
[2026-12-22 12:34:09] XL059-A unmask word=2 port=128 vcpu=32 unmasked rc=0
--- evtchn dump (STAGE3_AFTER_A_UNMASK_W2, domid=3) ---
(XEN) [   15.604562]       36 [0/1/1]: s=3 n=32 x=1 d=0 p=86
(XEN) [   15.606239]       38 [0/0/1]: s=6 n=32 x=0
(XEN) [   15.607007]       64 [0/0/0]: s=6 n=32 x=0
(XEN) [   15.607756]      128 [0/0/1]: s=6 n=32 x=0
(XEN) [   15.608498]      192 [0/0/0]: s=6 n=32 x=0
=== STAGE 4: NEW OBSERVER DOMAIN B2 AFTER BOTH A AND B EXITED ===
--- evtchn dump (STAGE4_NEW_DOMAIN_B2_PERSISTENCE, domid=7) ---
(XEN) [   17.044988]       36 [0/1/1]: s=3 n=32 x=1 d=0 p=86
(XEN) [   17.046664]       38 [0/0/1]: s=6 n=32 x=0
(XEN) [   17.047447]       64 [0/0/0]: s=6 n=32 x=0
(XEN) [   17.048228]      128 [0/0/1]: s=6 n=32 x=0
(XEN) [   17.049000]      192 [0/0/0]: s=6 n=32 x=0
(XEN) [   17.512426]     VCPU32: CPU3 [has=F] poll=0 upcall_pend=01 upcall_mask=00 
```
Runs 2 and 3 on stock `xen44` (`logs/03-xen44-release-run2.log`, `logs/04-xen44-release-run3.log`) showed the identical transitions on fresh boots (`dom0_boot_id=d85bd060-11e1-409f-9d86-b979b86cb850` and `8e8dd83a-8910-4b78-b80c-38912fbc592b`).

Stock `xen43` release Run 1 (`logs/11-xen43-release-run1.log`, `dom0_boot_id=f41d5d34-ea83-427b-b212-bd307e66e11d`, `Xen 4.19.6`, `build_id=0197736936f768bd466f80b4a49c0c845a8c27c2`):
```text
=== STAGE 0: BEFORE DOMAIN A ===
(XEN) [   27.487365]       36 [0/1/0]: s=3 n=32 x=1 d=0 p=86
(XEN) [   27.489067]       38 [0/0/0]: s=6 n=32 x=0
(XEN) [   27.489866]       64 [0/0/0]: s=6 n=32 x=0
(XEN) [   27.490664]      128 [0/0/0]: s=6 n=32 x=0
(XEN) [   27.491465]      192 [0/0/0]: s=6 n=32 x=0
(XEN) [   27.964619]     VCPU32: CPU3 [has=F] poll=0 upcall_pend=00 upcall_mask=00 
=== STAGE 1: DOMAIN A evtchn_2l_set_pending (word 0, vcpu 32) ===
[2026-12-22 12:35:39] XL059-A set_pending word=0 port=37 vcpu=32 sent rc=0
(XEN) [   28.814018]       36 [0/1/1]: s=3 n=32 x=1 d=0 p=86
(XEN) [   28.815709]       38 [0/0/1]: s=6 n=32 x=0
(XEN) [   28.816512]       64 [0/0/0]: s=6 n=32 x=0
(XEN) [   28.817296]      128 [0/0/0]: s=6 n=32 x=0
(XEN) [   28.818091]      192 [0/0/0]: s=6 n=32 x=0
=== STAGE 2: DOMAIN A masked EVTCHNOP_send (word 2, vcpu 32, no unmask) ===
[2026-12-22 12:35:40] XL059-A masked_send_only word=2 port=128 vcpu=32 pending=1 mask=1
(XEN) [   30.156556]      128 [0/0/0]: s=6 n=32 x=0
=== STAGE 3: DOMAIN A evtchn_2l_unmask (word 2, vcpu 32) ===
[2026-12-22 12:35:41] XL059-A unmask word=2 port=128 vcpu=32 unmasked rc=0
(XEN) [   31.502276]       38 [0/0/1]: s=6 n=32 x=0
(XEN) [   31.503078]       64 [0/0/0]: s=6 n=32 x=0
(XEN) [   31.503885]      128 [0/0/1]: s=6 n=32 x=0
(XEN) [   31.504692]      192 [0/0/0]: s=6 n=32 x=0
=== STAGE 4: NEW OBSERVER DOMAIN B2 AFTER BOTH A AND B EXITED ===
(XEN) [   32.735258]       38 [0/0/1]: s=6 n=32 x=0
(XEN) [   32.736056]       64 [0/0/0]: s=6 n=32 x=0
(XEN) [   32.736862]      128 [0/0/1]: s=6 n=32 x=0
(XEN) [   32.737660]      192 [0/0/0]: s=6 n=32 x=0
```
Runs 2 and 3 on stock `xen43` (`logs/12-xen43-release-run2.log`, `logs/13-xen43-release-run3.log`) showed the identical transitions (`dom0_boot_id=a118634a-5805-4132-82ab-dca4add22079` and `d03f8b87-d5ea-413d-a1ee-36542411aabb`).

Stock variation highlights:
- PV64 -> HVM64 on `xen44` (`logs/05-xen44-release-var-pv64-to-hvm64.log`) and `xen43` (`logs/14-xen43-release-var-pv64-to-hvm64.log`): PV64 Domain A (`XL059-A set_pending word=0 port=3 vcpu=32 sent rc=0` and `XL059-A unmask word=2 port=128 vcpu=32 unmasked rc=0`) flipped HVM64 Domain B's ports `36`/`38` (`[0/0/0]->[0/0/1]`) and `128` (`[0/0/0]->[0/0/1]`) while `64` and `192` stayed `[0/0/0]`.
- PVH64 -> PVH64 on `xen44` (`logs/07-xen44-release-var-pvh64.log`) and `xen43` (`logs/15-xen43-release-var-pvh64.log`): PVH64 Domain A (`port=3` word 0, `port=128` word 2) flipped PVH64 Domain B's port `4` (`[0/0/0]->[0/0/1]`) and port `128` (`[0/0/0]->[0/0/1]`) while `64` and `192` stayed `[0/0/0]`.
- PVH32 -> PVH32 on `xen44` (`logs/08-xen44-release-var-pvh32.log`, `word_bits=32`): PVH32 Domain A (`port=3` word 0, `port=64` word 2) flipped PVH32 Domain B's port `4` (`[0/0/0]->[0/0/1]`) and port `64` (`[0/0/0]->[0/0/1]`) while `32` (word 1) and `96` (word 3) stayed `[0/0/0]`.

Secondary read-only diagnostic branch-trace confirmation (`logs/09-xen44-ro-trace-run.log` on `xen44` and `logs/16-xen43-ro-trace-run.log` on `xen43`; `dom=2` is Domain A, `dom=1` is Domain B, `dom=3` is registered-`vcpu_info` control Domain C):
```text
# xen44 (build_id=7363e774e54f2c52a497a67f86ab04fa554ad35e):
(XEN) [   11.848472] XL059-TRACE fn=evtchn_2l_set_pending dom=2 vcpu=32 port=37 word=0 is_dummy=1 old_sel=0 call_mark=1
(XEN) [   11.851790] XL059-TRACE fn=evtchn_2l_unmask dom=2 vcpu=32 port=128 word=2 is_dummy=1 old_sel=0 call_mark=1
(XEN) [   11.915188] XL059-TRACE fn=evtchn_2l_set_pending dom=1 vcpu=32 port=38 word=0 is_dummy=1 old_sel=1 call_mark=0
(XEN) [   11.917167] XL059-TRACE fn=evtchn_2l_set_pending dom=1 vcpu=32 port=64 word=1 is_dummy=1 old_sel=0 call_mark=1
(XEN) [   11.919301] XL059-TRACE fn=evtchn_2l_unmask dom=1 vcpu=32 port=128 word=2 is_dummy=1 old_sel=1 call_mark=0
(XEN) [   11.921357] XL059-TRACE fn=evtchn_2l_unmask dom=1 vcpu=32 port=192 word=3 is_dummy=1 old_sel=0 call_mark=1
(XEN) [   12.685790] XL059-TRACE fn=evtchn_2l_set_pending dom=3 vcpu=32 port=37 word=0 is_dummy=0 old_sel=0 call_mark=1
(XEN) [   12.688469] XL059-TRACE fn=evtchn_2l_unmask dom=3 vcpu=32 port=128 word=2 is_dummy=0 old_sel=0 call_mark=1

# xen43 (build_id=90f92f3f1d90bd1ad588e1f5836d3b4be4e41b3d):
(XEN) [   10.795048] XL059-TRACE fn=evtchn_2l_set_pending dom=2 vcpu=32 port=37 word=0 is_dummy=1 old_sel=0 call_mark=1
(XEN) [   10.799832] XL059-TRACE fn=evtchn_2l_unmask dom=2 vcpu=32 port=128 word=2 is_dummy=1 old_sel=0 call_mark=1
(XEN) [   10.912814] XL059-TRACE fn=evtchn_2l_set_pending dom=1 vcpu=32 port=38 word=0 is_dummy=1 old_sel=1 call_mark=0
(XEN) [   10.914994] XL059-TRACE fn=evtchn_2l_set_pending dom=1 vcpu=32 port=64 word=1 is_dummy=1 old_sel=0 call_mark=1
(XEN) [   10.916889] XL059-TRACE fn=evtchn_2l_unmask dom=1 vcpu=32 port=128 word=2 is_dummy=1 old_sel=1 call_mark=0
(XEN) [   10.918897] XL059-TRACE fn=evtchn_2l_unmask dom=1 vcpu=32 port=192 word=3 is_dummy=1 old_sel=0 call_mark=1
(XEN) [   11.392053] XL059-TRACE fn=evtchn_2l_set_pending dom=3 vcpu=32 port=37 word=0 is_dummy=0 old_sel=0 call_mark=1
(XEN) [   11.394719] XL059-TRACE fn=evtchn_2l_unmask dom=3 vcpu=32 port=128 word=2 is_dummy=0 old_sel=0 call_mark=1
```

- **Normal-use check:**
  - Ran at the start (baseline `test-hvm64-example`, `test-pv64-example`) and at Stage 5 of every run AFTER Domain A had mutated `dummy_vcpu_info.evtchn_pending_sel` (bits 0 and 2) and `dummy_vcpu_info.evtchn_upcall_pending`.
  - `test-hvm64-xl059-ctrl` (33 vCPUs, registers private `vcpu_info` page for vCPU 32 via `VCPUOP_register_vcpu_info`, boots vCPU 32 with xAPIC and `HVMOP_set_evtchn_upcall_vector(32, 0x50)`): passed on all 8/8 runs across `xen44` and `xen43` with 0 spurious idle upcalls and 2/2 delivered upcall vector interrupts (word 0 via `evtchn_2l_set_pending()`, word 2 via masked send + `evtchn_2l_unmask()`):
```text
[2026-12-22 12:34:12] XL059-CTRL PASS env=HVM 64bit (Long mode 4 levels) p0=37 p2=128 ap32_irqs=2
[2026-12-22 12:34:12] XL059-CTRL HVM64 vCPU 32 registered vcpu_info delivered 2/2 upcalls cleanly
[2026-12-22 12:34:12] Test result: SUCCESS
```
  - `test-pv64-xl059-ctrl` (33 vCPUs, registers private `vcpu_info` for vCPU 32 via `VCPUOP_register_vcpu_info` with MFN): passed on all 8/8 runs across `xen44` and `xen43`:
```text
[2026-12-22 12:34:12] XL059-CTRL PASS env=PV 64bit (Long mode 4 levels) p0=3 p2=128 sel=0x4 pend=1
[2026-12-22 12:34:12] XL059-CTRL PV64 vCPU 32 registered vcpu_info transitions passed
[2026-12-22 12:34:12] Test result: SUCCESS
```
  - Standard `test-hvm64-example` and `test-pv64-example`: `SUCCESS` on every run.
- **Evidence tier:**
  - Primary evidence: **live nested Xen (`xenlab`, KSM off) on stock unmodified release hypervisors** (`xen44` `RELEASE-4.22.0` + Qubes `main` 64 patches, `xen43` `RELEASE-4.19.6` + Qubes `release4.3` rel 9 84 patches), 3/3 clean-boot HVM64 runs per tree + 5 domain-type variations (PV64->HVM64, PVH64->PVH64, PVH32->PVH32) + normal-use controls.
  - Secondary confirmation: **live nested Xen (`xenlab`, KSM off) with read-only diagnostic `printk` instrumentation** (`scripts/xl059-event2l-ro-trace.patch`, no behavior change) on both `xen44` and `xen43`, confirming `old_sel=1` directly suppresses `vcpu_mark_events_pending(v)` in both `evtchn_2l_set_pending()` and `evtchn_2l_unmask()`.

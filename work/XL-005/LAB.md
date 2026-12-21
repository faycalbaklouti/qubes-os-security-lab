# XL-005 lab results: X44-0030-02, X44-0034-01, X44-0035-01

Summary:
- `X44-0030-02`: **reproduced** 3/3 on `xen44` release (Xen 4.22.0, `debug=n`); `MOV CR4` control clean 3/3.
- `X44-0034-01`: **reproduced** 3/3 (runs 1, 3, 4; run 2 did not hit the race window within a 5 s poll) on `xen44` release (Xen 4.22.0, `debug=n`), with verbatim `xl debug-keys d` call traces showing permanent AB-BA spinlock/rwlock deadlock across pCPUs 2 and 3; sequential normal path passed on every boot.
- `X44-0035-01`: **blocked hardware** for the release-build `Xen BUG at vmx.c:3209` test because `aws` L1 clears `MSR_IA32_VMX_MISC` bit 30 (`0x0000000020000165`, `bit 30 = 0`), and shared bare-metal Qubes dom0s (`perf2bm`, `perf3bm`) cannot be panicked. Completed every part possible on `aws`: on `xen44` release, verified `XEN_DMOP_inject_event(sw_int, vec=0x80, insn_len=2)` control enters the 32-bit IDT task gate cleanly and `insn_len=0` writes `VMEntry: intr_info=80000480 errcode=00000000 ilen=00000000` into the VMCS (`VMRESUME error: 0x7`, `domain_crash` on target only, matching the verifier's prediction for a CPU without bit 30); on `xen44` debug (`CONFIG_DEBUG=y`), reproduced the `Assertion 'event->error_code != X86_EVENT_NO_EC' failed at hvm.c:1776` hypervisor panic 3/3.

HARDWARE-NEEDED X44-0035-01: Dedicated Intel VMX host exposing MSR_IA32_VMX_MISC bit 30 (vmx-zero-len-inject = 1, e.g., bare-metal Intel Haswell+ or AWS .metal KVM host) able to run a disposable Xen 4.22 release VM that can be panicked; aws L1 (AWS Nitro) reports MSR 0x485 = 0x0000000020000165 (bit 30 = 0, confirmed by rdmsr and QEMU -cpu host,+vmx-zero-len-inject,check,enforce) and shared bare-metal dom0s (perf2bm, perf3bm) must not be crashed.

## Shared lab setup (`xenlab` on `aws`)

| Item | Value |
|---|---|
| Host | `aws` (KVM with nested Intel VMX on Intel Xeon 6975P-C, `pku` and `ospke` present, `MSR_IA32_VMX_MISC = 0x0000000020000165`, bit 29 = 1, bit 30 = 0); `aws` `boot_id`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88` |
| Lab kit | `/srv/qubes-lab/xenlab` (`xen44` image built from `/srv/lanes/xenwave/trees/r44`: Xen `RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches; Debian 13.8 dom0 kernel `6.12.122+deb13-amd64`; GCC 14.2.0; XTF `453490df6f65`; 4 vCPUs, 8191 MiB RAM, `noreboot`, no IOMMU) |
| Xen versions | Release (`xen44 release`): `xen_version : 4.22.0`, `debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b`, `virt_caps : pv hvm hap gnttab-v1`, `xen_scheduler : credit2`, `xstate: size: 0x2b00 and states: 0x602e7`. Debug (`xen44 debug`): `xen_version : 4.22.0`, `debug=y`, `build_id : 930a217ceee2de29a78de8cd4b6787ac827c89ee`. (`rpm -q xen-hypervisor` is N/A on `xenlab` Debian dom0 because Xen is installed with `make install-tools`.) |
| Xen command line | `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096` |
| KSM state | `aws` host `/sys/kernel/mm/ksm/run = 0`; `xenlab` QEMU uses `mem-merge=off`; every `xen44` dom0 boot checked `/sys/kernel/mm/ksm/run = 0`. |
| Kit differences vs Qubes OS | Nested KVM/VMX, Debian 13 dom0 with `xl` (not Qubes dom0/libvirt/qubesd), QEMU device model in dom0 (not stubdom), no IOMMU, GCC 14.2.0 vs Fedora GCC 14.3.1. None of these affect the `VCPUOP_initialise` CR4.PKE/PKRU path (`X44-0030-02`) or the `vhpet.lock`/`irq_lock` lock-order inversion (`X44-0034-01`). For `X44-0035-01`, nested AWS Nitro clears `IA32_VMX_MISC` bit 30, blocking the release-build `BUG_ON` test (see `HARDWARE-NEEDED` above), and dom0 called `xendevicemodel_inject_event()` directly instead of a PV64 stubdom (same `do_dm_op` -> `dm_op` -> `inject_event` hypervisor path). |
| Cleanup | All 7 kit VMs started by this lane (`XL-005-a`, `XL-005-b2`, `XL-005-b3`, `XL-005-b4`, `XL-005-d1`, `XL-005-d2`, `XL-005-d3`) were stopped via `xenlab stop` and their overlays deleted (`xenlab list`: `running 0/8`, zero `xenlab-XL-005` QEMU processes). |

---

## LAB X44-0030-02: reproduced

**Defect tested:** `arch_set_info_hvm_guest()` (`xen/arch/x86/hvm/domain.c:268-287`) accepts `X86_CR4_PKE` via `VCPUOP_initialise` without adding `X86_XCR0_PKRU` to `v->arch.xcr0_accum` (unlike `hvm_set_cr4()` at `hvm.c:2540-2554`), so `fpu_xsave()` / `fpu_xrstor()` never context-switch hardware `PKRU` for that vCPU.

- **Where it ran:** `xenlab` VM `XL-005-a` (`xen44 release`, `debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b`), `dom0_boot_id=01a0b663-4ab2-484b-ba72-8f7731d0326d`.
- **KSM state:** `aws` = `0`, QEMU `mem-merge=off`, dom0 = `0`.
- **Evidence tier:** Live pre-fix effect on nested Xen 4.22.0 release (`xenlab`, HVM 64-bit XTF guests, 3/3 runs reproduced).
- **Test sources:** `scripts/xl005-pku-victim/` and `scripts/xl005-pku-reader/` (raw log: `logs/X44-0030-02-release.log`, full serial log: `logs/serial/XL-005-a.serial.log`).
  - `test-hvm64-xl005-pku-victim` (1 vCPU pinned to pCPU 2): enables `CR4.OSXSAVE | CR4.PKE` via `MOV CR4`, enables `XCR0.PKRU` via `XSETBV`, loads `PKRU = 0x5a5a5a50` via `WRPKRU`, yields repeatedly while checking its own `RDPKRU` stays `0x5a5a5a50`.
  - `test-hvm64-xl005-pku-reader` (3 vCPUs pinned to pCPUs `[1, 2, 2]`):
    - **Buggy path (vCPU 1, pCPU 2):** started with `VCPUOP_initialise` (`VCPU_HVM_MODE_64B`) with `CR4.PKE` already set, never executes `MOV CR4` or `XSETBV`. Executes `RDPKRU` on entry and after 80 yields, then writes its own `PKRU = 0x13579bd0` and checks whether it survives 80 yields.
    - **Control path (vCPU 2, pCPU 2):** started with `VCPUOP_initialise` without `CR4.PKE`, then enables `CR4.PKE` via `MOV CR4` (`hvm_set_cr4`), still never executes `XSETBV`. Performs the exact same 81 reads and 80 own-PKRU (`0x2468ace0`) yield checks against the same running victim.

- **Commands to reproduce / verify a fix (on `aws` with `xenlab`):**
```sh
xenlab start XL-FIX-pku xen44 release
xenlab copy XL-FIX-pku /srv/qubes-lab/runs/completion-20261212/XL-005/scripts/xl005-pku-victim /opt/xtf/tests/xl005-pku-victim
xenlab copy XL-FIX-pku /srv/qubes-lab/runs/completion-20261212/XL-005/scripts/xl005-pku-reader /opt/xtf/tests/xl005-pku-reader
xenlab ssh XL-FIX-pku 'make -C /opt/xtf -j4'
xenlab ssh XL-FIX-pku '
  rm -f /var/log/xen/console/guest-test-hvm64-xl005-pku-victim.log
  xl create /opt/xtf/tests/xl005-pku-victim/test-hvm64-xl005-pku-victim.cfg
  until grep -q VICTIM_READY /var/log/xen/console/guest-test-hvm64-xl005-pku-victim.log 2>/dev/null; do sleep 0.1; done
  /opt/xtf/xtf-runner --results-mode=logfile test-hvm64-xl005-pku-reader
  xl destroy test-hvm64-xl005-pku-victim
'
xenlab stop XL-FIX-pku
```
With a fix in place, `BUG_PATH` should match `CTRL_PATH` (`first_pkru=0x00000000`, `seen_victim=0/81`, `own_lost=0/80`).

- **Decisive lines, verbatim (`logs/X44-0030-02-release.log`, identical across all 3 runs):**
```text
----- X44-0030-02 RUN 1 -----
[2026-12-21 09:21:52] VICTIM_READY xcr0=0x203 pkru=0x5a5a5a50
[2026-12-21 09:21:52] CPUID.7.0:ECX=0x02405f4e PKU=1 base_cr4=0x20
[2026-12-21 09:21:53] BUG_PATH(VCPUOP_initialise CR4.PKE): first_pkru=0x5a5a5a50 seen_victim=81/81 last_victim=0x5a5a5a50 own_before=0x13579bd0 own_lost=80/80 after_lost=0x5a5a5a50
[2026-12-21 09:21:53] CTRL_PATH(MOV CR4.PKE): first_pkru=0x00000000 seen_victim=0/81 seen_nonzero=0/81 last_nz=0x00000000 own_before=0x2468ace0 own_lost=0/80 after_last=0x2468ace0
[2026-12-21 09:21:53] OBSERVATION: REPRODUCED cross-domain PKRU leak via VCPUOP_initialise; MOV CR4 control clean
[2026-12-21 09:21:53] VICTIM_HEARTBEAT iters=2000 pkru=0x5a5a5a50 mismatches=0

----- X44-0030-02 RUN 2 -----
[2026-12-21 09:21:55] BUG_PATH(VCPUOP_initialise CR4.PKE): first_pkru=0x5a5a5a50 seen_victim=81/81 last_victim=0x5a5a5a50 own_before=0x13579bd0 own_lost=80/80 after_lost=0x5a5a5a50
[2026-12-21 09:21:55] CTRL_PATH(MOV CR4.PKE): first_pkru=0x00000000 seen_victim=0/81 seen_nonzero=0/81 last_nz=0x00000000 own_before=0x2468ace0 own_lost=0/80 after_last=0x2468ace0
[2026-12-21 09:21:55] VICTIM_HEARTBEAT iters=2000 pkru=0x5a5a5a50 mismatches=0

----- X44-0030-02 RUN 3 -----
[2026-12-21 09:21:57] BUG_PATH(VCPUOP_initialise CR4.PKE): first_pkru=0x5a5a5a50 seen_victim=81/81 last_victim=0x5a5a5a50 own_before=0x13579bd0 own_lost=80/80 after_lost=0x5a5a5a50
[2026-12-21 09:21:57] CTRL_PATH(MOV CR4.PKE): first_pkru=0x00000000 seen_victim=0/81 seen_nonzero=0/81 last_nz=0x00000000 own_before=0x2468ace0 own_lost=0/80 after_last=0x2468ace0
[2026-12-21 09:21:57] VICTIM_HEARTBEAT iters=2000 pkru=0x5a5a5a50 mismatches=0
```

- **Normal-use check:** Victim domain using standard `MOV CR4` + `XSETBV` + `WRPKRU` kept `pkru=0x5a5a5a50` with `mismatches=0` across 2000+ iterations in all 3 runs; `CTRL_PATH` (`MOV CR4` without `XSETBV`) never saw the victim's PKRU (`0/81`) and preserved its own (`0/80` lost); `xenlab xtf XL-005-a test-hvm64-example` passed (`SUCCESS`).

---

## LAB X44-0034-01: reproduced

**Defect tested:** AB-BA lock-order inversion between `vhpet.lock` and `d->arch.hvm.irq_lock`:
- Path A (`hpet_write()` at `xen/arch/x86/hvm/hpet.c:369,431`): takes `write_lock(&h->lock)` then calls `hvm_ioapic_deassert()` -> `spin_lock(&d->arch.hvm.irq_lock)`.
- Path B (`vioapic_write_redirent()` at `xen/arch/x86/hvm/vioapic.c:233,258`): takes `spin_lock(&d->arch.hvm.irq_lock)` then calls `vlapic_adjust_i8259_target()` -> `pt_adjust_global_vcpu_target()` (`vpt.c:632`) -> `write_lock(&pl_time->vhpet.lock)`.

- **Where it ran:** 4 separate `xenlab` `xen44 release` (`debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b`) VMs:
  - Run 1 (`XL-005-a`, `dom0_boot_id=01a0b663-4ab2-484b-ba72-8f7731d0326d`): **reproduced** (deadlocked within 3 s).
  - Run 2 (`XL-005-b2`, `dom0_boot_id=e15f822b-2a3e-41c1-9808-68c1f67b073e`): had not hit overlap within the fixed 5 s check (`vmx_get_segment_register` still active at t+5 s).
  - Run 3 (`XL-005-b3`, `dom0_boot_id=aa26c5d2-0652-4f3b-ad08-24e3c7a344e1`): **reproduced** (deadlocked at t+3 s, confirmed still stuck at identical RIPs at t+5 s).
  - Run 4 (`XL-005-b4`, `dom0_boot_id=854060f0-dada-4245-b95d-7ea5454781b5`): **reproduced** (deadlocked at t=4 s under 20 s poll loop, confirmed still stuck at identical RIPs at t=6 s).
- **KSM state:** `aws` = `0`, QEMU `mem-merge=off`, every dom0 boot = `0`.
- **Evidence tier:** Live pre-fix effect on nested Xen 4.22.0 release (`xenlab`, 2-vCPU HVM 64-bit XTF guest, 3 independent boots reproduced; 1 additional run stopped at 5 s before overlap).
- **Test sources:** `scripts/xl005-hpet-lockorder/` (raw logs: `logs/X44-0034-01-run1.log` .. `run4.log`, serial logs: `logs/serial/XL-005-{a,b2,b3,b4}.serial.log`).
  - Domain-0 vCPUs pinned to pCPUs `0-1` (`xl vcpu-pin 0 all 0-1`) so dom0 stays alive to run `xl debug-keys d` when pCPUs 2 and 3 wedge inside Xen.
  - Test guest (`vcpus=2`, `cpus=["2", "3"]`) initializes xAPIC with `LVT0` masked on both vCPUs, masks IOAPIC GSI 20, configures HPET timer 0 as non-legacy level-triggered oneshot on GSI 20, runs a sequential normal-use check (50 HPET arm+fire+clear cycles, then 100 vIOAPIC RTE 0 ExtINT target toggles), and then starts both loops concurrently: vCPU 0 arms HPET timer 0 (`cmp=0`), waits for `HPET_STATUS & 1`, and writes `HPET_STATUS = 1`; vCPU 1 alternates writing unmasked/masked ExtINT (`0x00000700` / `0x00010700`) to vIOAPIC RTE 0 low word with `dest_id = vcpu1_apic_id` (2).

- **Commands to reproduce / verify a fix (on `aws` with `xenlab`):**
```sh
xenlab start XL-FIX-hpet xen44 release
xenlab copy XL-FIX-hpet /srv/qubes-lab/runs/completion-20261212/XL-005/scripts/xl005-hpet-lockorder /opt/xtf/tests/xl005-hpet-lockorder
xenlab ssh XL-FIX-hpet 'make -C /opt/xtf -j4'
xenlab ssh XL-FIX-hpet '
  xl vcpu-pin 0 all 0-1
  xl dmesg -c >/dev/null
  xl create /opt/xtf/tests/xl005-hpet-lockorder/test-hvm64-xl005-hpet-lockorder.cfg
  for t in $(seq 2 2 20); do
    sleep 2; xl dmesg -c >/dev/null; xl debug-keys d; sleep 0.5
    xl dmesg | grep -q hvm_ioapic_deassert && xl dmesg | grep -q pt_adjust_global_vcpu_target && break
  done
  cat /var/log/xen/console/guest-test-hvm64-xl005-hpet-lockorder.log
  xl vcpu-list
  xl dmesg
'
xenlab stop XL-FIX-hpet
```
With a fix in place, the guest should complete all 500,000 clears (`RACE_FINISHED_NO_DEADLOCK` and `Test result: SUCCESS`) without hanging pCPUs 2 and 3.

- **Decisive lines, verbatim:**
  Guest console (identical across runs 1, 3, 4; guest never prints another line after `RACE_START` while both vCPUs burn 100% host CPU in `r--` state):
```text
[2026-12-21 09:35:10] INIT_OK vcpu0_apic=0 vcpu1_apic=2 hpet_timers=3
[2026-12-21 09:35:10] NORMAL_HPET_OK cycles=50 isr_after=0x0
[2026-12-21 09:35:10] NORMAL_IOAPIC_OK toggles=100
[2026-12-21 09:35:10] RACE_START
```
  Run 1 (`logs/X44-0034-01-run1.log`, `xl debug-keys d`):
```text
(XEN) [ 1039.697733] *** Dumping CPU2 host state: ***
(XEN) [ 1039.710944] RIP:    e008:[<ffff82d04023b835>] _spin_lock+0x35/0x3f
(XEN) [ 1039.717242] RFLAGS: 0000000000000202   CONTEXT: hypervisor (d13v0)
(XEN) [ 1039.960396] Xen call trace:
(XEN) [ 1039.963490]    [<ffff82d04023b835>] R _spin_lock+0x35/0x3f
(XEN) [ 1039.969136]    [<ffff82d0402c334f>] S hvm_ioapic_deassert+0x2f/0x44
(XEN) [ 1039.975497]    [<ffff82d0402b739d>] S hpet.c#hpet_write+0x3fd/0x91d
...
(XEN) [ 1040.275580] *** Dumping CPU3 host state: ***
(XEN) [ 1040.288897] RIP:    e008:[<ffff82d04023afd2>] queue_write_lock_slowpath+0x42/0x9a
(XEN) [ 1040.296418] RFLAGS: 0000000000000286   CONTEXT: hypervisor (d13v1)
(XEN) [ 1040.543284] Xen call trace:
(XEN) [ 1040.546418]    [<ffff82d04023afd2>] R queue_write_lock_slowpath+0x42/0x9a
(XEN) [ 1040.553303]    [<ffff82d0402cf476>] S pt_adjust_global_vcpu_target+0xe6/0x145
(XEN) [ 1040.561374]    [<ffff82d0402c8e1d>] S vioapic.c#vioapic_write+0x1fd/0x313
```
  Run 3 (`logs/X44-0034-01-run3.log`, two `xl debug-keys d` samples 2 s apart):
```text
(XEN) [   21.984074]    [<ffff82d04023b832>] R _spin_lock+0x32/0x3f
(XEN) [   21.989764]    [<ffff82d0402c334f>] S hvm_ioapic_deassert+0x2f/0x44
(XEN) [   21.996231]    [<ffff82d0402b739d>] S hpet.c#hpet_write+0x3fd/0x91d
(XEN) [   22.572209]    [<ffff82d04023afd2>] R queue_write_lock_slowpath+0x42/0x9a
(XEN) [   22.579159]    [<ffff82d0402cf476>] S pt_adjust_global_vcpu_target+0xe6/0x145
(XEN) [   22.586433]    [<ffff82d0402c8e1d>] S vioapic.c#vioapic_write+0x1fd/0x313
--- 2 seconds later ---
(XEN) [   25.680209]    [<ffff82d04023b832>] R _spin_lock+0x32/0x3f
(XEN) [   25.685984]    [<ffff82d0402c334f>] S hvm_ioapic_deassert+0x2f/0x44
(XEN) [   25.692421]    [<ffff82d0402b739d>] S hpet.c#hpet_write+0x3fd/0x91d
(XEN) [   26.275084]    [<ffff82d04023afd4>] R queue_write_lock_slowpath+0x44/0x9a
(XEN) [   26.284310]    [<ffff82d0402cf476>] S pt_adjust_global_vcpu_target+0xe6/0x145
(XEN) [   26.292587]    [<ffff82d0402c8e1d>] S vioapic.c#vioapic_write+0x1fd/0x313
```
  Run 4 (`logs/X44-0034-01-run4.log`, detected at t=4 s and confirmed at t=6 s):
```text
=== DEADLOCK DETECTED AT t=4s (sample 1) ===
(XEN) [   24.763962]    [<ffff82d04023b832>] R _spin_lock+0x32/0x3f
(XEN) [   24.769612]    [<ffff82d0402c334f>] S hvm_ioapic_deassert+0x2f/0x44
(XEN) [   24.775998]    [<ffff82d0402b739d>] S hpet.c#hpet_write+0x3fd/0x91d
(XEN) [   25.345195]    [<ffff82d04023afd4>] R queue_write_lock_slowpath+0x44/0x9a
(XEN) [   25.352196]    [<ffff82d0402cf476>] S pt_adjust_global_vcpu_target+0xe6/0x145
(XEN) [   25.359433]    [<ffff82d0402c8e1d>] S vioapic.c#vioapic_write+0x1fd/0x313
=== DEADLOCK CONFIRMED AT t=6s (sample 2) ===
(XEN) [   28.970769]    [<ffff82d04023b832>] R _spin_lock+0x32/0x3f
(XEN) [   28.976404]    [<ffff82d0402c334f>] S hvm_ioapic_deassert+0x2f/0x44
(XEN) [   28.982774]    [<ffff82d0402b739d>] S hpet.c#hpet_write+0x3fd/0x91d
(XEN) [   29.556263]    [<ffff82d04023afd2>] R queue_write_lock_slowpath+0x42/0x9a
(XEN) [   29.563127]    [<ffff82d0402cf476>] S pt_adjust_global_vcpu_target+0xe6/0x145
(XEN) [   29.570307]    [<ffff82d0402c8e1d>] S vioapic.c#vioapic_write+0x1fd/0x313
```

- **Normal-use check:** On every boot (`XL-005-b2`, `XL-005-b3`, `XL-005-b4`), `test-hvm64-example` passed (`SUCCESS`) before the test, and inside `xl005-hpet-lockorder` the sequential HPET level-triggered arm/clear path (`NORMAL_HPET_OK cycles=50 isr_after=0x0`) and sequential vIOAPIC RTE 0 ExtINT target-toggle path (`NORMAL_IOAPIC_OK toggles=100`) passed cleanly before `RACE_START`.

---

## LAB X44-0035-01: blocked hardware (Intel VMX with IA32_VMX_MISC bit 30 = 1)

**Defect tested:** `inject_event()` (`xen/arch/x86/hvm/dm.c:302-323`) and `hvm_do_resume()` (`xen/arch/x86/hvm/hvm.c:539-548`) pass device-model-supplied `type`, `vector`, `error_code`, `insn_len`, and `cr2` from `XEN_DMOP_inject_event` straight into `hvm_inject_event()` / `vmx_inject_event()` with no validation.
- **What is blocked on hardware:** `VERIFY.md`'s decisive release-build question is whether an Intel CPU whose `IA32_VMX_MISC` bit 30 (`vmx-zero-len-inject`) is set accepts `VM_ENTRY_INSTRUCTION_LEN = 0` for `X86_ET_SW_INT` into a 32-bit protected-mode IDT task gate and then reports `VM_EXIT_INSTRUCTION_LEN = 0` on `EXIT_REASON_TASK_SWITCH`, triggering the release-active `BUG_ON((len < 1) || (len > MAX_INST_LEN))` at `xen/arch/x86/hvm/vmx/vmx.c:3209`. On `aws`, `rdmsr(0x485)` returns `0x0000000020000165` (`bit 29 = 1`, **`bit 30 = 0`**), and `qemu-system-x86_64 -machine q35,accel=kvm -cpu host,+vmx-zero-len-inject,check,enforce` fails with `warning: host doesn't support requested feature: MSR(485H).vmx-zero-len-inject [bit 30]`. The bare-metal Intel hosts (`perf2bm`, `perf3bm`) are shared Qubes OS dom0s that cannot be panicked, and `amd1bm` is AMD SVM.
- **What WAS tested and confirmed on `aws` (`xen44` release and `xen44` debug):**
  1. **Release build (`XL-005-a`, `xen44 release`, `debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b`, `dom0_boot_id=01a0b663-4ab2-484b-ba72-8f7731d0326d`, `logs/X44-0035-01-release.log`):**
     - **Control (`insn_len = 2`):** `dmop_inject <domid> 0 0x80 4 0xffffffff 2` returned `rc=0` and delivered `sw_int 0x80` through the 32-bit IDT task gate cleanly (`TASK_SWITCH_ENTERED tr=0x0048 link=0x0038 prev_eip=0x001103aa`).
     - **Zero-length injection (`insn_len = 0`, with `IA32_VMX_MISC[30] == 0`):** `dmop_inject <domid> 0 0x80 4 0xffffffff 0` returned `rc=0`, proving `vmx_inject_event()` loaded `VMEntry: intr_info=80000480 errcode=00000000 ilen=00000000` into the VMCS. Because bit 30 is 0 on `aws`, VM entry failed with `VMRESUME error: 0x7` and called `domain_crash()` on the target domain only while Xen survived — matching `VERIFY.md`'s exact prediction for a CPU without bit 30.
  2. **Debug build (`XL-005-d1`, `XL-005-d2`, `XL-005-d3`, `xen44 debug`, `CONFIG_DEBUG=y`, `build_id : 930a217ceee2de29a78de8cd4b6787ac827c89ee`, `logs/X44-0035-01-debug-run{1,2,3}.log`):**
     - On all 3 independent boots (`dom0_boot_id`s `5f5ff43e-4779-4b02-b625-22c8846ab1b8`, `6002631b-f324-4c36-9f8d-5e8ab6fd282d`, `cccb08a6-67c0-4ff8-aa45-dfd281d0a342`), both `test-hvm32-example` (`SUCCESS`) and the `insn_len=2` task-gate control (`TASK_SWITCH_ENTERED`) succeeded first.
     - Then `dmop_inject <domid> 0 14 3 0xffffffff 0` (`type = X86_ET_HW_EXC`, `vector = X86_EXC_PF (14)`, `error_code = X86_EVENT_NO_EC`) returned `rc=0` and immediately panicked Xen on all 3 boots (3/3) at `hvm_inject_event()` (`hvm.c:1776`).
- **KSM state:** `aws` = `0`, QEMU `mem-merge=off`, all 4 dom0 boots = `0`.
- **Evidence tier:**
  - Debug `ASSERT()` panic: live pre-fix effect on nested Xen 4.22.0 debug (`CONFIG_DEBUG=y`, 3/3 reproduced).
  - Release `insn_len = 0` VMCS load (bit 30 = 0 host): live pre-fix observation on nested Xen 4.22.0 release (`VMEntry: intr_info=80000480 ... ilen=00000000`, `VMRESUME error: 0x7`).
  - Release `Xen BUG at vmx.c:3209` (bit 30 = 1 host): **untested / blocked on hardware**.
- **Test sources:** `scripts/xl005-dmop-ts/` and `scripts/dmop_inject.c`.

- **Commands to run once an Intel VMX host with `IA32_VMX_MISC` bit 30 = 1 is available:**
```sh
# Confirm bit 30 is set on the host:
sudo python3 -c 'import os,struct; fd=os.open("/dev/cpu/0/msr",os.O_RDONLY); v=struct.unpack("<Q",os.pread(fd,8,0x485))[0]; print(f"0x{v:016x} bit30={(v>>30)&1}")'
# Inside a disposable Xen 4.22 release VM with /opt/xtf/tests/xl005-dmop-ts and /root/dmop_inject built:
# 1. Control (insn_len=2 -> TASK_SWITCH_ENTERED):
xl create /opt/xtf/tests/xl005-dmop-ts/test-hvm32-xl005-dmop-ts.cfg
until grep -q DMOP_TS_READY /var/log/xen/console/guest-test-hvm32-xl005-dmop-ts.log; do sleep 0.1; done
/root/dmop_inject "$(xl domid test-hvm32-xl005-dmop-ts)" 0 0x80 4 0xffffffff 2
# 2. Trigger (insn_len=0 -> observe whether Xen stops with "Xen BUG at ... vmx.c:3209"):
xl create /opt/xtf/tests/xl005-dmop-ts/test-hvm32-xl005-dmop-ts.cfg
until grep -q DMOP_TS_READY /var/log/xen/console/guest-test-hvm32-xl005-dmop-ts.log; do sleep 0.1; done
/root/dmop_inject "$(xl domid test-hvm32-xl005-dmop-ts)" 0 0x80 4 0xffffffff 0
```

- **Decisive lines, verbatim:**
  Release control and `insn_len=0` on `aws` (`bit 30 = 0`, `logs/X44-0035-01-release.log`):
```text
aws_msr_ia32_vmx_misc=0x0000000020000165 bit29=1 bit30=0
xendevicemodel_inject_event(domid=10 vcpu=0 vec=0x80 type=4 ec=0xffffffff insn_len=2 cr2=0x0) -> rc=0 errno=0 (ok)
[2026-12-21 09:34:12] DMOP_TS_READY vec=0x80 tss_sel=0x0048
[2026-12-21 09:34:12] TASK_SWITCH_ENTERED tr=0x0048 link=0x0038 prev_eip=0x001103aa

xendevicemodel_inject_event(domid=11 vcpu=0 vec=0x80 type=4 ec=0xffffffff insn_len=0 cr2=0x0) -> rc=0 errno=0 (ok)
(XEN) [  976.717440] d11v0 VMRESUME error: 0x7
(XEN) [  976.939105] VMEntry: intr_info=80000480 errcode=00000000 ilen=00000000
(XEN) [  976.990553] domain_crash called from /usr/src/xen-4.22.0/xen/arch/x86/hvm/vmx/vmcs.c:1849
```
  Debug build `ASSERT()` panic (`logs/X44-0035-01-debug-run3.log`; runs 1 and 2 hit the exact same assertion and call trace):
```text
xendevicemodel_inject_event(domid=3 vcpu=0 vec=0x0e type=3 ec=0xffffffff insn_len=0 cr2=0x0) -> rc=0 errno=0 (ok)
(XEN) [   21.068556] Assertion 'event->error_code != X86_EVENT_NO_EC' failed at /usr/src/xen-4.22.0/xen/arch/x86/hvm/hvm.c:1776
(XEN) [   21.079679] ----[ Xen-4.22.0  x86_64  debug=y  Not tainted ]----
(XEN) [   21.284310] Xen call trace:
(XEN) [   21.288075]    [<ffff82d0402b9273>] R hvm_inject_event+0x8a/0xea
(XEN) [   21.295198]    [<ffff82d0402b937b>] F hvm_do_resume+0xa8/0xec
(XEN) [   21.301927]    [<ffff82d0402a2251>] F vmx_do_resume+0xc8/0x20a
(XEN) [   21.324051] Panic on CPU 2:
(XEN) [   21.327174] Assertion 'event->error_code != X86_EVENT_NO_EC' failed at /usr/src/xen-4.22.0/xen/arch/x86/hvm/hvm.c:1776
```

- **Normal-use check:** `test-hvm32-example` passed (`SUCCESS`) on `XL-005-a` (`xen44 release`) after the `insn_len=0` guest crash, and on all three `xen44 debug` VMs (`XL-005-d1`..`d3`) before the assertion trigger; the `insn_len=2` task-gate control passed on both release and all three debug boots.

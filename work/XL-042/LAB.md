# XL-042 lab results: X44-0343-01, X44-0343-02, X44-0343-03

Two leads (`X44-0343-01` and `X44-0343-02`) reproduced 3/3 times on unmodified Qubes-patched `xen44` (`Xen 4.22.0` release):

- `X44-0343-01` reproduced 3/3 times on `aws` (nested KVM with real Granite Rapids `BHI_CTRL` hardware, plus `xen44` debug, unmodified `xen43` `Xen 4.19.6`, and 3/3 runs with a read-only `rdmsrl(MSR_SPEC_CTRL)` probe).
- `X44-0343-02` reproduced 3/3 independent boots on bare-metal `intlab` (AWS `c5.metal`, Intel Xeon Platinum 8275CL Cascade Lake, microcode `0x05003901`, KSM off), with causal controls confirming that adding either `spec-ctrl=no-unpriv-mmio` or `tsx=0` flips Xen to `TSX-`, hides `RTM`, sets `RTM_ALWAYS_ABORT`, and makes `XBEGIN` unconditionally abort across PVH64, HVM64, and PV64 guests.
- `X44-0343-03` remains `blocked` because it requires a bare-metal Intel 6th-gen Skylake client CPU (`06-4e` or `06-5e`) running native Xen, which no available provider offers.

No fixes were written. Every nested VM on `aws` was stopped and removed, and `intlab` was returned to plain Ubuntu (`boot_id` `668e34e1-0048-4366-b30e-1b2c136f8889`, `logs/intlab-ubuntu-post-cleanup.log`) with `/srv/qubes-lab/xenbm/LOCK` removed.

## Lab host hardware checked

| Host | CPU | Family / Model / Stepping | Xen / KVM | KSM (`/sys/kernel/mm/ksm/run`) | Relevant features |
|---|---|---|---|---|---|
| `intlab` (`c5.metal`, bare metal) | Intel Xeon Platinum 8275CL (Cascade Lake) | `6 / 85 (0x55) / 7` (ucode `0x05003901`) | Bare-metal Xen `4.22.0` (`xenbm-release`, Qubes patches) + Ubuntu 24.04 `7.0.0-1021-aws` PV dom0 | `0` | `MDS_NO=1`, `TSX_CTRL=1`, `TAA_NO=0`, `FB_CLEAR=1`, `RTM=1` (usable under Xen), `GDS_CTRL=1`, `MSR 0x35 = 0x180030` (24 cores / 48 threads per socket, 2 sockets, HT enabled in firmware) |
| `aws` (`boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`) | Intel Xeon 6975P-C (Granite Rapids) | `6 / 173 (0xad) / 1` (ucode `0x01000434`) | Linux `7.0.0-1021-aws` KVM + `xenlab` (`xen44` 4.22.0, `xen43` 4.19.6) | `0` (and QEMU `mem-merge=off`) | `EIBRS=1`, `BHI_CTRL=1` (`CPUID(7,2):EDX[4]`), `BHI_NO=0`, `GDS_NO=1`, `MDS_NO=1`, `RTM=0`, `HLE=0`, `TSX_CTRL=0`, `FB_CLEAR=0`, `hypervisor=1` |
| `perf3bm` (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`) | Intel Xeon E-2386G (Rocket Lake) | `6 / 167 (0xa7) / 1` (ucode `0x66`) | `xen-hypervisor-4.19.6-7.fc41.x86_64` (bare metal) | `0` | `EIBRS=1`, `BHI_CTRL=0` (`BHB-Seq: SHORT`), `MDS_NO=1`, `FB_CLEAR=1`, `RTM=0`, `TSX_CTRL=0`, `GDS_CTRL=1` (`0xa7` is in Xen's 11-model GDS list) |
| `perf2bm` (`boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`) | Intel Xeon E-2386G (Rocket Lake) | `6 / 167 (0xa7) / 1` (ucode `0x66`) | `xen-hypervisor-4.19.6-9.fc41.x86_64` (bare metal) | `0` | Same CPU/microcode as `perf3bm` |
| `amd1bm` (`boot_id` `84cbc385-8dba-4510-a1cb-f7243acf8a93`) | AMD Ryzen 7 9700X (Zen 5) | `26 / 68 (0x44) / 0` | `xen-hypervisor-4.19.6-9.fc41.x86_64` (bare metal) | `0` | AMD CPU (all three leads are Intel-only) |

Raw host inventories: `logs/intlab-ubuntu-baseline.log`, `logs/host-hardware-check.log`, and `logs/baremetal-hardware-check.log`.

---

## X44-0343-01

LAB X44-0343-01: reproduced

`init_speculation_mitigations()` calls `init_shadow_spec_ctrl_state(get_cpu_info())` (`xen/arch/x86/spec_ctrl.c:2149` in `r44`, `:2280` in `r43`) before `bhi_calculations()` (`:2413` in `r44`, `:2546` in `r43`). On an Intel `eIBRS` + `BHI_CTRL` CPU without `BHI_NO`, `bhi_calculations()` adds `SPEC_CTRL_BHI_DIS_S` (`0x400`) to `default_xen_spec_ctrl` and turns off software BHB clearing (`BHB-Seq` and `BHB-entry`), so `xl dmesg` reports `BHI_DIS_S+`. Because nothing refreshes CPU 0's `struct cpu_info` afterwards, CPU 0 permanently keeps `cpu_info->xen_spec_ctrl = 0x00000003` (bit 10 `BHI_DIS_S` clear) while APs (CPUs 1–3) get `0x00000403` (bit 10 set). Every HVM/PVH VMExit and PV hypercall entry on CPU 0 therefore writes `0x00000003` into hardware `MSR_SPEC_CTRL` (clearing `BHI_DIS_S`), leaving Xen on CPU 0 with neither `BHI_DIS_S` nor software BHB clearing.

### Where it ran, versions, and KSM state

- **Host:** `aws` (`Intel(R) Xeon(R) 6975P-C`, Family 6, Model `0xad`, Stepping 1, microcode `0x01000434`, `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM `0`).
- **Why `libkvm_pass_bhi_ctrl.so` was used:** `aws`'s physical CPU (`CPUID(7,2):EDX = 0x10`) and Linux `7.0.0-1021-aws` KVM (`KVM_GET_SUPPORTED_CPUID` leaf `(7,2):EDX = 0x10`; `KVM_SET_MSRS`/`KVM_GET_MSRS` for `MSR_SPEC_CTRL = 0x403` returns `0x403`) both natively support `BHI_CTRL` and `MSR_SPEC_CTRL.BHI_DIS_S`. Ubuntu's `qemu-system-x86_64` `8.2.2` (`1:8.2.2+ds-0ubuntu1.20`) lacks bit 4 (`bhi-ctrl`) in its `FEAT_7_2_EDX` table, so `-cpu host` strips that bit when calling `KVM_SET_CPUID2`. `scripts/kvm_pass_bhi_ctrl.c` verifies `KVM_GET_SUPPORTED_CPUID` advertises `0x10` on `/dev/kvm` and preserves only that real host KVM bit in `KVM_SET_CPUID2`. No CPU feature is fabricated or spoofed.
- **VM configuration:** Throwaway qcow2 overlay backed by the read-only `xenlab` images `/srv/qubes-lab/xenlab/images/xen44.qcow2` and `xen43.qcow2`, 4 vCPUs, 8192 MiB (`-machine q35,accel=kvm,mem-merge=off -cpu host,+invtsc -smp 4 -m 8192 -mem-prealloc`).
- **KSM:** `aws` `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, lab dom0 `/sys/kernel/mm/ksm/run = 0` in every run.
- **Hypervisor and dom0 versions:**
  - `xen44` release (unmodified, 3 independent boots): `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:24:17 UTC 2026`, `build_id` `4d65352013e26a85327393fa0e6cd257e0600d1b` (built from `r44`, `RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`).
  - `xen44` debug (unmodified, 1 boot): `Xen version 4.22.0 ... debug=y Mon Dec 21 08:24:35 UTC 2026`, `build_id` `930a217ceee2de29a78de8cd4b6787ac827c89ee`.
  - `xen43` release (unmodified, 1 boot): `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:27:19 UTC 2026`, `build_id` `2b40b081744b307f192b91d250575de2a446fa9b` (built from `r43`, `RELEASE-4.19.6` + `release4.3` `60777e871b5a`).
  - `xen44` release + read-only `rdmsrl(MSR_SPEC_CTRL)` probe in `xen/common/kernel.c` (3 reboots, `spec_ctrl.c` untouched): `Xen version 4.22.0 ... debug=n Mon Dec 21 09:44:40 UTC 2026`, `build_id` `0a654c6aef60eba0da68a59170e3ad281d72ce10`.
  - dom0 kernel: `6.12.122+deb13-amd64` (Debian 13 PV dom0); Xen installed from source (no RPM; `xen_commandline`: `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`; built-in cmdline: `ept=exec-sp spec-ctrl=unpriv-mmio`).

### Commands

```bash
# On aws (working dir /srv/e2e/XL-042):
gcc -shared -fPIC -O2 -Wall -Wextra -Werror scripts/kvm_pass_bhi_ctrl.c \
    -o scripts/libkvm_pass_bhi_ctrl.so -ldl

# Part 1: 3 unmodified xen44 release boots + 1 xen44 debug boot + 1 unmodified xen43 release boot
# (reads default_xen_spec_ctrl and stack_base[0..3] -> struct cpu_info via QMP before/after pinned XTF guests)
bash scripts/run_unmod_bhi.sh

# Part 2: 3 reboots of xen44 release with read-only rdmsrl(MSR_SPEC_CTRL) probe in xen/common/kernel.c
# (spec_ctrl.c untouched), running XTF xl042-bhi-probe (HVM64, PVH64, PV64) pinned to CPUs 0..3
bash scripts/run_probe_bhi.sh
```

### Decisive lines, verbatim

**Part 1 — Unmodified `xen44` release (`logs/unmod-xen44-rel-1.log`, identical across `rel-1`, `rel-2`, `rel-3`, `dbg-1`, and `unmod-xen43-rel-1.log`):**

```text
(XEN) Built-in command line: ept=exec-sp spec-ctrl=unpriv-mmio
(XEN) [0000000304b67a6c] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:24:17 UTC 2026
(XEN) [000000030790d474] CPU Vendor: Intel, Family 6 (0x6), Model 173 (0xad), Stepping 1 (raw 000a06d1)
(XEN) [0000000308ccd62a] BSP microcode revision: 0x01000434
(XEN) [00000003495a1e9c] Speculative mitigation facilities:
(XEN) [000000034a0da650]   Hardware hints: RDCL_NO EIBRS SKIP_L1DFL MDS_NO SBDR_SSDP_NO FBSDP_NO PSDP_NO PBRSB_NO GDS_NO
(XEN) [000000034b78a1d4]   Hardware features: IBPB IBRS STIBP SSBD L1D_FLUSH MD_CLEAR
(XEN) [000000034e11671e]   Xen settings: BTI-Thunk: JMP, SPEC_CTRL: IBRS+ STIBP+ SSBD- BHI_DIS_S+, Other: IBPB-ctxt BRANCH_HARDEN
(XEN) [000000034f97ecc4]   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB
(XEN) [0000000350963654]   Support for PV VMs: MSR_SPEC_CTRL
```

QMP memory inspection of unmodified Xen (`default_xen_spec_ctrl`, `default_scf`, and `stack_base[0..3]` -> `struct cpu_info` using symbol addresses/offsets from `/usr/lib/debug/xen-syms-4.22.0`), after running pinned HVM64, PVH64, and PV64 XTF guests:

```text
default_xen_spec_ctrl=0x00000403 (BHI_DIS_S=1) default_scf=0x06
cpu=0 stack_base=0xffff830278e78000 cpu_info=0xffff830278e7ff08 processor_id=0 xen_spec_ctrl=0x00000003 (BHI_DIS_S=0) shadow_spec_ctrl=0x00000000 last_spec_ctrl=0x00000403 scf=0x07
cpu=1 stack_base=0xffff830278e20000 cpu_info=0xffff830278e27f08 processor_id=1 xen_spec_ctrl=0x00000403 (BHI_DIS_S=1) shadow_spec_ctrl=0x00000000 last_spec_ctrl=0x00000403 scf=0x07
cpu=2 stack_base=0xffff830278e10000 cpu_info=0xffff830278e17f08 processor_id=2 xen_spec_ctrl=0x00000403 (BHI_DIS_S=1) shadow_spec_ctrl=0x00000000 last_spec_ctrl=0x00000403 scf=0x07
cpu=3 stack_base=0xffff830278e00000 cpu_info=0xffff830278e07f08 processor_id=3 xen_spec_ctrl=0x00000403 (BHI_DIS_S=1) shadow_spec_ctrl=0x00000000 last_spec_ctrl=0x00000403 scf=0x07
```

**Part 2 — Direct live hardware `rdmsrl(MSR_SPEC_CTRL)` right after guest VMExit / PV hypercall entry (`logs/probe-xen44-rel-run1.log`, identical across `run1`, `run2`, `run3`; `d1/d4/d7/d10` = HVM64, `d2/d5/d8/d11` = PVH64, `d3/d6/d9/d12` = PV64):**

```text
(XEN) [   14.832561] XL042_RDMSR dom=d1 mode=HVM cpu=0 rdmsr_spec_ctrl=0x00000003 cpu_info_xen_spec_ctrl=0x00000003 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   14.979291] XL042_RDMSR dom=d2 mode=HVM cpu=0 rdmsr_spec_ctrl=0x00000003 cpu_info_xen_spec_ctrl=0x00000003 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   15.034662] XL042_RDMSR dom=d3 mode=PV cpu=0 rdmsr_spec_ctrl=0x00000003 cpu_info_xen_spec_ctrl=0x00000003 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   15.464412] XL042_RDMSR dom=d4 mode=HVM cpu=1 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   15.609775] XL042_RDMSR dom=d5 mode=HVM cpu=1 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   15.663114] XL042_RDMSR dom=d6 mode=PV cpu=1 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   16.093798] XL042_RDMSR dom=d7 mode=HVM cpu=2 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   16.246287] XL042_RDMSR dom=d8 mode=HVM cpu=2 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   16.300329] XL042_RDMSR dom=d9 mode=PV cpu=2 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   16.724883] XL042_RDMSR dom=d10 mode=HVM cpu=3 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   16.872861] XL042_RDMSR dom=d11 mode=HVM cpu=3 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   16.927041] XL042_RDMSR dom=d12 mode=PV cpu=3 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
```

### Summary of all runs

| Run | Image / Build | dom0 `boot_id` | `default_xen_spec_ctrl` | CPU 0 (`xen_spec_ctrl` / `rdmsr`) | CPUs 1–3 (`xen_spec_ctrl` / `rdmsr`) | Normal-use XTF guests |
|---|---|---|---|---|---|---|
| `unmod-xen44-rel-1` | `xen44` release (unmod) | `42b7952b` | `0x00000403` | `0x00000003` (QMP) | `0x00000403` (QMP) | 6/6 `SUCCESS` (HVM64/PVH64/PV64 on CPU 0, 1) |
| `unmod-xen44-rel-2` | `xen44` release (unmod) | `e9dc18b9` | `0x00000403` | `0x00000003` (QMP) | `0x00000403` (QMP) | 6/6 `SUCCESS` |
| `unmod-xen44-rel-3` | `xen44` release (unmod) | `7310dbaf` | `0x00000403` | `0x00000003` (QMP) | `0x00000403` (QMP) | 6/6 `SUCCESS` |
| `unmod-xen44-dbg-1` | `xen44` debug (unmod) | `0aa7a6aa` | `0x00000403` | `0x00000003` (QMP) | `0x00000403` (QMP) | 6/6 `SUCCESS` |
| `unmod-xen43-rel-1` | `xen43` release (unmod) | `6d30dda9` | `0x00000403` | `0x00000003` (QMP) | `0x00000403` (QMP) | 6/6 `SUCCESS` |
| `probe-xen44-rel-run1` | `xen44` release + read-only `rdmsrl` probe | `29aceb8e` | `0x00000403` | `0x00000003` / `0x00000003` | `0x00000403` / `0x00000403` | 12/12 `SUCCESS` (`rc=0 extra=.0`) |
| `probe-xen44-rel-run2` | `xen44` release + read-only `rdmsrl` probe | `ceb9cd78` | `0x00000403` | `0x00000003` / `0x00000003` | `0x00000403` / `0x00000403` | 12/12 `SUCCESS` (`rc=0 extra=.0`) |
| `probe-xen44-rel-run3` | `xen44` release + read-only `rdmsrl` probe | `29d89803` | `0x00000403` | `0x00000003` / `0x00000003` | `0x00000403` / `0x00000403` | 12/12 `SUCCESS` (`rc=0 extra=.0`) |

### Normal-use check

On every unmodified boot, HVM64, PVH64, and PV64 XTF domains (`test-hvm64-example`, `test-pv64-example`) pinned to CPU 0 and CPU 1 booted and exited with `Test result: SUCCESS`. On every probe boot, `xl042-bhi-probe` ran as HVM64, PVH64, and PV64 across CPUs 0–3, returned `XENVER_extraversion rc=0 extra=.0` and `Test result: SUCCESS` on all 12/12 runs per boot, and showed the expected normal mitigation state (`rdmsr_spec_ctrl=0x00000403`, `BHI_DIS_S=1`) on APs CPUs 1–3.

### Evidence tier and limits

- **Part 1:** Live run of unmodified shipped `xen44` (`4.22.0` release x3, debug x1) and `xen43` (`4.19.6` release x1) hypervisors in a nested KVM VM on `aws` (`Intel Xeon 6975P-C` Granite Rapids, `BHI_CTRL=1` preserved from host KVM via `libkvm_pass_bhi_ctrl.so`, KSM off), inspected externally via QMP memory reads with exact `xen-syms` offsets.
- **Part 2:** Live run of `xen44` (`4.22.0` release x3) with a read-only `rdmsrl(MSR_SPEC_CTRL)` diagnostic `printk` in `xen/common/kernel.c` (`spec_ctrl.c` untouched), proving hardware `MSR_SPEC_CTRL` drops bit 10 (`BHI_DIS_S`) on CPU 0 immediately after HVM64, PVH64, and PV64 guest entries while APs keep bit 10 set.
- **Not shown:** No bare-metal `BHI_CTRL` host was tested (the bare-metal Intel hosts `perf3bm`/`perf2bm` are Rocket Lake `0xa7` without `BHI_CTRL`), and no microarchitectural BHI secret-leak exploit was written or run.

### Commands for another lane to test a fix

Copy `scripts/` to `/srv/e2e/<LANE>/scripts/` on `aws`, compile `libkvm_pass_bhi_ctrl.so`, install the fixed hypervisor (`xen-4.22.0.gz` and matching `/usr/lib/debug/xen-syms-4.22.0`) inside the VM, reboot, and run `qmp_read_xen_spec_ctrl.py` (or `run_probe_bhi.sh` with the fix applied on top of `/usr/src/xen-4.22.0`). After a fix, `cpu=0` reports `xen_spec_ctrl=0x00000403 (BHI_DIS_S=1)` via QMP and `XL042_RDMSR ... cpu=0 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403` for HVM64, PVH64, and PV64 entries, matching CPUs 1–3.

---

## X44-0343-02

LAB X44-0343-02: reproduced

Under Qubes defaults (`CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` built into Xen, `smt=off` on the boot command line, and no explicit `tsx=` option), unmodified Xen 4.22.0 on bare-metal Cascade Lake silicon (`MDS_NO=1`, `TSX_CTRL=1`, `TAA_NO=0`, `FB_CLEAR=1`, BIOS HT enabled) sets `opt_verw_mmio = true` (`spec_ctrl.c:2274-2275`, `r43:2409-2410`) and therefore forces `X86_FEATURE_SC_VERW_IDLE` (`:2311-2314`, `r43:2447-2450`) even though `opt_verw_pv == 0` and `opt_verw_hvm == 0` (`:2291-2298`). The TAA guard at `spec_ctrl.c:2377-2383` (`r43:2510-2516`) checks `(hw_smt_enabled && opt_smt) || !boot_cpu_has(X86_FEATURE_SC_VERW_IDLE)`. With `smt=off` and MMIO-derived `SC_VERW_IDLE`, both terms are false, so Xen skips `opt_tsx = 0; tsx_init();` and leaves `TSX+` enabled. `Support for HVM VMs:` and `Support for PV VMs:` omit `VERW` (so non-IOMMU guests receive `d->arch.scf & SCF_verw == 0` in `spec_ctrl_init_domain()` at `:1851-1861`), while guest default CPUID policies expose `RTM` (`rtm=1`, `rtm-always-abort=0`) and hardware `XBEGIN`/`XEND` transactions commit in non-passthrough PVH64, HVM64, and PV64 guests.

### Where it ran, versions, and KSM state

- **Host:** `intlab` (bare-metal AWS `c5.metal`, `Intel(R) Xeon(R) Platinum 8275CL CPU @ 3.00GHz`, Family 6, Model 85 / `0x55`, Stepping 7, raw CPUID `00050657`, microcode `0x05003901`, 2 sockets x 24 cores x 2 hardware threads = 96 threads).
- **Plain Ubuntu hardware baseline (`logs/intlab-ubuntu-baseline.log`, `boot_id` `e6dbaa81-8842-416d-a864-4c5f98251cb3`, kernel `7.0.0-1021-aws`, KSM `0`):**
  - `MSR 0x35` (`MSR_INTEL_CORE_THREAD_COUNT`): `0x180030` across all 96 threads (24 cores / 48 threads per socket -> BIOS HT active, so Xen's `check_smt_enabled()` returns `true`).
  - `MSR 0x8b`: `0x05003901` across all 96 threads.
  - `MSR 0x10a` (`IA32_ARCH_CAPABILITIES`): `0x0a0aacab` (`MDS_NO=1`, `TSX_CTRL=1`, `TAA_NO=0`, `FB_CLEAR=1`).
  - `MSR 0x122` (`IA32_TSX_CTRL`): `0x3` under plain Ubuntu (`tsx_async_abort`: `Mitigation: TSX disabled`); `MSR 0x123` (`IA32_MCU_OPT_CTRL`): `0x10`.
- **Hypervisor and dom0 versions:**
  - Unmodified stock `xenbm-release` (`/boot/xen-4.22.0.gz`, SHA-256 `857de622811bce86d4824dabc616f3027cb2c16e714a23d9105af16ea4502032`, matching `/srv/qubes-lab/xenbm/stock/xen-4.22.0.gz`):
    `Xen version 4.22.0 (<email>) (gcc (Ubuntu 14.2.0-4ubuntu2~24.04.2) 14.2.0) debug=n Mon Dec 21 11:07:33 UTC 2026`, `build_id` `aa41c989ad116e0d9728218114de8e6302bf108e`, scheduler `credit2`, built from `r44` (`RELEASE-4.22.0` + `qubes-vmm-xen` `main`) with a `.config` identical to the kit's `xen44` release build.
  - dom0: Ubuntu 24.04 with Linux `7.0.0-1021-aws` PV dom0 (`16384M`, 48 vCPUs; Xen built from source, no RPM).
  - Built-in Xen command line: `ept=exec-sp spec-ctrl=unpriv-mmio`.
  - Base Xen command line (`xl info`): `placeholder console=com1 com1=115200,8n1,0xe9c00000,0,8f:00.0 console_timestamps=boot loglvl=all guest_loglvl=all dom0_mem=16384M,max:16384M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096` (plus `spec-ctrl=no-unpriv-mmio` on Control 1 and `tsx=0` on Control 2 via one-shot `xenbm_next_args`).
- **KSM:** `/sys/kernel/mm/ksm/run = 0` on `intlab` in plain Ubuntu and in every Xen boot.
- **Differences from a full Qubes OS dom0 (per `/srv/qubes-lab/xenbm/README.md`):** dom0 is Ubuntu 24.04 (`7.0.0-1021-aws`) with `xl` rather than Qubes dom0 with libvirt/`qubesd`; HVM device models run in dom0 rather than stubdomains (PVH64 and PV64 tests use no device model, and all three domain types were tested without PCI passthrough/IOMMU); Xen was compiled with Ubuntu GCC 14.2.0 instead of Fedora GCC 14.3.1 using the identical Qubes `.config`. None of these affect Xen's boot-time `init_speculation_mitigations()`, `tsx_init()`, `cpu-policy.c`, or `spec_ctrl_init_domain()`.

### Commands

```bash
# Acquire xenbm lock on intlab, verify 0 kit VMs running, then run each one-shot GRUB boot:
# Stock Qubes defaults (3 independent boots: stock-boot1, stock-boot2, stock-boot3):
ssh intlab 'sudo grub-editenv /boot/grub/grubenv unset xenbm_next_args || true; sudo grub-reboot xenbm-release && sudo systemctl reboot'

# Control 1 (disabling only Qubes built-in spec-ctrl=unpriv-mmio; smt=off unchanged, no tsx=):
ssh intlab "sudo grub-editenv /boot/grub/grubenv set 'xenbm_next_args=spec-ctrl=no-unpriv-mmio' && sudo grub-reboot xenbm-release && sudo systemctl reboot"

# Control 2 (explicit tsx=0 with built-in spec-ctrl=unpriv-mmio still active):
ssh intlab "sudo grub-editenv /boot/grub/grubenv set 'xenbm_next_args=tsx=0' && sudo grub-reboot xenbm-release && sudo systemctl reboot"

# On each Xen boot (script saved as scripts/run_taa_tsx_test.sh):
# Records xl info, xl dmesg, xen-cpuid -v, xl list -l on a paused non-passthrough PVH64 domain,
# runs stock XTF rtm-check 3x each in PVH64, HVM64, and PV64 (no passthrough / no IOMMU),
# and runs stock XTF example in PVH64, HVM64, and PV64 as normal-use checks.
bash scripts/run_taa_tsx_test.sh <tag> /tmp/xl042-out
```

### Decisive lines, verbatim

**Stock Qubes defaults — unmodified `xenbm-release` (`logs/intlab-xen44-stock-boot1.log`, identical across `stock-boot1`, `stock-boot2`, and `stock-boot3`):**

```text
(XEN) Built-in command line: ept=exec-sp spec-ctrl=unpriv-mmio
(XEN) [000000ffff5554f8] Xen version 4.22.0 (<email>) (gcc (Ubuntu 14.2.0-4ubuntu2~24.04.2) 14.2.0) debug=n Mon Dec 21 11:07:33 UTC 2026
(XEN) [0000010000389798] CPU Vendor: Intel, Family 6 (0x6), Model 85 (0x55), Stepping 7 (raw 00050657)
(XEN) [00000100008fbed6] BSP microcode revision: 0x05003901
(XEN) [00000100014ea90e] Command line: placeholder console=com1 com1=115200,8n1,0xe9c00000,0,8f:00.0 console_timestamps=boot loglvl=all guest_loglvl=all dom0_mem=16384M,max:16384M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
(XEN) [00000100dae4103e] Speculative mitigation facilities:
(XEN) [00000100db16bfac]   Hardware hints: RDCL_NO EIBRS RRSBA SKIP_L1DFL MDS_NO SBDR_SSDP_NO PSDP_NO FB_CLEAR RFDS_NO
(XEN) [00000100db7a0c1a]   Hardware features: IBPB IBRS STIBP SSBD L1D_FLUSH MD_CLEAR TSX_CTRL GDS_CTRL
(XEN) [00000100dc418cb6]   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- TSX+, Other: IBPB-ctxt VERW BRANCH_HARDEN
(XEN) [00000100dcba8362]   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB BHB-entry
(XEN) [00000100dd09dacc]   Support for PV VMs: MSR_SPEC_CTRL BHB-entry
(XEN) [    6.490139] Brought up 48 CPUs
(XEN) [    6.490886] Parked 48 CPUs
```

`xen-cpuid -v` Dynamic policies (stock Qubes defaults, `logs/intlab-xen44-stock-boot1-xen-cpuid.log`):

```text
PV Default                      1fc9cbf5:f6d83203:28100800:00000121:00000007:d08f0b29:00000800:00000000:00001000:ac000400:...
  [05] CPUID 0x00000007:0.ebx   fsgsbase bmi1 avx2 bmi2 erms rtm avx512f avx512dq rdseed adx clflushopt avx512cd avx512bw avx512vl
  [09] CPUID 0x00000007:0.edx   md-clear ibrsb stibp arch-caps ssbd
HVM Default                     1fcbfbff:f7fa3203:2c100800:00000121:0000000f:d09f0fab:00000808:00000000:00101000:bc000400:...
  [05] CPUID 0x00000007:0.ebx   fsgsbase tsc-adjust bmi1 avx2 smep bmi2 erms invpcid rtm avx512f avx512dq rdseed adx smap clflushopt avx512cd avx512bw avx512vl
  [09] CPUID 0x00000007:0.edx   md-clear ibrsb stibp l1d-flush arch-caps ssbd
```

Stock XTF `rtm-check` in non-passthrough PVH64, HVM64, and PV64 guests (`logs/intlab-xen44-stock-boot1.log`, identical across all 9 guest runs on each of the 3 stock boots):

```text
--- guest xl042-rtm-pvh64-1 ---
[2026-12-21 12:57:24] --- Xen Test Framework ---
[2026-12-21 12:57:24] Environment: HVM 64bit (Long mode 4 levels)
[2026-12-21 12:57:24] Test RTM behaviour
[2026-12-21 12:57:24] CPUID: HLE 0, RTM 1, RTM_ALWAYS_ABORT 0
[2026-12-21 12:57:24] RTM usable
[2026-12-21 12:57:24] Test result: SUCCESS
--- guest xl042-rtm-hvm64-1 ---
[2026-12-21 12:57:26] CPUID: HLE 0, RTM 1, RTM_ALWAYS_ABORT 0
[2026-12-21 12:57:26] RTM usable
[2026-12-21 12:57:26] Test result: SUCCESS
--- guest xl042-rtm-pv64-1 ---
[2026-12-21 12:57:27] Environment: PV 64bit (Long mode 4 levels)
[2026-12-21 12:57:27] CPUID: HLE 0, RTM 1, RTM_ALWAYS_ABORT 0
[2026-12-21 12:57:27] RTM usable
[2026-12-21 12:57:27] Test result: SUCCESS
```

**Control 1 — Causal isolation: adding only `spec-ctrl=no-unpriv-mmio` (still `smt=off`, no `tsx=` option; `logs/intlab-xen44-ctrl-no-unpriv-mmio.log`):**

```text
(XEN) Built-in command line: ept=exec-sp spec-ctrl=unpriv-mmio
(XEN) [000001001319c25c] Command line: ... ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 spec-ctrl=no-unpriv-mmio
(XEN) [00000100ed7e4b34]   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- TSX-, Other: IBPB-ctxt BRANCH_HARDEN
(XEN) [00000100edf1e8b8]   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB BHB-entry
(XEN) [00000100ee41014a]   Support for PV VMs: MSR_SPEC_CTRL BHB-entry
```

`xen-cpuid -v` and PVH64/HVM64/PV64 `rtm-check` under `spec-ctrl=no-unpriv-mmio`:

```text
PV Default                      ...:d08f0329:... :ac000c00:...   (rtm cleared, rtm-always-abort set)
HVM Default                     ...:d09f07ab:... :bc000c00:...   (rtm cleared, rtm-always-abort set)
--- guest xl042-rtm-pvh64-1 ---
[2026-12-21 13:12:56] CPUID: HLE 0, RTM 0, RTM_ALWAYS_ABORT 1
[2026-12-21 13:12:56] RTM always aborting
[2026-12-21 13:12:56] Test result: SUCCESS
```

Notice that `VERW` disappeared from `Xen settings: Other:` when `spec-ctrl=no-unpriv-mmio` was set, proving that the `VERW` token on stock boots came solely from `opt_verw_mmio` (`spec_ctrl.c:622-624`), and removing `opt_verw_mmio` alone caused Xen's TAA check to automatically disable TSX (`TSX-`).

**Control 2 — Explicit `tsx=0` with built-in `spec-ctrl=unpriv-mmio` still active (`logs/intlab-xen44-ctrl-tsx0.log`):**

```text
(XEN) [000000ff87242b7c] Command line: ... ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 tsx=0
(XEN) [0000010062711966]   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- TSX-, Other: IBPB-ctxt VERW BRANCH_HARDEN
(XEN) [0000010062e9a47e]   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB BHB-entry
(XEN) [000001006338ce64]   Support for PV VMs: MSR_SPEC_CTRL BHB-entry
--- guest xl042-rtm-pvh64-1 ---
[2026-12-21 13:28:24] CPUID: HLE 0, RTM 0, RTM_ALWAYS_ABORT 1
[2026-12-21 13:28:24] RTM always aborting
[2026-12-21 13:28:24] Test result: SUCCESS
```

### Summary of all `intlab` runs

| Run | Extra Xen args | dom0 `boot_id` | KSM | `Xen settings:` (`TSX` / `Other`) | `HVM/PV Support` `VERW` | `PV`/`HVM Default` `7b0` & `7d0` | `rtm-check` (PVH64 / HVM64 / PV64, 3x each) | Normal-use `example` (PVH64 / HVM64 / PV64) |
|---|---|---|---|---|---|---|---|---|
| `intlab-xen44-stock-boot1` | none (stock Qubes defaults) | `fa761e13` | `0` | `TSX+` / `IBPB-ctxt VERW BRANCH_HARDEN` | absent / absent | `d08f0b29`/`ac000400`, `d09f0fab`/`bc000400` (`rtm=1`) | 9/9 `RTM usable` (`HLE 0, RTM 1, RTM_ALWAYS_ABORT 0`) | 3/3 `SUCCESS` |
| `intlab-xen44-ctrl-no-unpriv-mmio` | `spec-ctrl=no-unpriv-mmio` | `3ffa2c7e` | `0` | `TSX-` / `IBPB-ctxt BRANCH_HARDEN` | absent / absent | `d08f0329`/`ac000c00`, `d09f07ab`/`bc000c00` (`rtm=0, rtm-always-abort=1`) | 9/9 `RTM always aborting` (`HLE 0, RTM 0, RTM_ALWAYS_ABORT 1`) | 3/3 `SUCCESS` |
| `intlab-xen44-ctrl-tsx0` | `tsx=0` | `51308209` | `0` | `TSX-` / `IBPB-ctxt VERW BRANCH_HARDEN` | absent / absent | `d08f0329`/`ac000c00`, `d09f07ab`/`bc000c00` (`rtm=0, rtm-always-abort=1`) | 9/9 `RTM always aborting` (`HLE 0, RTM 0, RTM_ALWAYS_ABORT 1`) | 3/3 `SUCCESS` |
| `intlab-xen44-stock-boot2` | none (stock Qubes defaults) | `f347d48f` | `0` | `TSX+` / `IBPB-ctxt VERW BRANCH_HARDEN` | absent / absent | `d08f0b29`/`ac000400`, `d09f0fab`/`bc000400` (`rtm=1`) | 9/9 `RTM usable` (`HLE 0, RTM 1, RTM_ALWAYS_ABORT 0`) | 3/3 `SUCCESS` |
| `intlab-xen44-stock-boot3` | none (stock Qubes defaults) | `8b0ee014` | `0` | `TSX+` / `IBPB-ctxt VERW BRANCH_HARDEN` | absent / absent | `d08f0b29`/`ac000400`, `d09f0fab`/`bc000400` (`rtm=1`) | 9/9 `RTM usable` (`HLE 0, RTM 1, RTM_ALWAYS_ABORT 0`) | 3/3 `SUCCESS` |

### Normal-use check

On every Xen boot (all 3 stock boots and both controls), stock XTF `example` ran cleanly as PVH64, HVM64, and PV64 (`Hello World`, `Test result: SUCCESS`, 3/3 per boot), all four Xen services (`xenstored`, `xenconsoled`, `xen-init-dom0`, `xen-qemu-dom0-disk-backend`) were `active`, `systemctl --failed` was empty (`0`), and only `Domain-0` remained in `xl list` afterward.

### Evidence tier and limits

- **Tier:** Live bare-metal execution of unmodified Qubes-patched Xen `4.22.0` (`xenbm-release`, KSM off) on real Intel Cascade Lake silicon (`06-55-07`, ucode `0x05003901`, `MDS_NO=1`, `TSX_CTRL=1`, `TAA_NO=0`, `FB_CLEAR=1`, BIOS HT enabled) with real hardware `XBEGIN`/`XEND` execution in non-passthrough PVH64, HVM64, and PV64 XTF guests, plus two single-variable causal controls (`spec-ctrl=no-unpriv-mmio` and `tsx=0`).
- **Not shown:** No microarchitectural TAA secret-extraction exploit was written or run; `r43` (`Xen 4.19.6`) was not booted on `intlab` (`r43` has the identical code at `xen/arch/x86/spec_ctrl.c:2447-2450` and `:2510-2516`), and the test ran on bare-metal Ubuntu PV dom0 + `xl` rather than full Qubes dom0 + `qubesd`/libvirt.

### Commands for another lane to test a fix

On `intlab` (with `/srv/qubes-lab/xenbm/LOCK` acquired and 0 running kit VMs), apply the patch to `/srv/qubes-lab/xenbm/src/xen-4.22.0`, build and install `/boot/xen-4.22.0.gz` per `/srv/qubes-lab/xenbm/README.md`, reboot once into `xenbm-release` with no extra `xenbm_next_args` (keeping built-in `spec-ctrl=unpriv-mmio` and `smt=off`, no `tsx=`), and run:

```bash
bash scripts/run_taa_tsx_test.sh post-fix /tmp/xl042-out
```

After a fix (while built-in `spec-ctrl=unpriv-mmio` and `smt=off` remain active and no `tsx=` option is passed), `xl dmesg` reports `SPEC_CTRL: ... TSX-, Other: IBPB-ctxt VERW BRANCH_HARDEN`, `xen-cpuid -v` clears `rtm` and sets `rtm-always-abort` in `PV Default` and `HVM Default`, and PVH64, HVM64, and PV64 `rtm-check` report `CPUID: HLE 0, RTM 0, RTM_ALWAYS_ABORT 1` and `RTM always aborting`. Restore `/srv/qubes-lab/xenbm/stock/xen-4.22.0.gz`, reverse the patch, reboot back to plain Ubuntu, and remove `/srv/qubes-lab/xenbm/LOCK`.

---

## X44-0343-03

LAB X44-0343-03: blocked hardware (bare-metal Intel 6th-gen Skylake client CPU, Family 6 Model 0x4e or 0x5e, running native Xen — no provider we use offers one)

HARDWARE-NEEDED X44-0343-03: Bare-metal Intel 6th-gen Core / Xeon E3 v5 Skylake client host (Family 6, Model `0x4e` or `0x5e`, e.g. Core i5/i7-6xxx or Xeon E3-12xx v5) running native Xen (no `CPUID.1:ECX[31]` hypervisor bit), with AVX/AVX2 and Intel's final pre-GDS microcode (e.g. rev `0xf0`) lacking both `GDS_CTRL` and `GDS_NO`.

### Why none of the available hosts can run this test

In `xen/arch/x86/spec_ctrl.c:1559-1578` (`r44`; `:1687-1709` in `r43`), `cpu_has_gds()` falls through to `default: return cpu_has_hypervisor;` for any Intel Family 6 model omitted from its 11-model list (`0x55`, `0x6a`, `0x6c`, `0x7e`, `0x8c`, `0x8d`, `0x8e`, `0x9e`, `0xa5`, `0xa6`, `0xa7`). As `XV-044/VERIFY.md` specifies, a standard nested VM cannot demonstrate this lead because `cpu_has_hypervisor` is true there, and the test requires a Skylake client CPU (`06-4e` or `06-5e`) running native Xen, which no provider we use offers:

- **`intlab`** (`Intel Xeon Platinum 8275CL`, Cascade Lake `06-55-07`, ucode `0x05003901`, KSM `0`): bare metal, but Model `0x55` is explicitly in `cpu_has_gds()`'s 11-model list and has `GDS_CTRL` microcode (`Hardware features: ... GDS_CTRL`).
- **`aws`** (`Intel Xeon 6975P-C`, Granite Rapids `06-ad-01`, KSM `0`): virtualised KVM guest (`hypervisor=1`) on Granite Rapids with `GDS_NO=1` (`gather_data_sampling: Not affected`).
- **`perf3bm` and `perf2bm`** (`Intel Xeon E-2386G`, Rocket Lake `06-a7-01`, ucode `0x66`, KSM `0`): bare metal, but Model `0xa7` is explicitly in `cpu_has_gds()`'s 11-model list and has `GDS_CTRL` microcode (`Hardware features: ... GDS_CTRL`).
- **`amd1bm`** (`AMD Ryzen 7 9700X`, Zen 5 `1a-44-00`, KSM `0`): AMD CPU.

Per lane rules and the orchestrator's resume note, no weaker spoofed-CPUID test was substituted. Raw host logs: `logs/intlab-ubuntu-baseline.log`, `logs/host-hardware-check.log`, and `logs/baremetal-hardware-check.log`.

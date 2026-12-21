# XL-042 lab results: X44-0343-01, X44-0343-02, X44-0343-03

One lead (`X44-0343-01`) reproduced 3/3 times on unmodified `xen44` (`Xen 4.22.0` release, plus `xen44` debug and unmodified `xen43` `Xen 4.19.6` release) and 3/3 times with a direct read-only hardware `rdmsrl(MSR_SPEC_CTRL)` probe after HVM64, PVH64, and PV64 guest entries on `aws` (real Intel Granite Rapids `BHI_CTRL` hardware). The other two leads (`X44-0343-02` and `X44-0343-03`) require Intel CPU platforms that none of the lab hosts possess and are recorded as `blocked` with `HARDWARE-NEEDED`.

No fixes were written. Every VM and disk overlay created by this lane was stopped and removed.

## Lab host hardware checked

| Host | CPU | Family / Model / Stepping | Xen / KVM | KSM (`/sys/kernel/mm/ksm/run`) | Relevant features |
|---|---|---|---|---|---|
| `aws` (`boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`) | Intel Xeon 6975P-C (Granite Rapids) | `6 / 173 (0xad) / 1` (ucode `0x01000434`) | Linux `7.0.0-1021-aws` KVM + `xenlab` (`xen44` 4.22.0, `xen43` 4.19.6) | `0` (and QEMU `mem-merge=off`) | `EIBRS=1`, `BHI_CTRL=1` (`CPUID(7,2):EDX[4]`), `BHI_NO=0`, `GDS_NO=1`, `MDS_NO=1`, `RTM=0`, `HLE=0`, `TSX_CTRL=0`, `FB_CLEAR=0`, `hypervisor=1` |
| `perf3bm` (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`) | Intel Xeon E-2386G (Rocket Lake) | `6 / 167 (0xa7) / 1` (ucode `0x66`) | `xen-hypervisor-4.19.6-7.fc41.x86_64` (bare metal) | `0` | `EIBRS=1`, `BHI_CTRL=0` (`BHB-Seq: SHORT`), `MDS_NO=1`, `FB_CLEAR=1`, `RTM=0`, `TSX_CTRL=0`, `GDS_CTRL=1` (and `0xa7` is in Xen's 11-model GDS list) |
| `perf2bm` (`boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`) | Intel Xeon E-2386G (Rocket Lake) | `6 / 167 (0xa7) / 1` (ucode `0x66`) | `xen-hypervisor-4.19.6-9.fc41.x86_64` (bare metal) | `0` | Same CPU/microcode as `perf3bm` |
| `amd1bm` (`boot_id` `84cbc385-8dba-4510-a1cb-f7243acf8a93`) | AMD Ryzen 7 9700X (Zen 5) | `26 / 68 (0x44) / 0` | `xen-hypervisor-4.19.6-9.fc41.x86_64` (bare metal) | `0` | AMD CPU (all three leads are Intel-only) |

Raw host inventories: `logs/host-hardware-check.log` and `logs/baremetal-hardware-check.log`.

---

## LAB X44-0343-01: reproduced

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

## LAB X44-0343-02: blocked hardware (Intel TAA-vulnerable CPU with usable TSX/RTM, TSX_CTRL, MDS_NO, FB_CLEAR, !TAA_NO, !RTM_ALWAYS_ABORT, and BIOS SMT/HT enabled)

HARDWARE-NEEDED X44-0343-02: Intel bare-metal (or KVM host with matching CPU passthrough) TAA-vulnerable CPU with usable TSX/RTM (`CPUID.7.0:EBX[11]=1`, `RTM_ALWAYS_ABORT=0`), `MSR_IA32_ARCH_CAPABILITIES` bits `MDS_NO` (5), `TSX_CTRL` (7), and `FB_CLEAR` (17) set with `TAA_NO` (8) clear, and BIOS Hyper-Threading enabled (`hw_smt_enabled=true`), e.g. Cascade Lake SP/W/X (`06-55-06`/`07`) or Cooper Lake (`06-55-0b`) with microcode exposing `TSX_CTRL` + `FB_CLEAR` without forcing TSX aborts.

### Why none of the available hosts can run this test

The verifier's decisive observation requires real TSX/RTM (`XBEGIN`/`XEND` committing in a PVH guest without passthrough under stock `smt=off` + built-in `spec-ctrl=unpriv-mmio`, and aborting under `tsx=0` or `spec-ctrl=no-unpriv-mmio`) together with `MSR_IA32_ARCH_CAPABILITIES` exposing `MDS_NO`, `TSX_CTRL`, and `FB_CLEAR` without `TAA_NO`:

- **`aws`** (`Intel Xeon 6975P-C`, Granite Rapids `06-ad-01`, KSM `0`): `KVM_GET_SUPPORTED_CPUID(7,0)` has `ebx=0xf1bf27eb` (`hle=0`, `rtm=0`); `KVM_MSR_IA32_ARCH_CAPABILITIES(0x10a) = 0x400000000d08e06b` (`TSX_CTRL=0`, `FB_CLEAR=0`, `TAA_NO=0`, `MDS_NO=1`, `tsx_async_abort: Not affected`). Probing QEMU KVM with `-cpu Cascadelake-Server-v2,+rtm,+hle,+tsx-ctrl,+mds-no,-taa-no,+fb-clear,+vmx` fails to expose all four required features:

```text
qemu-system-x86_64: warning: host doesn't support requested feature: CPUID.07H:EBX.hle [bit 4]
qemu-system-x86_64: warning: host doesn't support requested feature: CPUID.07H:EBX.rtm [bit 11]
qemu-system-x86_64: warning: host doesn't support requested feature: MSR(10AH).tsx-ctrl [bit 7]
qemu-system-x86_64: warning: host doesn't support requested feature: MSR(10AH).fb-clear [bit 17]
```

- **`perf3bm` and `perf2bm`** (`Intel Xeon E-2386G`, Rocket Lake `06-a7-01`, ucode `0x66`, KSM `0`): bare metal, `Hardware hints: RDCL_NO EIBRS SKIP_L1DFL MDS_NO SBDR_SSDP_NO FB_CLEAR RFDS_NO` — no `TSX_CTRL`, no `RTM`, `tsx_async_abort: Not affected`.
- **`amd1bm`** (`AMD Ryzen 7 9700X`, Zen 5 `1a-44-00`, KSM `0`): AMD CPU.

Per lane rules, no weaker synthetic/TCG test was substituted. Raw probe logs: `logs/host-hardware-check.log` and `logs/baremetal-hardware-check.log`.

---

## LAB X44-0343-03: blocked hardware (bare-metal Intel 6th-gen Skylake client CPU, Family 6 Model 0x4e or 0x5e, with AVX/AVX2 and pre-GDS microcode lacking GDS_CTRL and GDS_NO)

HARDWARE-NEEDED X44-0343-03: Bare-metal Intel 6th-gen Core / Xeon E3 v5 Skylake client host (Family 6, Model `0x4e` or `0x5e`, e.g. Core i5/i7-6xxx or Xeon E3-12xx v5) running native Xen (no `CPUID.1:ECX[31]` hypervisor bit), with AVX/AVX2 and Intel's final pre-GDS microcode (e.g. rev `0xf0`) lacking both `GDS_CTRL` and `GDS_NO`.

### Why none of the available hosts can run this test

In `xen/arch/x86/spec_ctrl.c:1559-1578` (`r44`; `:1688-1709` in `r43`), `cpu_has_gds()` falls through to `default: return cpu_has_hypervisor;` for any Intel Family 6 model omitted from its 11-model list (`0x55`, `0x6a`, `0x6c`, `0x7e`, `0x8c`, `0x8d`, `0x8e`, `0x9e`, `0xa5`, `0xa6`, `0xa7`). As `XV-044/VERIFY.md` specifies, a standard nested VM cannot demonstrate this lead because `cpu_has_hypervisor` is true there, and the test must run on bare-metal Skylake client (`06-4e` or `06-5e`) silicon to verify both that real Skylake client microcode exposes neither `GDS_CTRL` nor `GDS_NO` and that Xen skips `"Mitigating GDS by disabling AVX"` while synthesizing `GDS_NO` to a PVH guest:

- **`aws`** (`Intel Xeon 6975P-C`, Granite Rapids `06-ad-01`, KSM `0`): virtualised KVM guest (`hypervisor=1`) on Granite Rapids with `GDS_NO=1` (`gather_data_sampling: Not affected`).
- **`perf3bm` and `perf2bm`** (`Intel Xeon E-2386G`, Rocket Lake `06-a7-01`, ucode `0x66`, KSM `0`): bare metal, but Model `0xa7` is explicitly in `cpu_has_gds()`'s 11-model list and has `GDS_CTRL` microcode (`Hardware features: ... GDS_CTRL`).
- **`amd1bm`** (`AMD Ryzen 7 9700X`, Zen 5 `1a-44-00`, KSM `0`): AMD CPU.

Per lane rules, spoofing `model=0x5e` and hiding the hypervisor bit (`kvm=off`) on Granite Rapids silicon was not substituted as a weaker test for a missing CPU generation. Raw host logs: `logs/host-hardware-check.log` and `logs/baremetal-hardware-check.log`.

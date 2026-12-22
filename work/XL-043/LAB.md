# XL-043 lab results: X43-0112-01, X43-0112-02, X43-0112-03

Testing the three `r43` (`Xen 4.19.6` + `qubes-vmm-xen` `release4.3` rel 9, `xen/arch/x86/spec_ctrl.c`) leads marked `needs-lab` in `R/XV-049/VERIFY.md`:

- `X43-0112-01`: **reproduced** 3/3 times on unmodified `xen43` release (`Xen 4.19.6`, plus 1/1 on unmodified `xen43` debug) via external QMP memory inspection of `default_xen_spec_ctrl` and per-CPU `struct cpu_info`, and **reproduced** 3/3 independent reboots on `xen43` release with a read-only `rdmsrl(MSR_SPEC_CTRL)` diagnostic probe in `xen/common/kernel.c` (`spec_ctrl.c` untouched) across HVM64, PVH64, and PV64 XTF guests pinned to CPUs 0–3.
- `X43-0112-02`: **blocked (hardware)** — requires Intel hardware with `MDS_NO=1`, `TSX_CTRL=1`, `FB_CLEAR=1`, `TAA_NO=0`, `RTM=1` (`RTM_ALWAYS_ABORT=0`), and BIOS Hyper-Threading enabled (Cascade Lake / Cooper Lake class, e.g. AWS `c5.metal`). None of the reachable lab hosts has those features, and `intlab` (`c5.metal`) is unreachable.
- `X43-0112-03`: **blocked (hardware)** — requires a bare-metal Intel 6th-gen Core / Xeon E3 v5 Skylake client CPU (`06-4e` or `06-5e`) running native Xen (no `CPUID.1:ECX[31]` hypervisor bit), with AVX/AVX2 and Intel's final pre-GDS microcode lacking both `GDS_CTRL` and `GDS_NO`.

No fixes were written. Every temporary VM, overlay disk, and scratch directory created by this lane on `aws` was removed.

## Lab host hardware checked

| Host | CPU | Family / Model / Stepping | Xen / KVM | KSM (`/sys/kernel/mm/ksm/run`) | Relevant features |
|---|---|---|---|---|---|
| `aws` (`xenlab`, `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`) | Intel Xeon 6527P (Granite Rapids, bare metal `virt=none`) | `6 / 173 (0xad) / 1` (ucode `0x1000434`) | Linux `6.8.0-155-generic` KVM + `xenlab` (`xen43` 4.19.6) | `0` (and QEMU `mem-merge=off`) | `EIBRS=1`, `BHI_CTRL=1` (`KVM_CPUID(7,2):EDX=0x3f`, bit 4 set; `MSR_SPEC_CTRL=0x403` accepted by KVM), `BHI_NO=0`, `GDS_NO=1`, `MDS_NO=1`, `TSX_CTRL=1`, `TAA_NO=0`, `FB_CLEAR=0`, `RTM=0`, `HLE=0` (`KVM_GET_MSRS(0x10a)=0x400000000d08e0eb`) |
| `perf3bm` (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`) | Intel Xeon E-2386G (Rocket Lake) | `6 / 167 (0xa7) / 1` (ucode `0x66`) | `xen-hypervisor-4.19.6-7.fc41.x86_64` (bare metal) | `0` | `EIBRS=1`, `BHI_CTRL=0` (`BHB-Seq: SHORT`), `MDS_NO=1`, `FB_CLEAR=1`, `TSX_CTRL=0`, `RTM=0`, `GDS_CTRL=1` (`0xa7` is in Xen's 11-model GDS list) |
| `perf2bm` (`boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`) | Intel Xeon E-2386G (Rocket Lake) | `6 / 167 (0xa7) / 1` (ucode `0x66`) | `xen-hypervisor-4.19.6-9.fc41.x86_64` (bare metal) | `0` | Same CPU/microcode as `perf3bm` (`xen-cpuid` `Raw` `7b0=f2bf67ef`, `m10Al=0a023c6b`: `TSX_CTRL=0`, `RTM=0`, `GDS_CTRL=1`) |
| `amd1bm` (`boot_id` `84cbc385-8dba-4510-a1cb-f7243acf8a93`) | AMD Ryzen 7 9700X (Zen 5) | `26 / 68 (0x44) / 0` | `xen-hypervisor-4.19.6-9.fc41.x86_64` (bare metal) | `0` | AMD CPU (all three leads are Intel-only) |
| `intlab` (`c5.metal`) | Unreachable | — | — | — | SSH timed out (`Connection timed out`); not available during this run |

Raw host inventory: `logs/host-hardware-inventory.log`.

---

## X43-0112-01

LAB X43-0112-01: reproduced

In `r43` (`Xen 4.19.6` rel 9), `init_speculation_mitigations()` calls `init_shadow_spec_ctrl_state()` at `xen/arch/x86/spec_ctrl.c:2280` before calling `bhi_calculations()` at `xen/arch/x86/spec_ctrl.c:2546`. On an Intel `eIBRS` + `BHI_CTRL` CPU without `BHI_NO`, `bhi_calculations()` adds `SPEC_CTRL_BHI_DIS_S` (`1 << 10 = 0x400`) to `default_xen_spec_ctrl` (`spec_ctrl.c:1844`) and disables software BHB clearing (`BHB_NONE`, no `BHB-Seq` / `BHB-entry`), so `xl dmesg` reports `BHI_DIS_S+`. Because nothing refreshes CPU 0's `struct cpu_info` afterwards, CPU 0 permanently keeps `cpu_info->xen_spec_ctrl = 0x00000003` (bit 10 `BHI_DIS_S` clear) while APs (CPUs 1–3) call `init_shadow_spec_ctrl_state()` later in `smpboot.c:332` and receive `0x00000403` (bit 10 set). Every HVM/PVH VMExit (`vmx/entry.S:53-59`) and PV hypercall/interrupt entry (`spec_ctrl_asm.h:208,211,427`) on CPU 0 therefore writes `0x00000003` into hardware `MSR_SPEC_CTRL`, leaving Xen on CPU 0 without either `BHI_DIS_S` or software BHB clearing.

### Where it ran, versions, and KSM state

- **Host:** `aws` (`xenlab`, `Intel(R) Xeon(R) 6527P`, Family 6, Model `0xad`, Stepping 1, microcode `0x1000434`, `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, bare metal `systemd-detect-virt=none`, `/sys/kernel/mm/ksm/run = 0`).
- **Why `libkvm_pass_bhi_ctrl.so` was used:** `aws`'s physical CPU and Linux `6.8.0-155-generic` KVM both natively support `BHI_CTRL` (`KVM_GET_SUPPORTED_CPUID` leaf `(7,2):EDX = 0x0000003f`, bit 4 set; `KVM_SET_MSRS`/`KVM_GET_MSRS` for `MSR_SPEC_CTRL = 0x403` on a KVM vCPU returns `0x403`). Ubuntu's `qemu-system-x86_64` `8.2.2` (`1:8.2.2+ds-0ubuntu1.20`) omits bit 4 (`bhi-ctrl`) from its `FEAT_7_2_EDX` table, so `-cpu host` drops that bit when calling `KVM_SET_CPUID2`. `scripts/kvm_pass_bhi_ctrl.c` checks `KVM_GET_SUPPORTED_CPUID` on `/dev/kvm` first and preserves only that real host KVM bit in `KVM_SET_CPUID2`. No CPU feature is fabricated or spoofed.
- **VM configuration:** Throwaway qcow2 overlays backed by the read-only `xenlab` image `/srv/qubes-lab/xenlab/images/xen43.qcow2` (SHA-512 `6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`), 4 vCPUs, 8192 MiB (`-machine q35,accel=kvm,mem-merge=off -global ICH9-LPC.noreboot=true -cpu host,+invtsc -smp 4 -m 8192 -mem-prealloc`).
- **KSM state:** `aws` `/sys/kernel/mm/ksm/run = 0`, QEMU `mem-merge=off`, lab dom0 `/sys/kernel/mm/ksm/run = 0` in every run.
- **Hypervisor and dom0 versions:**
  - `xen43` release (unmodified, 3 independent boots): `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:17:30 UTC 2026`, `build_id` `0197736936f768bd466f80b4a49c0c845a8c27c2` (built from tree `r43`, `RELEASE-4.19.6` + `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9).
  - `xen43` debug (unmodified, 1 boot): `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y Mon Dec 21 18:17:48 UTC 2026`, `build_id` `5ad638fc94337b900b63772a1e8d43bb559474b1`.
  - `xen43` release + read-only `rdmsrl(MSR_SPEC_CTRL)` diagnostic `printk` in `xen/common/kernel.c` (3 independent reboots, `spec_ctrl.c` untouched): `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:59:29 UTC 2026`, `build_id` `2079f28cadcbbbb5b13d37e7372b8f937e55214b`.
  - dom0: Debian 13 PV dom0 (`Linux xen43 6.12.122+deb13-amd64`), Xen installed from source (no RPM).
  - `xl info` `xen_commandline`: `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`; built-in command line: `ept=exec-sp spec-ctrl=unpriv-mmio`.
- **Kit differences vs a Qubes OS machine:** Xen runs nested inside KVM on bare-metal Granite Rapids (real `BHI_CTRL` hardware passed through), dom0 is Debian 13 with `xl` rather than Qubes dom0 with libvirt/`qubesd`, HVM device model runs in dom0 rather than a stubdomain, and Xen is compiled with Debian GCC 14.2.0 rather than Fedora GCC 14.3.1 using the identical Qubes `.config` (`CONFIG_GCC_VERSION` only difference). None of these affect `init_speculation_mitigations()`, `init_shadow_spec_ctrl_state()`, `bhi_calculations()`, or `MSR_SPEC_CTRL` restore on guest entry.

### Commands

```bash
# On aws (working dir W=/home/ubuntu/xl043-work, scripts copied from R/XL-043/scripts/):
gcc -shared -fPIC -O2 -Wall -Wextra -Werror "$W/scripts/kvm_pass_bhi_ctrl.c" \
    -o "$W/scripts/libkvm_pass_bhi_ctrl.so" -ldl

# Part 1: 3 independent unmodified xen43 release boots + 1 unmodified xen43 debug boot
# (extracts symbol/struct offsets from xen-syms-4.19.6, inspects default_xen_spec_ctrl and
#  stack_base[0..3] -> struct cpu_info via QMP before and after pinned HVM64/PVH64/PV64 XTF guests)
for run in "unmod-xen43-rel-1 release" "unmod-xen43-rel-2 release" "unmod-xen43-rel-3 release" "unmod-xen43-dbg-1 debug"; do
    set -- $run
    bash "$W/scripts/run_one_unmod_bhi.sh" "$1" "$2"
done

# Part 2: 3 independent reboots of xen43 release with read-only rdmsrl(MSR_SPEC_CTRL) probe
# in xen/common/kernel.c (spec_ctrl.c untouched), running XTF xl043-bhi-probe (HVM64, PVH64, PV64)
# pinned to CPUs 0..3
bash "$W/scripts/run_probe_bhi.sh"
```

### Decisive lines, verbatim

**Part 1 — Unmodified `xen43` release (`logs/unmod-xen43-rel-1.log`, identical values across `rel-1`, `rel-2`, `rel-3`, and `dbg-1`):**

```text
(XEN) Built-in command line: ept=exec-sp spec-ctrl=unpriv-mmio
(XEN) [000000017de315a6] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:17:30 UTC 2026
(XEN) [000000017eaa7026] Command line: placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
(XEN) [00000001802d28da] CPU Vendor: Intel, Family 6 (0x6), Model 173 (0xad), Stepping 1 (raw 000a06d1)
(XEN) [00000001824254b2] BSP microcode revision: 0x01000434
(XEN) [0000000191221de4] Speculative mitigation facilities:
(XEN) [000000019147afdc]   Hardware hints: RDCL_NO EIBRS SKIP_L1DFL MDS_NO SBDR_SSDP_NO FBSDP_NO PSDP_NO PBRSB_NO GDS_NO
(XEN) [000000019192e52e]   Hardware features: IBPB IBRS STIBP SSBD L1D_FLUSH MD_CLEAR TSX_CTRL
(XEN) [0000000192219c08]   Xen settings: BTI-Thunk: JMP, SPEC_CTRL: IBRS+ STIBP+ SSBD- BHI_DIS_S+ TSX-, Other: IBPB-ctxt BRANCH_HARDEN
(XEN) [00000001927553a6]   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU
(XEN) [0000000192b061f2]   Support for PV VMs: MSR_SPEC_CTRL EAGER_FPU
```

QMP memory inspection of unmodified `xen43` release (symbol addresses and `struct cpu_info` offsets extracted from `/usr/lib/debug/xen-syms-4.19.6`), after running pinned HVM64, PVH64, and PV64 XTF guests on CPU 0 and CPU 1:

```text
default_xen_spec_ctrl=0x00000403 (BHI_DIS_S=1) default_scf=0x06
cpu=0 stack_base=0xffff830278e78000 cpu_info=0xffff830278e7fef8 processor_id=0 xen_spec_ctrl=0x00000003 (BHI_DIS_S=0) shadow_spec_ctrl=0x00000000 last_spec_ctrl=0x00000403 scf=0x07
cpu=1 stack_base=0xffff830278e28000 cpu_info=0xffff830278e2fef8 processor_id=1 xen_spec_ctrl=0x00000403 (BHI_DIS_S=1) shadow_spec_ctrl=0x00000000 last_spec_ctrl=0x00000403 scf=0x07
cpu=2 stack_base=0xffff830278e18000 cpu_info=0xffff830278e1fef8 processor_id=2 xen_spec_ctrl=0x00000403 (BHI_DIS_S=1) shadow_spec_ctrl=0x00000000 last_spec_ctrl=0x00000403 scf=0x07
cpu=3 stack_base=0xffff830278e08000 cpu_info=0xffff830278e0fef8 processor_id=3 xen_spec_ctrl=0x00000403 (BHI_DIS_S=1) shadow_spec_ctrl=0x00000000 last_spec_ctrl=0x00000403 scf=0x07
```

**Part 2 — Direct live hardware `rdmsrl(MSR_SPEC_CTRL)` right after guest VMExit / PV hypercall entry (`logs/probe-xen43-rel-run1.log`, identical values across `run1`, `run2`, and `run3`; `d1/d4/d7/d10` = HVM64, `d2/d5/d8/d11` = PVH64, `d3/d6/d9/d12` = PV64):**

```text
(XEN) [   11.284437] XL043_RDMSR dom=d1 mode=HVM cpu=0 rdmsr_spec_ctrl=0x00000003 cpu_info_xen_spec_ctrl=0x00000003 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   11.498692] XL043_RDMSR dom=d2 mode=HVM cpu=0 rdmsr_spec_ctrl=0x00000003 cpu_info_xen_spec_ctrl=0x00000003 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   11.702990] XL043_RDMSR dom=d3 mode=PV cpu=0 rdmsr_spec_ctrl=0x00000003 cpu_info_xen_spec_ctrl=0x00000003 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   11.951330] XL043_RDMSR dom=d4 mode=HVM cpu=1 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   12.168093] XL043_RDMSR dom=d5 mode=HVM cpu=1 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   12.369835] XL043_RDMSR dom=d6 mode=PV cpu=1 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   12.623268] XL043_RDMSR dom=d7 mode=HVM cpu=2 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   12.842229] XL043_RDMSR dom=d8 mode=HVM cpu=2 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   13.046367] XL043_RDMSR dom=d9 mode=PV cpu=2 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   13.297551] XL043_RDMSR dom=d10 mode=HVM cpu=3 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   13.514532] XL043_RDMSR dom=d11 mode=HVM cpu=3 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
(XEN) [   13.724121] XL043_RDMSR dom=d12 mode=PV cpu=3 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403 default_xen_spec_ctrl=0x00000403 scf=0x06
```

### Summary of all runs

| Run | Image / Build | dom0 `boot_id` | KSM (`aws`/dom0) | `default_xen_spec_ctrl` | CPU 0 (`xen_spec_ctrl` / `rdmsr`) | CPUs 1–3 (`xen_spec_ctrl` / `rdmsr`) | Normal-use XTF guests |
|---|---|---|---|---|---|---|---|
| `unmod-xen43-rel-1` | `xen43` release (unmod) | `24a153d7` | `0` / `0` | `0x00000403` | `0x00000003` (QMP) | `0x00000403` (QMP) | 6/6 `SUCCESS` (HVM64/PVH64/PV64 on CPU 0, 1) |
| `unmod-xen43-rel-2` | `xen43` release (unmod) | `1b3ffd15` | `0` / `0` | `0x00000403` | `0x00000003` (QMP) | `0x00000403` (QMP) | 6/6 `SUCCESS` |
| `unmod-xen43-rel-3` | `xen43` release (unmod) | `f19b2a45` | `0` / `0` | `0x00000403` | `0x00000003` (QMP) | `0x00000403` (QMP) | 6/6 `SUCCESS` |
| `unmod-xen43-dbg-1` | `xen43` debug (unmod) | `e01c0a1a` | `0` / `0` | `0x00000403` | `0x00000003` (QMP) | `0x00000403` (QMP) | 6/6 `SUCCESS` |
| `probe-xen43-rel-run1` | `xen43` release + read-only `rdmsrl` probe | `7df28ccc` | `0` / `0` | `0x00000403` | `0x00000003` / `0x00000003` | `0x00000403` / `0x00000403` | 12/12 `SUCCESS` (`rc=0 extra=.6`) |
| `probe-xen43-rel-run2` | `xen43` release + read-only `rdmsrl` probe | `573b451f` | `0` / `0` | `0x00000403` | `0x00000003` / `0x00000003` | `0x00000403` / `0x00000403` | 12/12 `SUCCESS` (`rc=0 extra=.6`) |
| `probe-xen43-rel-run3` | `xen43` release + read-only `rdmsrl` probe | `3c2b87d1` | `0` / `0` | `0x00000403` | `0x00000003` / `0x00000003` | `0x00000403` / `0x00000403` | 12/12 `SUCCESS` (`rc=0 extra=.6`) |

### Normal-use check

On every unmodified boot (`rel-1..3`, `dbg-1`), stock XTF `example` guests in HVM64, PVH64, and PV64 modes pinned to CPU 0 and CPU 1 booted cleanly and exited with `Test result: SUCCESS` (6/6 per boot), leaving only `Domain-0` in `xl list`. On every probe boot (`run1..3`), `xl043-bhi-probe` ran in HVM64, PVH64, and PV64 modes pinned across CPUs 0–3, returning `XENVER_extraversion rc=0 extra=.6` and `Test result: SUCCESS` (12/12 per boot), while APs CPUs 1–3 showed the expected active mitigation (`rdmsr_spec_ctrl=0x00000403`, `BHI_DIS_S=1`).

### Evidence tier and limits

- **Part 1:** Live run of unmodified shipped `xen43` (`Xen 4.19.6` rel 9, release x3 + debug x1) inside a nested KVM VM on bare-metal Granite Rapids (`aws`, real `BHI_CTRL=1` passed through from KVM via `libkvm_pass_bhi_ctrl.so`, KSM off), inspected externally via QMP memory reads with exact `xen-syms-4.19.6` offsets.
- **Part 2:** Live run of `xen43` (`Xen 4.19.6` release x3) with a read-only `rdmsrl(MSR_SPEC_CTRL)` diagnostic `printk` in `xen/common/kernel.c` (`spec_ctrl.c` untouched), proving hardware `MSR_SPEC_CTRL` clears bit 10 (`BHI_DIS_S`) on CPU 0 immediately after HVM64, PVH64, and PV64 guest entries while APs keep bit 10 set.
- **Not shown:** No bare-metal `BHI_CTRL` Xen host was tested (the bare-metal Qubes hosts `perf3bm`/`perf2bm` are Rocket Lake `0xa7` without `BHI_CTRL`), and no microarchitectural BHI secret-extraction exploit was written or run.

### Commands for another lane to test a fix

Copy `scripts/` to a working directory on `aws`, compile `libkvm_pass_bhi_ctrl.so`, apply the fix to `/usr/src/xen-4.19.6` inside the VM, rebuild and install `/boot/xen-4.19.6.gz` and `/usr/lib/debug/xen-syms-4.19.6`, reboot, and run `qmp_read_xen_spec_ctrl.py` (or `run_probe_bhi.sh` with the fix applied on top of `/usr/src/xen-4.19.6`). After a fix, `cpu=0` reports `xen_spec_ctrl=0x00000403 (BHI_DIS_S=1)` via QMP and `XL043_RDMSR ... cpu=0 rdmsr_spec_ctrl=0x00000403 cpu_info_xen_spec_ctrl=0x00000403` for HVM64, PVH64, and PV64 entries, matching CPUs 1–3.

---

## X43-0112-02

LAB X43-0112-02: blocked hardware (Intel Cascade Lake / Cooper Lake class CPU with MDS_NO=1, TSX_CTRL=1, FB_CLEAR=1, TAA_NO=0, RTM=1, !RTM_ALWAYS_ABORT, and BIOS HT enabled; none of the reachable hosts has this feature set and intlab c5.metal is unreachable)

HARDWARE-NEEDED X43-0112-02: Bare-metal Intel Cascade Lake or Cooper Lake host (e.g. AWS `c5.metal`, Intel Xeon Platinum 8275CL `06-55-07`) with `MDS_NO=1`, `TSX_CTRL=1`, `FB_CLEAR=1`, `TAA_NO=0`, usable `RTM=1` (`RTM_ALWAYS_ABORT=0`), and BIOS Hyper-Threading enabled (`hw_smt_enabled=true`), booting `r43` (`Xen 4.19.6` rel 9 with Qubes built-in `ept=exec-sp spec-ctrl=unpriv-mmio` and `smt=off`) to verify `TSX+` with no `VERW` for PV/HVM VMs and usable guest RTM vs `TSX-` under `spec-ctrl=no-unpriv-mmio` or `smt=on`.

### Why none of the reachable hosts can run this test

In `r43` (`xen/arch/x86/spec_ctrl.c:2409-2410,2446-2449,2511-2517`), reproducing the TAA interaction requires `cpu_has_fb_clear == true` (so built-in `spec-ctrl=unpriv-mmio` sets `opt_verw_mmio = true` and forces `X86_FEATURE_SC_VERW_IDLE` when `hw_smt_enabled` is true), `cpu_has_mds_no == true`, `cpu_has_taa_no == false`, `cpu_has_tsx_ctrl == true`, and usable `RTM` (`!RTM_ALWAYS_ABORT`):

- **`aws`** (`xenlab`, Intel Xeon 6527P, Granite Rapids `06-ad-01`, KSM `0`): `KVM_GET_MSRS(0x10a) = 0x400000000d08e0eb` has `FB_CLEAR=0`, `RTM=0`, and `HLE=0`; QEMU rejects `+fb-clear`, `+rtm`, and `+hle` as unsupported by host KVM, and `xen43` boots with `TSX-` and no `FB_CLEAR`.
- **`perf3bm` and `perf2bm`** (Intel Xeon E-2386G, Rocket Lake `06-a7-01`, ucode `0x66`, `xen-hypervisor-4.19.6-7`/`-9`, KSM `0`): `xen-cpuid` `Raw` `7b0=f2bf67ef`, `m10Al=0a023c6b` has `FB_CLEAR=1` and `MDS_NO=1` but lacks both `TSX_CTRL` and `RTM`.
- **`amd1bm`** (AMD Ryzen 7 9700X, Zen 5 `1a-44-00`, KSM `0`): AMD CPU.
- **`intlab`** (AWS `c5.metal`, Cascade Lake `06-55-07` previously used by sibling `r44` lane `XL-042`): unreachable (`Connection timed out` on SSH).

Per lane rules, no weaker spoofed-CPUID or TCG test was substituted. Raw host inventory: `logs/host-hardware-inventory.log`.

---

## X43-0112-03

LAB X43-0112-03: blocked hardware (bare-metal Intel 6th-gen Skylake client CPU, Family 6 Model 0x4e or 0x5e, running native Xen — no available host has this CPU)

HARDWARE-NEEDED X43-0112-03: Bare-metal Intel 6th-gen Core / Xeon E3 v5 Skylake client host (Family 6, Model `0x4e` or `0x5e`, e.g. Core i5/i7-6xxx or Xeon E3-12xx v5) running native `r43` Xen (`Xen 4.19.6` rel 9, no `CPUID.1:ECX[31]` hypervisor bit), with AVX/AVX2 and Intel's final pre-GDS microcode (e.g. rev `0xf0`) lacking both `GDS_CTRL` and `GDS_NO`.

### Why none of the available hosts can run this test

In `r43` (`xen/arch/x86/spec_ctrl.c:1687-1709`), `cpu_has_gds()` falls through to `default: return cpu_has_hypervisor;` for any Intel Family 6 model omitted from its 11-model list (`0x55`, `0x6a`, `0x6c`, `0x7e`, `0x8c`, `0x8d`, `0x8e`, `0x9e`, `0xa5`, `0xa6`, `0xa7`). A standard nested VM has `cpu_has_hypervisor == true` and takes the safe default branch, while none of the available bare-metal hosts is a `06-4e` or `06-5e` CPU without `GDS_CTRL`/`GDS_NO`:

- **`aws`** (`xenlab`, Intel Xeon 6527P, Granite Rapids `06-ad-01`, KSM `0`): has `GDS_NO=1` (`gather_data_sampling: Not affected`), and kit VMs run virtualised (`hypervisor=1`).
- **`perf3bm` and `perf2bm`** (Intel Xeon E-2386G, Rocket Lake `06-a7-01`, ucode `0x66`, KSM `0`): Model `0xa7` is already in `cpu_has_gds()`'s 11-model list and has `GDS_CTRL=1` microcode (`Hardware features: ... GDS_CTRL`).
- **`amd1bm`** (AMD Ryzen 7 9700X, Zen 5 `1a-44-00`, KSM `0`): AMD CPU.

Per lane rules, no weaker spoofed-CPUID test was substituted. Raw host inventory: `logs/host-hardware-inventory.log`.

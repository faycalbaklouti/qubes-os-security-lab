# XL-004 lab results: X44-0078-02, X44-0078-03, X44-0322-01, V-009-02

Summary of outcomes:
- `X44-0078-03`: **reproduced** the architectural stale-GPR zero-extension defect across all 5 encodings (`pextrb`, `pextrw`, VEX `vpextrb`, VEX `vpextrw`, EVEX `0f c5` `vpextrw`) in 3 of 3 runs on `xen44` with `CONFIG_HVM_FEP=y` + `hvm_fep`. Live testing and `xen-syms` codegen checks **disproved** both security-escalation claims from `VERIFY.md` (no Xen Ring-0 stack leak under GCC 14.2.0 `-O2`, and not reachable via MMIO race under stock Qubes config).
- `X44-0078-02`: **blocked (hardware)** because no available host or provider exposes `CMPCCXADD` with `CORE_CAPS` / `MSR_TEST_CTRL.SPLITLOCK_DETECT`.
- `X44-0322-01`: **reproduced** (under emulated AMD Family 17h `EPYC` CPU model + VMM-emulated core-scoped `MSR_AMD64_LS_CFG` on Zen 3 bare metal `amdlab`, **not real Zen 1 silicon**) on unmodified `xen44` (`release` 3/3 runs + `debug` 1/1 run): reproduced both silent SSBD loss / `count==2` refcount desync and Xen hypervisor panic (`Panic on CPU 3: CPU feature mismatch: no legacy SSBD` at `amd.c:703`) under Qubes-default `smt=off`. Stock QEMU+KVM CPU-model emulation without the MSR shim is **not faithful** because Linux 7.0 KVM does not implement `MSR_AMD64_LS_CFG` (`0xc0011020`) and injects `#GP[0000]`.
- `V-009-02`: **reproduced** (under emulated Hygon Family 18h `Dhyana,vendor=HygonGenuine` CPU model + VMM-emulated core-scoped `MSR_AMD64_LS_CFG` on Zen 3 bare metal `amdlab`, **not real Hygon silicon**) on unmodified `xen44` (`release` 3/3 runs + `debug` 1/1 run): reproduced both silent SSBD loss / `count==2` refcount desync and **both** predicted Xen crashes under Qubes-default `smt=off`: `Xen BUG at /usr/src/xen-4.22.0/xen/arch/x86/cpu/amd.c:780` on CPU 2 (`guest_wrmsr -> amd_set_legacy_ssbd`, 3 of 4 runs) and `Panic on CPU 3: CPU feature mismatch: no legacy SSBD` (`amd.c:703`, 1 of 4 runs). Stock QEMU+KVM is likewise **not faithful** without core-scoped `0xc0011020` emulation (and bare `-cpu Dhyana` under KVM overrides vendor to `AuthenticAMD` unless `vendor=HygonGenuine` is passed).

## Shared environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Lab host (`aws`) | KVM guest on Intel Xeon 6975P-C (Family 6, Model 173), boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM `/sys/kernel/mm/ksm/run` = `0`. Raw CPUID `7:0 edx=bfc04400` (`CORE_CAPS=0`), `7:1 eax=00201c30` (`CMPCCXADD=0`), `rdmsr 0x10a` = `108f06b`, `rdmsr 0x33` (`MSR_TEST_CTRL`) unavailable. |
| Throwaway AMD metal host (`amdlab`) | Bare-metal AMD EPYC 7R13 48-Core Processor (Zen 3, Family 25 / `0x19`, Model 1, Stepping 1, 2 sockets x 48 cores x 2 threads = 192 vCPUs, 376 GiB RAM), Ubuntu 24.04 (`Linux 7.0.0-1021-aws`), boot_id `3936efa8-4533-4293-b759-5f782ab6c78c`, KSM `/sys/kernel/mm/ksm/run` = `0`, `kvm_amd` `nested=1`, `kvm.ignore_msrs=N`, QEMU `8.2.2` (`1:8.2.2+ds-0ubuntu1.20`). |
| Bare-metal Qubes hosts checked (read-only) | `perf3bm`: Intel Xeon E-2386G (Family 6, Model 167), `xen-hypervisor-4.19.6-7.fc41.x86_64`, KSM `0`, `xen-cpuid` `Host 7a1=00000000`, `7d0=bc000410`. `perf2bm`: Intel Xeon E-2386G, `xen-hypervisor-4.19.6-9.fc41.x86_64`, KSM `0`, `Host 7a1=00000000`, `7d0=bc000410`. `amd1bm`: AMD Ryzen 7 9700X (Family 26 / `0x1a`, Model 68, Zen 5), `xen-hypervisor-4.19.6-9.fc41.x86_64`, KSM `0`, `Host e8b=711ed205` (`AMD_SSBD` bit 24 = 1), `7a1=00000030`. |
| Nested Xen kit (`xenlab` on `aws` and copied to `amdlab`) | `xen44` (`RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, 64 patches) and `xen43` (`RELEASE-4.19.6` + `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9, 84 patches), Debian 13 dom0 (`6.12.122+deb13-amd64`), XTF `453490df6f65`, `mem-merge=off`, dom0 KSM = `0`. On `amdlab`, only the local copy `/srv/qubes-lab/xenlab/bin/xenlab` was adapted for `QEMU_CPU`, `QEMU_SMP`, and optional `QEMU_PRELOAD`; `aws` was not modified. |
| Kit differences relevant to these leads | (1) On `aws`, Xen runs nested on Intel KVM with `CMPCCXADD` and `CORE_CAPS` masked off. (2) On `amdlab`, Xen runs nested on Zen 3 KVM with emulated CPU models (`EPYC` / `Dhyana,vendor=HygonGenuine`) and a VMM userspace MSR shim (`kvm_lscfg_core.c`) for core-scoped `MSR_AMD64_LS_CFG` (`0xc0011020`) because Linux 7.0 KVM does not implement `0xc0011020`; this is not real Zen 1 or Hygon silicon. (3) Compiler is Debian `gcc (Debian 14.2.0-19) 14.2.0`, whereas shipped Qubes OS RPMs use Fedora GCC 14.3.1. (4) dom0 is Debian + `xl`, not Qubes dom0 + `libvirt`/`qubesd`. |

All `xenlab` VMs created by this lane on `aws` (`XL-004-a`, `XL-004-fep`, `XL-004-r43`) and `amdlab` (`XL-004-epyc`, `XL-004-dhyana`) were stopped and their overlays deleted before exit (`xenlab list` reports `running 0/8`, zero `qemu-system` processes). The `amdlab` instance itself was left running for orchestrator teardown.

---

LAB X44-0078-03: reproduced

- **Verdict detail:** Architectural stale-GPR zero-extension defect **reproduced 3 of 3** across all 5 encodings (`pextrb`, `pextrw`, VEX `vpextrb`, VEX `vpextrw`, EVEX `0f c5` `vpextrw`) on `xen44` rebuilt with `CONFIG_UNSUPPORTED=y` + `CONFIG_HVM_FEP=y` (`hvm_fep`). **No Xen Ring-0 stack leak** under GCC 14.2.0 `-O2` (disproved by both `xen-syms` disassembly and live canary checks). **Not reachable via the verifier's 2-vCPU MMIO race on stock Qubes config** (`xen44` and `xen43` release): `handle_mmio()` passes `x86_insn_is_mem_access`, which rejects register-destination `pextr*` with `X86EMUL_UNHANDLEABLE` (`MMIO emulation failed (1)`) -> `#GP[0000]` before reaching `x86_emulate.c:7208`.
- **Where it ran:**
  - Stock `xen44` release (`XL-004-a`, dom0 boot_id `c963bb76-d74b-4c94-83ce-eb134e408d18`)
  - `xen44` release + `CONFIG_UNSUPPORTED=y` + `CONFIG_HVM_FEP=y` + `hvm_fep` (`XL-004-fep`, dom0 boot_id `f6cc50cf-2d4e-4cb8-8dea-75fbb3a2032b`)
  - Stock `xen43` release (`XL-004-r43`, dom0 boot_id `8940d83c-7c07-4970-9d8b-0d7931bb31f7`)
- **Versions:**
  - `xen44` (`XL-004-a`, `XL-004-fep`): `xen_version : 4.22.0`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `debug=n` (built from tree `r44`, no `rpm -q xen-hypervisor` in Debian kit dom0).
  - `xen43` (`XL-004-r43`): `xen_version : 4.19.6`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `debug=n` (built from tree `r43`).
- **KSM state:** `aws` host `/sys/kernel/mm/ksm/run` = `0` (`mem-merge=off` on QEMU); `XL-004-a`, `XL-004-fep`, `XL-004-r43` dom0 `/sys/kernel/mm/ksm/run` = `0`.
- **Test sources:** `scripts/xl004-pextr/{Makefile,extra.cfg.in,main.c}` (HVM64, 2 vCPUs). Tests both canary values `0x11223344deadbe00` and `0x5566778812345600` with `%xmm0` starting `{0x42, 0x33, ...}` on:
  1. Native hardware (`[native]`),
  2. Direct `x86_emulate()` via `_ASM_XEN_FEP` when `xtf_has_fep == 1` (`[fep]`),
  3. 2-vCPU MMIO instruction-fetch race against HPET `0xfed00000` using equal-length 6-byte (`8b 96 00 00 00 00`) / 7-byte (`48 8b 96 00 00 00 00`) MMIO loads and `#GP` recovery (`[mmio-race]`).
- **Commands (to reproduce or test a fix):**

```bash
# On aws (stock Qubes-config MMIO-race reachability check + xen-syms codegen check):
xenlab start XL-004-a xen44 release
xenlab copy XL-004-a /path/to/scripts/xl004-pextr /opt/xtf/tests/xl004-pextr < /dev/null
xenlab ssh XL-004-a "make -C /opt/xtf -j4" < /dev/null
xenlab xtf XL-004-a test-hvm64-xl004-pextr < /dev/null
xenlab ssh XL-004-a "xl dmesg | grep 'MMIO emulation failed' | tail -n 10" < /dev/null
xenlab stop XL-004-a

# On aws (reproducing x86_emulate.c:7208 directly via CONFIG_HVM_FEP=y + hvm_fep, 3 runs):
XEN_ARGS='hvm_fep' xenlab start XL-004-fep xen44 release
xenlab ssh XL-004-fep '
  sed -i "/CONFIG_UNSUPPORTED/d; /CONFIG_HVM_FEP/d" /usr/src/xen-build/release/.config
  printf "CONFIG_UNSUPPORTED=y\nCONFIG_HVM_FEP=y\n" >> /usr/src/xen-build/release/.config
  make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/release olddefconfig
  make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/release -j4
  cp /usr/src/xen-build/release/xen.gz /boot/xen-4.22.0.gz && sync && systemctl reboot
' < /dev/null
until xenlab ssh XL-004-fep true < /dev/null 2>/dev/null; do sleep 2; done
xenlab copy XL-004-fep /path/to/scripts/xl004-pextr /opt/xtf/tests/xl004-pextr < /dev/null
xenlab ssh XL-004-fep "make -C /opt/xtf -j4" < /dev/null
for n in 1 2 3; do xenlab xtf XL-004-fep test-hvm64-xl004-pextr < /dev/null; done
# After a fix (zeroing dst.val before invoke_stub or using "+m" with dst.val = 0),
# test-hvm64-xl004-pextr will print SUCCESS on all 5 [fep] cases (0x42 / 0x3342).
xenlab stop XL-004-fep
```

- **Decisive lines, verbatim:**

1. `xen-syms-4.22.0` release disassembly (`logs/xen44-codegen-pextr.log`; identical behavior in `xen-syms-4.22.0~debug` and `xen-syms-4.19.6` in `logs/xen43-codegen-and-cleanup.log`) — GCC 14.2.0 `-O2` initializes `dst.val` (`-0x228(%rbp)`) and stores the guest's prior GPR there before `7208`, so no uninitialized Xen stack bytes are read:

```text
--- dst init (1272) ---
   0xffff82d0403308be <x86_emulate+206>:	movq   $0x0,-0x228(%rbp)
--- DstReg (1452) ---
   0xffff82d04033386f <x86_emulate+12415>:	mov    (%rcx),%ecx
   0xffff82d04033202a <x86_emulate+6202>:	mov    %rcx,-0x228(%rbp)
--- DstMem OP_REG (1506) ---
   0xffff82d040334f4c <x86_emulate+18268>:	mov    (%rdx),%eax
   0xffff82d040334f4e <x86_emulate+18270>:	mov    %rax,-0x228(%rbp)
--- pextr (7208) ---
   0xffff82d040336067 <x86_emulate+22647>:	lea    -0x228(%rbp),%rax
   0xffff82d04033606e <x86_emulate+22654>:	call   0xffff82d0403642a0 <__x86_indirect_thunk_rcx>
--- writeback (8312) ---
   0xffff82d0403353e8 <x86_emulate+19448>:	mov    -0x218(%rbp),%rax
   0xffff82d0403353ef <x86_emulate+19455>:	mov    -0x228(%rbp),%ecx
   0xffff82d0403353f5 <x86_emulate+19461>:	mov    %rcx,(%rax)
```

2. Stock `xen44` release (`logs/xen44-stock-pextr-and-normal.log`; identical on stock `xen43` in `logs/xen43-stock-pextr.log`) — 2-vCPU MMIO race is blocked by `hvmemul_validate()` -> `x86_insn_is_mem_access()` (`hvm/emulate.h:92`, `util.c:25-108`):

```text
[2026-12-21 09:29:59] Features: SSE4.1=1 AVX=1 AVX512BW=1 FEP=0
[2026-12-21 09:29:59]   [native] pextrb (66 0f3a 14) canary=0x11223344deadbe00 -> rax=0x0000000000000042 fault=0x0 (expected=0x0000000000000042)
[2026-12-21 09:29:59]   [mmio-race] pextrb (66 0f3a 14) canary=0x11223344deadbe00 iters=262 mmio=0 native=260 gp_rejected=3 stale_gpr=0(sample=0x0000000000000000) other=0(sample=0x0000000000000000)
...
(XEN) [  513.146136] MMIO emulation failed (1): d7v0 64bit @ 0008:00116940 -> 66 0f 3a 14 c0 00 90 c3 00 00 00 00 00 00 00 00
(XEN) [  513.158750] MMIO emulation failed (1): d7v0 64bit @ 0008:00116940 -> 66 0f 3a 15 c0 00 90 c3 00 00 00 00 00 00 00 00
(XEN) [  513.226617] MMIO emulation failed (1): d7v0 64bit @ 0008:00116940 -> c4 e3 79 14 c0 00 90 c3 00 00 00 00 00 00 00 00
(XEN) [  513.297864] MMIO emulation failed (1): d7v0 64bit @ 0008:00116940 -> c4 e3 79 15 c0 00 90 c3 00 00 00 00 00 00 00 00
(XEN) [  513.374624] MMIO emulation failed (1): d7v0 64bit @ 0008:00116940 -> 62 f1 7d 08 c5 c0 00 c3 00 00 00 00 00 00 00 00
```

3. `xen44` + `CONFIG_HVM_FEP=y` + `hvm_fep` (`logs/xen44-fep-pextr-3x.log`, identical across runs 1, 2, and 3):

```text
[2026-12-21 09:32:37] Features: SSE4.1=1 AVX=1 AVX512BW=1 FEP=1
[2026-12-21 09:32:37]   [native] pextrb (66 0f3a 14) canary=0x11223344deadbe00 -> rax=0x0000000000000042 fault=0x0 (expected=0x0000000000000042)
[2026-12-21 09:32:37]   [fep]    pextrb (66 0f3a 14) canary=0x11223344deadbe00 -> rax=0x00000000deadbe42 (expected=0x0000000000000042, stale_gpr=0x00000000deadbe42)
[2026-12-21 09:32:37] FEP REPRODUCED stale upper GPR bytes for pextrb (66 0f3a 14): got 0x00000000deadbe42 instead of 0x0000000000000042
[2026-12-21 09:32:37]   [fep]    pextrb (66 0f3a 14) canary=0x5566778812345600 -> rax=0x0000000012345642 (expected=0x0000000000000042, stale_gpr=0x0000000012345642)
[2026-12-21 09:32:37]   [fep]    pextrw (66 0f3a 15) canary=0x11223344deadbe00 -> rax=0x00000000dead3342 (expected=0x0000000000003342, stale_gpr=0x00000000dead3342)
[2026-12-21 09:32:38]   [fep]    vpextrb (VEX 66 0f3a 14) canary=0x11223344deadbe00 -> rax=0x00000000deadbe42 (expected=0x0000000000000042, stale_gpr=0x00000000deadbe42)
[2026-12-21 09:32:38]   [fep]    vpextrw (VEX 66 0f3a 15) canary=0x11223344deadbe00 -> rax=0x00000000dead3342 (expected=0x0000000000003342, stale_gpr=0x00000000dead3342)
[2026-12-21 09:32:38]   [fep]    vpextrw (EVEX 66 0f c5) canary=0x11223344deadbe00 -> rax=0x00000000dead3342 (expected=0x0000000000003342, stale_gpr=0x00000000dead3342)
[2026-12-21 09:32:38] Test result: FAILURE
test-hvm64-xl004-pextr                   FAILURE
```

- **Normal-use check:** On stock `XL-004-a` (`xen44`), `test-hvm64-example` passed (`SUCCESS`), all native `[native]` `pextrb`/`pextrw`/`vpextrb`/`vpextrw`/EVEX `vpextrw` checks returned exact zero-extended results (`0x42` / `0x3342`), and `test-hvm64-fpu-exception-emulation` passed all native x87/MMX/SSE/AVX checks (skipping only FEP). On `XL-004-fep` (`xen44` + `hvm_fep`), both `test-hvm64-example` (`SUCCESS`) and `test-hvm64-fpu-exception-emulation` (`SUCCESS`, including all emulated x87/MMX/SSE/AVX checks) passed. On stock `XL-004-r43` (`xen43`), `test-hvm64-example` passed (`SUCCESS`).
- **Evidence tier:** Live nested-Xen XTF execution (`xen44` stock and `CONFIG_HVM_FEP=y` + `hvm_fep`, plus `xen43` stock) + `xen-syms` disassembly of our GCC 14.2.0 `-O2` builds. (Non-Qubes `CONFIG_HVM_FEP=y` + `hvm_fep` was required to reach `x86_emulate.c:7208` for `dst.type == OP_REG` because stock Qubes config blocks the MMIO-race path via `x86_insn_is_mem_access()`, compiles out shadow paging, enables `unrestricted_guest`, and runs no `vm_event` introspection monitor.)

---

LAB X44-0078-02: blocked hardware (no CMPCCXADD or CORE_CAPS/MSR_TEST_CTRL.SPLITLOCK_DETECT on available hosts)

HARDWARE-NEEDED X44-0078-02: Intel x86-64 host exposing `CMPCCXADD` (`CPUID 0x7:1.eax[7] = 1`) and `CORE_CAPS` (`CPUID 0x7:0.edx[30] = 1`) / `MSR_TEST_CTRL.SPLITLOCK_DETECT` (`MSR 0x33`) under KVM/Xen (e.g., bare-metal or non-masked Intel Sierra Forest, Granite Rapids, or Arrow Lake) to test whether `rmw_cmpccxadd` (`x86_emulate.c:8488-8616`) raises a non-`#MF`/`#XM` stub exception reaching `emulation_stub_failure:` (`x86_emulate.c:8392`) with `stub.func == NULL`, and whether Qubes `<cpu mode='host-passthrough'>` exposes `CMPCCXADD` (marked opt-in `/*a */` at `cpufeatureset.h:308`).

- **Where checked:** `aws`, `XL-004-a` (`xen44`), `perf3bm`, `perf2bm`, `amd1bm` (`logs/host-cpuids.log`, `logs/xen44-stock-pextr-and-normal.log`).
- **Versions & KSM:** `aws` host KSM `0`, `XL-004-a` `xen_version : 4.22.0` KSM `0`, `perf3bm` `xen-hypervisor-4.19.6-7.fc41.x86_64` KSM `0`, `perf2bm` `xen-hypervisor-4.19.6-9.fc41.x86_64` KSM `0`, `amd1bm` `xen-hypervisor-4.19.6-9.fc41.x86_64` KSM `0`.
- **Commands:** Raw `__cpuid_count(7, 0/1)` + `sudo rdmsr 0x10a; sudo rdmsr 0x33` on `aws`, and `xen-cpuid` on `XL-004-a`, `perf3bm`, `perf2bm`, `amd1bm` (verbatim in `logs/host-cpuids.log`).
- **Decisive lines, verbatim:**

```text
# aws (Intel Xeon 6975P-C under AWS KVM)
7:0 eax=00000002 ebx=f1bf27eb ecx=1b407f7e edx=bfc04400 CORE_CAPS(edx.30)=0 ARCH_CAPS(edx.29)=1
7:1 eax=00201c30 ebx=00000000 ecx=00000000 edx=00084000 CMPCCXADD(eax.7)=0
rdmsr: CPU 0 cannot read MSR 0x00000033

# XL-004-a (xen44) xen-cpuid
Host        ... 7d0=bfc04400 7a1=00201c30   (core-caps=0, cmpccxadd=0)
HVM Default ... 7d0=bc804400 7a1=00001c30   (cmpccxadd=0; opt-in /*a */ in cpufeatureset.h:308)

# perf3bm / perf2bm (Intel Xeon E-2386G, Rocket Lake, Xen 4.19.6)
Host        ... 7d0=bc000410 7a1=00000000   (core-caps=0, cmpccxadd=0; r43 also lacks rmw_cmpccxadd)

# amd1bm (AMD Ryzen 7 9700X, Zen 5, Xen 4.19.6)
Host        ... 7d0=10000110 7a1=00000030   (cmpccxadd=0)
```

- **Source verification of the other caller (`x86emul_fpu()`, `fpu.c:78-488`):** Re-inspected all `emulate_fpu_insn_*` call sites in `r44/xen/arch/x86/x86_emulate/fpu.c`; every emitted opcode is a valid x87 instruction operating on Xen stack buffers (`src->val`, `dst->val`, `*mmvalp`) after `get_fpu()` (with physical `CR0.TS == 0`) and feature guards (`fpu`, `cmov`, `sse3`), so no guest-triggerable non-`#MF` stub exception exists in `x86emul_fpu()` on standard x86-64 CPUs (`#MF` returns early at `x86_emulate.c:8379` before `8392`).
- **Normal-use check:** N/A for `rmw_cmpccxadd` (host lacks CPUID feature; `XL-004-a` normal-use XTF checks passed as above).
- **Evidence tier:** Host CPUID / MSR hardware probe + source inspection (live trigger blocked on missing `CMPCCXADD` and `CORE_CAPS`/`MSR_TEST_CTRL` hardware).

---

---

LAB X44-0322-01: reproduced

- **Verdict detail:** Reproduced **both** predicted failure modes on **unmodified** `xen44` (`xen-4.22.0.gz` release in 3 of 3 runs and `xen-4.22.0~debug.gz` debug in 1 of 1 run) under emulated AMD Family 17h (`EPYC`) + VMM-emulated core-scoped `MSR_AMD64_LS_CFG` (`0xc0011020`) on `amdlab`:
  1. **Silent SSBD loss & refcount desync (4/4 runs):** With an HVM64 guest (`hold-p2`) pinned to Core 1 thread 0 (`pCPU 2`) holding `MSR_VIRT_SPEC_CTRL = 0x4` (`SPEC_CTRL_SSBD`, setting Core 1 `MSR_AMD64_LS_CFG[10] = 1`), runtime `xen-hptool cpu-online 3` under Qubes-default `smt=off` caused `init_amd() -> amd_init_ssbd()` on CPU 3 to clear Core 1's `MSR_AMD64_LS_CFG[10]` (`old=0x400 -> new=0x0`) before `amd_get_topology()` and before `cpu_up_helper()` re-offlined CPU 3 with `-EPERM` (under `smt=off`, the re-offline's `stop_machine_run()` incidentally switched `hold-p2` off and back on, restoring `0x400`). Under `xen-hptool smt-enable`, CPU 3 permanently cleared Core 1 `MSR_AMD64_LS_CFG[10]` to `0` while `hold-p2` kept running with `MSR_VIRT_SPEC_CTRL=0x4` (`status->count == 1`), and starting a second HVM64 guest (`hold-p3`) on Core 1 thread 1 (`pCPU 3`) setting `MSR_VIRT_SPEC_CTRL=0x4` incremented `status->count` from `1` to `2`, skipped `set_legacy_ssbd()` (`vcpu3: set=0`), and left `core1: LS_CFG=0x0 bit10=0` for both guests.
  2. **Hypervisor crash under Qubes-default `smt=off` (4/4 runs):** With HVM64 guest `toggle-p2` pinned to Core 1 thread 0 (`pCPU 2`) alternating `MSR_VIRT_SPEC_CTRL` between `0x4` and `0x0`, dom0 invoking `xen-hptool cpu-online 3` (with `smt=off`, no `smt-enable` needed) panicked unmodified Xen 4.22 within 1–9 online attempts (`Panic on CPU 3: CPU feature mismatch: no legacy SSBD`, `amd.c:703`) when vCPU 2 set bit 10 between vCPU 3's `wrmsr(0x0)` and read-back `rdmsr()`.
- **Emulation faithfulness analysis (required by orchestrator):**
  - **Stock QEMU+KVM CPU-model emulation is NOT faithful for this defect.** The code path under test does **not** depend only on what CPUID and family report; it depends directly on hardware-level core-scoped `MSR_AMD64_LS_CFG` (`0xc0011020`) bit 10 read/write behavior.
  - Disassembly of `amdlab`'s Linux `7.0.0-1021-aws` `kvm-amd.ko` and `kvm.ko` confirms zero handlers for `0xc0011020` (only `0xc001011f` `MSR_AMD64_VIRT_SPEC_CTRL` is handled). Under unmodified QEMU 8.2.2 + KVM (`logs/epyc-stock-kvm.log`), Xen's `set_legacy_ssbd()` faults with `#GP[0000]` on `RDMSR 0xc0011020` at `amd.c#set_legacy_ssbd+0x47`, prints `No SSBD controls available`, leaves `amd_legacy_ssbd = false`, skips `amd_setup_legacy_ssbd()`, and does not expose `VIRT_SSBD` (`HVM Default e8b=00100000`, `Support for HVM VMs: RSB`).
  - Even under stock KVM, `logs/epyc-stock-kvm.log` live-confirmed the call ordering: runtime `xen-hptool cpu-online 1` under `smt=off` executes `init_amd() -> amd_init_ssbd() -> set_legacy_ssbd()` (`#GP` at `+0x47`) **before** `amd_get_topology()` logs `Physical Processor ID: 0 / Processor Core ID: 0` and **before** `cpu_up_helper()` returns `-EPERM`.
  - To test unmodified Xen 4.22 end-to-end on `amdlab`, we loaded a 190-line `LD_PRELOAD` KVM userspace MSR shim (`scripts/xl004-ssbd/kvm_lscfg_core.c`) enabling `KVM_CAP_X86_USER_SPACE_MSR` (`KVM_MSR_EXIT_REASON_UNKNOWN`) solely for `0xc0011020`, backed by an atomic per-core array `core_val[vcpu_id / 2]` while injecting `#GP` for all other unknown MSRs. This faithfully tests 100% of unmodified Xen's hypervisor code, while the core-shared hardware MSR property itself is modeled from AMD whitepaper 124441 and Xen's own `core_set_legacy_ssbd()` specification rather than measured on real Zen 1 silicon.
  - **Note on `XEN_SYSCTL_cpu_hotplug` CPU pinning (`sysctl.c:160`):** `arch_do_sysctl()` routes `XEN_SYSCTL_cpu_hotplug` via `continue_hypercall_on_cpu(0, ...)`. Running the guest on Core 1 (`pCPU 2`) while pinning Domain-0 to Core 0 (`pCPU 0`) and onlining Core 1's sibling (`pCPU 3`) keeps the HVM guest uninterrupted on `pCPU 2` during `cpu_up(3)`.
- **Where it ran:**
  - Host `amdlab` (AMD EPYC 7R13 Zen 3 metal, `Linux 7.0.0-1021-aws`, boot_id `3936efa8-4533-4293-b759-5f782ab6c78c`), VM `XL-004-epyc` (`-cpu EPYC,+svm,+topoext,+invtsc,-amd-ssbd,-virt-ssbd,-amd-no-ssb -smp 4,sockets=1,cores=2,threads=2`, `XEN_ARGS=cpuinfo`):
    - Stock KVM probe (`logs/epyc-stock-kvm.log`): `debug` boot_id `30ca2f34-ec58-49b8-ac26-bc33dd02dc5c`, `release` boot_id `07e669dd-7348-4521-9d06-337e32cbf5d4`.
    - VMM-emulated `MSR_AMD64_LS_CFG` runs: `release` run 1 (`logs/epyc-release-run1.log`, boot_id `6481574b-3997-4f35-b9a5-cd5126463d9e`), run 2 (`logs/epyc-release-run2.log`, boot_id `fb9d3dcf-b55f-48d3-b8fc-50916bd7b7a1`), run 3 (`logs/epyc-release-run3.log`, boot_id `ce6cd3ce-9b1d-47e0-bc5b-e0da650e9c65`), and `debug` run 1 (`logs/epyc-debug-run1.log`, boot_id `865b35d5-1b12-45bc-89f0-ea25a156b09c`).
- **Versions:** `xen_version : 4.22.0` (`xen-4.22.0.gz` `debug=n` and `xen-4.22.0~debug.gz` `debug=y`, `gcc (Debian 14.2.0-19) 14.2.0`, `virt_caps : pv hvm hap gnttab-v1`, tree `r44`, no `rpm -q xen-hypervisor` in Debian kit dom0); `amdlab` QEMU `8.2.2`.
- **KSM state:** `amdlab` host `/sys/kernel/mm/ksm/run` = `0` (`mem-merge=off` on QEMU); dom0 `/sys/kernel/mm/ksm/run` = `0` on every boot.
- **Test sources:** `scripts/xl004-ssbd/{kvm_lscfg_core.c,read_lscfg.py,run_xl004_amd_suite.py,xenlab.amdlab,xl004-ssbd-normal,xl004-ssbd-hold,xl004-ssbd-toggle}`.
- **Commands (to reproduce or test a fix against):**

```bash
# On amdlab (or any KVM AMD host with nested=1 and xen44.qcow2):
gcc -O2 -Wall -Wextra -Werror -shared -fPIC scripts/xl004-ssbd/kvm_lscfg_core.c \
  -o /srv/qubes-lab/xenlab/bin/libkvm_lscfg_core.so -ldl

# 1. Stock KVM probe (shows #GP at set_legacy_ssbd+0x47 and init_amd ordering before topology):
XEN_ARGS='cpuinfo' \
QEMU_CPU='EPYC,+svm,+topoext,+invtsc,-amd-ssbd,-virt-ssbd,-amd-no-ssb' \
QEMU_SMP='4,sockets=1,cores=2,threads=2' \
xenlab start XL-004-epyc xen44 debug
xenlab ssh XL-004-epyc 'xl dmesg -c >/dev/null; xen-hptool cpu-online 1 || true; xl dmesg' < /dev/null
xenlab stop XL-004-epyc

# 2. Full reproduction / fix-verification suite (3x release + 1x debug, normal use + desync + crash):
# Copies scripts/xl004-ssbd/xl004-ssbd-{normal,hold,toggle} into /opt/xtf/tests/ and runs
# run_xl004_amd_suite.py epyc with QEMU_PRELOAD=/srv/qubes-lab/xenlab/bin/libkvm_lscfg_core.so.
# After a fix (moving amd_init_ssbd after topology and acquiring ssbd_ls_cfg[core].lock while
# skipping the MSR clear when status->count > 0), hold-p2 + smt-enable + hold-p3 will keep
# core1 LS_CFG=0x400 bit10=1 and 150 iterations of toggle-p2 + cpu-online 3 will not crash Xen.
python3 -u scripts/xl004-ssbd/run_xl004_amd_suite.py epyc
```

- **Decisive lines, verbatim:**

1. Stock unmodified QEMU+KVM (`logs/epyc-stock-kvm.log`) — KVM does not emulate `0xc0011020`, yet `init_amd()` still invokes `set_legacy_ssbd()` before `amd_get_topology()` during runtime `xen-hptool cpu-online 1` under `smt=off`:

```text
(XEN) [000000016e035115] CPU Vendor: AMD, Family 23 (0x17), Model 1 (0x1), Stepping 2 (raw 00800f12)
(XEN) [000000018f0ccc81] Fixup #GP[0000]: ffff82d040288ae7 [amd.c#set_legacy_ssbd+0x47/0xa6] -> ffff82d040288b38
(XEN) [000000018fa7bc47] No SSBD controls available
(XEN) [00000001993b6b59]   Support for HVM VMs: RSB
--- runtime cpu-online 1 under smt=off ---
Prepare to online CPU 1
(XEN) [00000007e318bc6b] Fixup #GP[0000]: ffff82d040288ae7 [amd.c#set_legacy_ssbd+0x47/0xa6] -> ffff82d040288b38
(XEN) [00000007e50924f6] CPU: Physical Processor ID: 0
(XEN) [00000007e55dfa70] CPU: Processor Core ID: 0
```

2. Unmodified `xen44` release with core-scoped `0xc0011020` emulation (`logs/epyc-release-run1.log`; identical across runs 1–3 and `epyc-debug-run1.log`) — silent SSBD loss and `count==2` refcount desync:

```text
(XEN) [0000000190d85bc6]   Support for HVM VMs: MSR_VIRT_SPEC_CTRL RSB
HVM Default ... e8b=02100000
--- START hold-p2 ON pCPU 2 ---
[2026-12-21 10:08:16] HOLD_SSBD_SET msr=0x4
--- LSCFG BEFORE cpu-online 3 ---
core1: LS_CFG=0x400 bit10=1 last_wr_vcpu=2 last_wr_val=0x400
--- lscfg.log core=1/vcpu=3 events ---
[1324.636730] vcpu=3 core=1 R old=0x400 new=0x400 bit10=1
[1324.636748] vcpu=3 core=1 W old=0x400 new=0x0 bit10=0
[1324.940489] vcpu=3 core=1 R old=0x400 new=0x400 bit10=1
[1324.940502] vcpu=3 core=1 W old=0x400 new=0x0 bit10=0
--- LSCFG WITH BOTH hold-p2 AND hold-p3 HOLDING SSBD=1 (count==2) ---
core1: LS_CFG=0x0 bit10=0 last_wr_vcpu=3 last_wr_val=0x0
vcpu2: rd=8 wr=4 set=2 clr=2
vcpu3: rd=6 wr=3 set=0 clr=3
```

3. Unmodified `xen44` release crash under Qubes-default `smt=off` (`logs/epyc-release-run1.log`; identical `Panic on CPU 3` across `epyc-release-run1/2/3` and `epyc-debug-run1`):

```text
(XEN) [   15.470781] Booting processor 3/3 eip 8f000
(XEN) [0000000af437bcbf] Initializing CPU#3
(XEN) [0000000af489bad1] No SSBD controls available
(XEN) [0000000af505da98] ****************************************
(XEN) [0000000af56d223e] Panic on CPU 3:
(XEN) [0000000af5addc9c] CPU feature mismatch: no legacy SSBD
(XEN) [0000000af60eb027] ****************************************
(XEN) [0000000af69ffa3f] Manual reset required ('noreboot' specified)
--- LSCFG LOG TAIL AT CRASH ---
[1344.472647] vcpu=3 core=1 R old=0x0 new=0x0 bit10=0
[1344.472662] vcpu=3 core=1 W old=0x0 new=0x0 bit10=0
[1344.472671] vcpu=3 core=1 R old=0x400 new=0x400 bit10=1
```

- **Normal-use check:** On all 4 runs (3 `release`, 1 `debug`) plus both stock-KVM boots, `test-hvm64-example` passed (`SUCCESS`). On all 4 emulated-MSR runs, `test-hvm64-xl004-ssbd-normal` passed (`NORMAL_OK 5000 toggles verified`, `SUCCESS`), driving 5,000 clean `0 <-> 0x4` transitions on `MSR_VIRT_SPEC_CTRL` with zero faults or panics.
- **Evidence tier:** Emulated CPU model (`EPYC`, AMD Family `0x17`) + VMM-emulated core-scoped `MSR_AMD64_LS_CFG` (`0xc0011020`) via KVM userspace MSR exit on Zen 3 bare metal (`amdlab`), running **unmodified** Xen 4.22 (`release` and `debug`) and XTF HVM64 guests — **not real AMD Family 17h Zen 1 silicon**.

---

LAB V-009-02: reproduced

- **Verdict detail:** Reproduced **all** predicted failure modes on **unmodified** `xen44` (`xen-4.22.0.gz` release in 3 of 3 runs and `xen-4.22.0~debug.gz` debug in 1 of 1 run) under emulated Hygon Family 18h (`Dhyana,vendor=HygonGenuine`) + VMM-emulated core-scoped `MSR_AMD64_LS_CFG` (`0xc0011020`) on `amdlab`:
  1. **Silent SSBD loss & refcount desync (4/4 runs):** Identical to `X44-0322-01` through `init_hygon() -> amd_init_ssbd()` (`hygon.c:40`), clearing Core 1 `MSR_AMD64_LS_CFG[10]` from `0x400` to `0x0` during `xen-hptool cpu-online 3` and `xen-hptool smt-enable`, and leaving `core1: LS_CFG=0x0 bit10=0` (`vcpu3: set=0`) while both `hold-p2` and `hold-p3` hold `MSR_VIRT_SPEC_CTRL=0x4` (`status->count == 2`).
  2. **Both predicted hypervisor crash paths under Qubes-default `smt=off` (4/4 runs):**
     - **3 of 4 runs** (`dhyana-release-run1`, `dhyana-release-run2`, `dhyana-debug-run1`) hit **`Xen BUG at /usr/src/xen-4.22.0/xen/arch/x86/cpu/amd.c:780`** (`BUG_ON(!set_legacy_ssbd(c, enable))`) on **CPU 2** (`CONTEXT: hypervisor (d1v0)`, call trace `amd_set_legacy_ssbd -> guest_wrmsr -> hvm_msr_write_intercept -> svm_vmexit_handler`) right as CPU 3 ran `init_hygon() -> amd_init_ssbd()` and wrote `0x0` between CPU 2's `wrmsr(0x400)` and read-back `rdmsr()`.
     - **1 of 4 runs** (`dhyana-release-run3`) hit **`Panic on CPU 3: CPU feature mismatch: no legacy SSBD`** (`amd.c:703`) when CPU 2 wrote `0x400` between CPU 3's `wrmsr(0x0)` and read-back `rdmsr()`.
- **Emulation faithfulness analysis (required by orchestrator):**
  - Identical MSR faithfulness conclusion to `X44-0322-01`: **stock QEMU+KVM CPU-model emulation is NOT faithful** because the bug depends on core-scoped `MSR_AMD64_LS_CFG` (`0xc0011020`) bit 10 behavior, which Linux 7.0 KVM does not implement (`#GP[0000]` at `amd.c#set_legacy_ssbd+0x47`, `logs/dhyana-stock-kvm.log`).
  - **Additional QEMU/KVM quirk verified live:** Under `-accel kvm`, bare `-cpu Dhyana` overrides the guest CPUID vendor string to host `AuthenticAMD`, causing Xen to run `init_amd()` instead of `init_hygon()`. Passing explicit `vendor=HygonGenuine` (`Dhyana,vendor=HygonGenuine,+svm,+topoext,+invtsc,-amd-ssbd,-virt-ssbd,-amd-no-ssb`) made Xen identify `CPU Vendor: Hygon, Family 24 (0x18), Model 0 (0), Stepping 1` and route through `init_hygon()` -> `hygon_get_topology()` (`CPU 3(2) -> Processor 0, Core 1`).
  - Under stock KVM (`logs/dhyana-stock-kvm.log`), live `xen-hptool cpu-online 1` under `smt=off` confirmed `init_hygon()` calls `amd_init_ssbd() -> set_legacy_ssbd()` (`#GP` at `+0x47`) **before** `hygon_get_topology()` (`CPU 1(2) -> Processor 0, Core 0`) and before `-EPERM`.
  - With `scripts/xl004-ssbd/kvm_lscfg_core.c` modeling core-scoped `0xc0011020`, unmodified Xen 4.22 exercises the full `init_hygon() -> amd_init_ssbd()` and `guest_wrmsr() -> core_set_legacy_ssbd()` paths end to end; only the underlying silicon core-sharing of `MSR_AMD64_LS_CFG[10]` is VMM-emulated rather than measured on real Hygon Family 18h hardware.
- **Where it ran:**
  - Host `amdlab` (boot_id `3936efa8-4533-4293-b759-5f782ab6c78c`), VM `XL-004-dhyana` (`-cpu Dhyana,vendor=HygonGenuine,+svm,+topoext,+invtsc,-amd-ssbd,-virt-ssbd,-amd-no-ssb -smp 4,sockets=1,cores=2,threads=2`, `XEN_ARGS=cpuinfo`):
    - Stock KVM probe (`logs/dhyana-stock-kvm.log`): `debug` boot_id `1a1ed8c2-5450-4dad-b283-6fe0b9a8e316`, `release` boot_id `a299d67a-b754-4286-8ff2-d2c3bf8c6901`.
    - VMM-emulated `MSR_AMD64_LS_CFG` runs: `release` run 1 (`logs/dhyana-release-run1.log`, boot_id `a03b85d0-822b-46b1-822c-6746e5fa9526`), run 2 (`logs/dhyana-release-run2.log`, boot_id `82bc1122-96a2-4c2d-adbb-5f44c6ab71c1`), run 3 (`logs/dhyana-release-run3.log`, boot_id `2f3ad6ec-9ac4-41bf-ac2b-92cae3bbe5d3`), and `debug` run 1 (`logs/dhyana-debug-run1.log`, boot_id `f15474f1-9f10-44ab-a2d6-6c2941fe7742`).
- **Versions & KSM state:** Same unmodified `xen44` (`xen_version : 4.22.0`, `debug=n` and `debug=y`, `gcc 14.2.0`) and `amdlab` QEMU `8.2.2`; `amdlab` host KSM = `0` (`mem-merge=off`), dom0 KSM = `0` on every boot.
- **Commands (to reproduce or test a fix against):** Same setup as `X44-0322-01` using `python3 -u scripts/xl004-ssbd/run_xl004_amd_suite.py dhyana` (with `QEMU_CPU='Dhyana,vendor=HygonGenuine,+svm,+topoext,+invtsc,-amd-ssbd,-virt-ssbd,-amd-no-ssb'`).
- **Decisive lines, verbatim:**

1. Stock unmodified QEMU+KVM (`logs/dhyana-stock-kvm.log`) — confirms `init_hygon()` invokes `set_legacy_ssbd()` before `hygon_get_topology()`:

```text
(XEN) [000000015014ade9] CPU Vendor: Hygon, Family 24 (0x18), Model 0 (0), Stepping 1 (raw 00900f01)
(XEN) [000000016fb263e1] Fixup #GP[0000]: ffff82d040288ae7 [amd.c#set_legacy_ssbd+0x47/0xa6] -> ffff82d040288b38
(XEN) [00000001704d0f55] No SSBD controls available
--- runtime cpu-online 1 under smt=off ---
Prepare to online CPU 1
(XEN) [00000007decc02a2] Fixup #GP[0000]: ffff82d040288ae7 [amd.c#set_legacy_ssbd+0x47/0xa6] -> ffff82d040288b38
(XEN) [00000007e0c72b8e] CPU 1(2) -> Processor 0, Core 0
```

2. Unmodified `xen44` release with core-scoped `0xc0011020` emulation (`logs/dhyana-release-run1.log`) — silent SSBD loss, `count==2` desync, and `Xen BUG at amd.c:780` on CPU 2 (and `Panic on CPU 3` at `amd.c:703` in `logs/dhyana-release-run3.log`):

```text
(XEN) [00000001742823d7]   Support for HVM VMs: MSR_VIRT_SPEC_CTRL RSB IBPB-entry
HVM Default ... e8b=02101000
--- LSCFG BEFORE cpu-online 3 ---
core1: LS_CFG=0x400 bit10=1 last_wr_vcpu=2 last_wr_val=0x400
--- LSCFG WITH BOTH hold-p2 AND hold-p3 HOLDING SSBD=1 (count==2) ---
core1: LS_CFG=0x0 bit10=0 last_wr_vcpu=3 last_wr_val=0x0
vcpu3: rd=6 wr=3 set=0 clr=3
--- CRASH RACE UNDER DEFAULT smt=off (dhyana-release-run1.log) ---
(XEN) [   15.574225] Booting processor 3/3 eip 8f000
(XEN) [0000000ae84aec3d] Initializing CPU#3
(XEN) [   15.578940] Xen BUG at /usr/src/xen-4.22.0/xen/arch/x86/cpu/amd.c:780
(XEN) [   15.585615] ----[ Xen-4.22.0  x86_64  debug=n  Not tainted ]----
(XEN) [   15.588450] CPU:    2
(XEN) [   15.589659] RIP:    e008:[<ffff82d04028e2fd>] amd_set_legacy_ssbd+0x16d/0x16e
(XEN) [   15.592986] RFLAGS: 0000000000010046   CONTEXT: hypervisor (d1v0)
(XEN) [   15.691155] Xen call trace:
(XEN) [   15.692589]    [<ffff82d04028e2fd>] R amd_set_legacy_ssbd+0x16d/0x16e
(XEN) [   15.695622]    [<ffff82d04030d9b3>] S guest_wrmsr+0x903/0xa03
(XEN) [   15.698351]    [<ffff82d04029dfc6>] S svm_asm_do_resume+0x146/0x1a0
(XEN) [   15.701300]    [<ffff82d0402bd3bf>] S hvm_msr_write_intercept+0x4f/0x421
(XEN) [   15.707492]    [<ffff82d04029cfa7>] S svm_vmexit_handler+0xb97/0x11db
--- CRASH RACE UNDER DEFAULT smt=off (dhyana-release-run3.log) ---
(XEN) [0000000ae25890a4] Panic on CPU 3:
(XEN) [0000000ae29a3632] CPU feature mismatch: no legacy SSBD
```

- **Normal-use check:** `test-hvm64-example` (`SUCCESS`) and `test-hvm64-xl004-ssbd-normal` (`NORMAL_OK 5000 toggles verified`, `SUCCESS`) passed on all 4 runs (3 `release`, 1 `debug`), and `test-hvm64-example` passed on both stock-KVM boots.
- **Evidence tier:** Emulated CPU model (`Dhyana,vendor=HygonGenuine`, Hygon Family `0x18`) + VMM-emulated core-scoped `MSR_AMD64_LS_CFG` (`0xc0011020`) via KVM userspace MSR exit on Zen 3 bare metal (`amdlab`), running **unmodified** Xen 4.22 (`release` and `debug`) and XTF HVM64 guests — **not real Hygon Family 18h silicon**.


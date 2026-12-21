# XL-004 lab results: X44-0078-02, X44-0078-03, X44-0322-01, V-009-02

Summary of outcomes:
- `X44-0078-03`: **reproduced** the architectural stale-GPR zero-extension defect across all 5 encodings (`pextrb`, `pextrw`, VEX `vpextrb`, VEX `vpextrw`, EVEX `0f c5` `vpextrw`) in 3 of 3 runs on `xen44` with `CONFIG_HVM_FEP=y` + `hvm_fep`. Crucially, live testing and `xen-syms` codegen checks **disproved** both security-escalation claims from `VERIFY.md`:
  1. **No Xen Ring-0 stack leak** under GCC 14.2.0 `-O2`: disassembly of `xen-syms-4.22.0` (release and debug) and `xen-syms-4.19.6` (release) confirms GCC retains the guest GPR load into `dst.val` before `x86_emulate.c:7208` (`r43`: `7313`), and live runs returned only the guest's own prior low-32-bit GPR bytes (`other=0`).
  2. **Not reachable via MMIO race under stock Qubes config**: on unmodified `xen44` and `xen43` release builds (`CONFIG_HVM_FEP=n`, `unrestricted_guest=1`), `handle_mmio()` validates with `x86_insn_is_mem_access()`, which rejects register-destination `pextr*` (`s->ea.type == OP_REG`) with `X86EMUL_UNHANDLEABLE` (`MMIO emulation failed (1)`) -> `#GP[0000]` before reaching line `7208`.
- `X44-0078-02`, `X44-0322-01`, `V-009-02`: **blocked (hardware)** because none of the available lab hosts exposes `CMPCCXADD`/`CORE_CAPS`, AMD Family 17h legacy SSBD, or Hygon Family 18h.

## Shared environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Lab host (`aws`) | KVM guest on Intel Xeon 6975P-C (Family 6, Model 173), boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM `/sys/kernel/mm/ksm/run` = `0`. Raw CPUID `7:0 edx=bfc04400` (`CORE_CAPS=0`), `7:1 eax=00201c30` (`CMPCCXADD=0`), `rdmsr 0x10a` = `108f06b`, `rdmsr 0x33` (`MSR_TEST_CTRL`) unavailable. |
| Bare-metal hosts checked (read-only) | `perf3bm`: Intel Xeon E-2386G (Family 6, Model 167), `xen-hypervisor-4.19.6-7.fc41.x86_64`, KSM `0`, `xen-cpuid` `Host 7a1=00000000`, `7d0=bc000410`. `perf2bm`: Intel Xeon E-2386G, `xen-hypervisor-4.19.6-9.fc41.x86_64`, KSM `0`, `Host 7a1=00000000`, `7d0=bc000410`. `amd1bm`: AMD Ryzen 7 9700X (Family 26 / `0x1a`, Model 68, Zen 5), `xen-hypervisor-4.19.6-9.fc41.x86_64`, KSM `0`, `Host e8b=711ed205` (`AMD_SSBD` bit 24 = 1), `7a1=00000030`. |
| Nested Xen kit (`xenlab` on `aws`) | `xen44` (`RELEASE-4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, 64 patches) and `xen43` (`RELEASE-4.19.6` + `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9, 84 patches), Debian 13 dom0 (`6.12.122+deb13-amd64`), XTF `453490df6f65`, `mem-merge=off`, dom0 KSM = `0`. |
| Kit differences relevant to these leads | (1) Xen runs nested on KVM with host CPU features masked by the cloud hypervisor (`CMPCCXADD` and `CORE_CAPS` masked off). (2) Compiler is Debian `gcc (Debian 14.2.0-19) 14.2.0`, whereas shipped Qubes OS RPMs are built with Fedora GCC 14.3.1 (`x86_emulate.c:7208` codegen on Fedora GCC 14.3.1 was not checked because no Fedora `xen-syms` debuginfo was installed on bare-metal hosts). (3) dom0 is Debian + `xl`, not Qubes dom0 + `libvirt`/`qubesd`. |

All `xenlab` VMs created by this lane (`XL-004-a`, `XL-004-fep`, `XL-004-r43`) were stopped and their overlays deleted before exit (`logs/xen43-codegen-and-cleanup.log`, `logs/host-cpuids.log`).

---

## LAB X44-0078-03: reproduced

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

## LAB X44-0078-02: blocked hardware (no CMPCCXADD or CORE_CAPS/MSR_TEST_CTRL.SPLITLOCK_DETECT on available hosts)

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

## LAB X44-0322-01: blocked hardware (no AMD Family 17h Zen 1/Zen+ SMT host lacking AMD_SSBD)

HARDWARE-NEEDED X44-0322-01: AMD Family 17h (Zen 1 or Zen+, CPU family `0x17`) SMT host (`threads_per_core > 1`) lacking `X86_FEATURE_AMD_SSBD` (`CPUID 0x80000008.ebx[24] = 0`), `X86_FEATURE_VIRT_SSBD` (`[25] = 0`), and `X86_FEATURE_SSB_NO` (`[26] = 0`), running Xen with `opt_ssbd=0` so `amd_init_ssbd()` (`amd.c:700`) and `amd_setup_legacy_ssbd()` (`amd.c:719`) use the core-shared `MSR_AMD64_LS_CFG[10]` / `ssbd_ls_cfg[]` path during runtime CPU online.

- **Where checked:** `amd1bm`, `aws`, `perf3bm`, `perf2bm` (`logs/host-cpuids.log`).
- **Versions & KSM:** `amd1bm` `xen-hypervisor-4.19.6-9.fc41.x86_64`, KSM `0`; `aws`, `perf3bm`, `perf2bm` are all `GenuineIntel` (KSM `0`).
- **Commands:** `lscpu`, `sudo xl info`, `sudo xen-cpuid` on `amd1bm` (`logs/host-cpuids.log`).
- **Decisive lines, verbatim:**

```text
# amd1bm
Vendor ID:                               AuthenticAMD
Model name:                              AMD Ryzen 7 9700X 8-Core Processor
CPU family:                              26
Model:                                   68
nr_cpus                : 8
cores_per_socket       : 8
threads_per_core       : 1
# xen-cpuid Host e8b (CPUID 0x80000008.ebx):
Host ... e8b=711ed205   (bit 24 X86_FEATURE_AMD_SSBD = 1)
```

Because `amd1bm` is AMD Family `0x1a` (Zen 5) with `X86_FEATURE_AMD_SSBD = 1`, `amd_init_ssbd()` returns immediately at `amd.c:690` (`if (cpu_has_amd_ssbd) return;`), `set_legacy_ssbd()` has no `case 0x1a:` (`amd.c:657-662`), and `amd_setup_legacy_ssbd()` skips `ssbd_ls_cfg` allocation at `amd.c:719` (`family != 0x17 && family != 0x18`). No AMD Family 17h host is available.
- **Normal-use check:** N/A (hardware not present; no changes made on `amd1bm`).
- **Evidence tier:** Host CPUID / hardware probe + source inspection (live test blocked on missing AMD Family 17h Zen 1/Zen+ hardware).

---

## LAB V-009-02: blocked hardware (no Hygon Family 18h SMT host lacking AMD_SSBD)

HARDWARE-NEEDED V-009-02: Hygon Family 18h (`HygonGenuine`, CPU family `0x18`) SMT host (`threads_per_core > 1`) lacking `X86_FEATURE_AMD_SSBD` (`CPUID 0x80000008.ebx[24] = 0`), `VIRT_SSBD` (`[25] = 0`), and `SSB_NO` (`[26] = 0`), running Xen with `opt_ssbd=0` so `init_hygon()` (`hygon.c:40`) calls `amd_init_ssbd()` before `hygon_get_topology()` (`hygon.c:77`) while `ssbd_ls_cfg[]` is active.

- **Where checked:** `aws`, `perf3bm`, `perf2bm`, `amd1bm` (`logs/host-cpuids.log`).
- **Decisive lines, verbatim:** All available hosts are `GenuineIntel` (`aws`, `perf3bm`, `perf2bm`) or `AuthenticAMD` Family 26 (`amd1bm`); no `HygonGenuine` Family 18h system is available.
- **Normal-use check:** N/A (hardware not present).
- **Evidence tier:** Host CPUID / hardware probe (live test blocked on missing Hygon Family 18h hardware).

# XL-063 lab results: X44-0078-02, X44-0078-03, X44-0322-01, V-009-02

## Overview

- `X44-0078-03` (`xen/arch/x86/x86_emulate/x86_emulate.c:7208` in `r44`, `:7313` in `r43`): **reproduced** 3/3 on `xen44` release (`Xen 4.22.0`), 1/1 on `xen44` debug, and 3/3 on `xen43` release (`Xen 4.19.6`) with `CONFIG_HVM_FEP=y` + `hvm_fep` across all 8 register-destination encodings routed through `pextr:` (SSE4.1 `pextrb` r32 and `REX.W`, SSE4.1 `pextrw`, VEX `vpextrb`/`vpextrw`, EVEX `0x0f 0xc5` `vpextrw`, and EVEX `0x0f3a 0x14/0x15` `vpextrb`/`vpextrw`). Emulation retains the guest's stale GPR bits `31:8` (or `31:16`) instead of zero-extending. **Both security-impact concerns from `R/XV-009/VERIFY.md` were refuted:** (1) disassembly of Debian GCC 14.2.0 (`xen44` release/debug, `xen43` release) and shipped Qubes OS 4.3.2 Fedora GCC 14.3.1 (`xen-hypervisor-4.19.6-9.fc41.x86_64` on `perf2bm`), plus live 3-canary probes, confirm zero Xen Ring-0 stack disclosure; (2) `handle_mmio()` validates with `x86_insn_is_mem_access()`, which rejects register-destination `pextr*` before reaching `x86_emulate.c:7208` under stock Qubes config.
- `X44-0078-02` (`xen/arch/x86/x86_emulate/x86_emulate.c:8392` in `r44`, `:8477` in `r43`): **blocked (hardware)** — no reachable host exposes `CMPCCXADD` (`CPUID 0x7:1.EAX[7] = 1`), and Linux 6.8 KVM on `aws` strips `CORE_CAPS` (`CPUID 0x7:0.EDX[30]`) and omits `MSR_TEST_CTRL` (`0x33`) / `IA32_CORE_CAPABILITIES` (`0xcf`) from KVM's MSR lists even though L0 hardware on `aws` has `MSR 0x33 = 0x20000000`. All non-platform parts completed: (1) binary inspection of shipped Qubes OS 4.3.2 `libvirt_driver_libxl.so` and `/usr/share/qubes/templates/libvirt/xen.xml` resolved `VERIFY.md`'s open question, showing Qubes `<cpu mode='host-passthrough'>` only toggles `vmx=0`, `svm=0`, `invtsc=1` and leaves Xen's `hvm_def_cpu_policy` in place (where opt-in `/*a */` `CMPCCXADD` is off by default); (2) live FEP runs of `test-hvm64-xl063-fpu-check` on `xen44` release/debug and `xen43` release confirmed `x86emul_fpu()` stubs (`fnop`, legacy `0xdb 0xe0/e1/e4`, `0xdb 0xe5` `#UD`, and unmasked `#MF`) never hit `x86_emulate.c:8392` and `cmpeqxadd` cleanly injects `#UD` when `CMPCCXADD=0`; (3) disassembly of `xen-syms-4.22.0` and `xen-syms-4.19.6` confirmed the latent NULL `stub.func` dereference chain into `vsnprintf()` `%ph` (`vsprintf.c:377`).
- `X44-0322-01` (`xen/arch/x86/cpu/amd.c:700` in `r44`, `:735` in `r43`): **blocked (hardware)** — requires a real AMD Family 17h Zen 1/Zen+ SMT host lacking `X86_FEATURE_AMD_SSBD` (`CPUID 0x80000008.EBX[24] = 0`) with core-scoped `MSR_AMD64_LS_CFG` (`0xc0011020`) bit 10. Reachable hosts are Intel (`aws`, `perf3bm`, `perf2bm`) or bare-metal AMD Ryzen 7 9700X Zen 5 Family 26 (`amd1bm`, which has `AMD_SSBD=1` and bypasses legacy SSBD); `amdlab` is offline/unreachable. Non-platform checks completed: disassembly of `xen-syms-4.22.0` and shipped Fedora `xen-syms-4.19.6` confirmed `init_amd()` calls `amd_init_ssbd()` before `amd_get_topology()` without locks, `amd_init_ssbd()` calls `panic()` when `set_legacy_ssbd()` fails and `amd_legacy_ssbd` is set, and `cpu_up_helper()` runs `cpu_up()` before checking `!opt_smt`; live `xen-hptool cpu-offline 3` / `cpu-online 3` succeeded on `xen44` release.
- `V-009-02` (`xen/arch/x86/cpu/hygon.c:40` in `r44` and `r43`): **blocked (hardware)** — requires a Hygon Family 18h SMT host lacking `X86_FEATURE_AMD_SSBD` (`CPUID 0x80000008.EBX[24] = 0`) with core-scoped `MSR_AMD64_LS_CFG` (`0xc0011020`) bit 10. No reachable Hygon host exists (`amdlab` is offline/unreachable). Non-platform checks completed: disassembly of `init_hygon()` in both `xen-syms-4.22.0` and shipped Fedora `xen-syms-4.19.6` confirmed `init_hygon()` calls `amd_init_ssbd()` before `CPUID 0x8000001e` topology discovery.

No fix was written. All temporary `xenlab` VMs (`XL-063-r44`, `XL-063-fep`, `XL-063-r43`) were stopped and their overlay disks deleted (`logs/05-cleanup-verification.log`).

## Shared lab environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Nested KVM lab host (`aws`) | Bare-metal `hostname=xenlab` (`virt: none`), Intel Xeon 6527P (Granite Rapids-SP, Family 6, Model 173, Stepping 1, 24C/48T), `Linux 6.8.0-155-generic`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, `/sys/kernel/mm/ksm/run = 0`, `kvm_intel.nested = Y` (`logs/00-hosts-and-kvm-inventory.log`). |
| `xenlab` kit images (`aws`) | `xen44` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches, `image_sha512=78fc8a0fd36dd1ab...bab0e159f3`), `xen43` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches, `image_sha512=6cc2b0cfaabb7ea9...8e06e29305c907bd`). Debian 13.8 PV dom0 (`Linux 6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65`, 4 vCPUs, 8191 MiB RAM, `mem_merge=off`, dom0 KSM `0`. |
| Bare-metal Qubes OS 4.3.2 hosts (read-only) | `perf3bm` (`boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, Intel Xeon E-2386G Rocket Lake, `xen-hypervisor-4.19.6-7.fc41.x86_64`, KSM `0`), `perf2bm` (`hostname=dom0`, `boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`, Intel Xeon E-2386G, `xen-hypervisor-4.19.6-9.fc41.x86_64`, `gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, KSM `0`), `amd1bm` (`boot_id=84cbc385-8dba-4510-a1cb-f7243acf8a93`, AMD Ryzen 7 9700X Zen 5 Family 26 Model 68, `xen-hypervisor-4.19.6-9.fc41.x86_64`, KSM `0`) (`logs/01-baremetal-qubes-readonly.log`). |
| Unreachable hosts verified from `aws2` | `amdlab`, `intlab`, `aws7`, `aws3`, `aws4`, `e2e1` all returned `ssh_rc=255` (`logs/00-hosts-and-kvm-inventory.log`). |
| Kit differences vs Qubes OS | (1) Nested Xen under Intel KVM (no IOMMU, no AMD SVM, KVM strips `CORE_CAPS` / `MSR_TEST_CTRL`); (2) Debian 13 dom0 + `xl` instead of Qubes Fedora dom0 + `libvirt`/`qubesd` (Qubes `xen.xml` and `libvirt_driver_libxl.so` were checked directly on `perf2bm`); (3) Debian GCC 14.2.0 instead of Fedora GCC 14.3.1 (`x86_emulate` codegen was cross-checked directly against `/usr/lib/debug/xen-syms-4.19.6` on `perf2bm`); (4) `CONFIG_HVM_FEP=y` + `hvm_fep` is not enabled in shipped Qubes hypervisors and was rebuilt only for `XL-063-fep` and the second boot of `XL-063-r43` to invoke `x86_emulate()` directly on register-destination `pextr*`. |

---

## X44-0078-03 (`xen/arch/x86/x86_emulate/x86_emulate.c:7208` in `r44`, `:7313` in `r43`)

LAB X44-0078-03: reproduced

- **Verdict detail:** Reproduced the architectural GPR zero-extension defect **3/3 on `xen44` release**, **1/1 on `xen44` debug**, and **3/3 on `xen43` release** (each rebuilt with `CONFIG_UNSUPPORTED=y` + `CONFIG_HVM_FEP=y` and booted with `hvm_fep`). Every one of the 8 register-destination encodings entering `pextr:` (SSE4.1 `pextrb` r32, SSE4.1 `pextrb` `REX.W`, SSE4.1 `pextrw`, VEX `vpextrb`, VEX `vpextrw`, EVEX `0x0f 0xc5` `vpextrw`, EVEX `0x0f3a 0x14` `vpextrb`, and EVEX `0x0f3a 0x15` `vpextrw`) failed zero-extension across all 3 canaries (`24/24` checks per run), returning the guest's stale bits `31:8` (or `31:16`) while zeroing bits `63:32` via 32-bit writeback (`*dst.reg = (uint32_t)dst.val`). The SSE2 `0x0f 0xc5` `pextrw` control (separate path at `x86_emulate.c:5413`) and memory-destination `pextrb` both passed under FEP.
  - **No Xen Ring-0 stack leak (disproved):** Both live 3-canary outputs (`0xffffffffffffffff -> 0x00000000ffffff42`, `0x11223344deadbe00 -> 0x00000000deadbe42`, `0x5566778812345600 -> 0x0000000012345642`) and disassembly of `xen-syms-4.22.0` (Debian GCC 14.2.0), `xen-syms-4.22.0~debug`, `xen-syms-4.19.6` (Debian GCC 14.2.0), and shipped Qubes OS 4.3.2 `xen-syms-4.19.6` (Fedora GCC 14.3.1 on `perf2bm`) prove the compiler does **not** dead-store-eliminate the `dst` zero-initialization (`1272`) or prior guest-GPR load (`1452`/`1506`) into `dst.val`.
  - **Not reachable via stock Qubes MMIO emulation:** In `xen/arch/x86/include/asm/hvm/emulate.h:92`, `handle_mmio()` passes `x86_insn_is_mem_access()` (`xen/arch/x86/x86_emulate/util.c:25-108`) as `hvmemul_ctxt->validate`. For `ea.type == OP_REG`, `x86_insn_is_mem_access()` returns `false` for all `pextr*` opcodes (confirmed in `xen-syms-4.22.0` and `xen-syms-4.19.6` disassembly), causing `hvmemul_validate()` to reject them with `X86EMUL_UNHANDLEABLE` before `pextr:` executes. Reaching `pextr:` with `dst.type == OP_REG` therefore requires `CONFIG_HVM_FEP=y` + `hvm_fep` (off in Qubes), shadow paging (compiled out), or `vm_event` introspection emulation (not active in Qubes).
- **Where it ran:**
  - `XL-063-r44` on `aws` (`xen44` stock release `dom0 boot_id=8f87601f-d756-4d9f-8c65-96d4f3c8f39d` and stock debug `dom0 boot_id=95ef0abc-9a0f-40ea-b7f0-b1b326d9cfcd`, `logs/02-xen44-stock-and-codegen.log`).
  - `XL-063-fep` on `aws` (`xen44` + `CONFIG_HVM_FEP=y` + `hvm_fep`: release `dom0 boot_id=49bba970-55c6-4553-badb-b640922115de` and debug `dom0 boot_id=d4c6c63f-10e4-4e65-b393-988550b5c2bf`, `logs/03-xen44-fep-3x-and-normal.log`).
  - `XL-063-r43` on `aws` (`xen43` stock release `dom0 boot_id=6bf73a42-2538-4b27-b207-00c89f205c5a` and `CONFIG_HVM_FEP=y` + `hvm_fep` release `dom0 boot_id=c2158040-0ed7-4644-8eeb-388be2398be6`, `logs/04-xen43-stock-and-fep.log`).
  - Read-only shipped Qubes binary disassembly on `perf2bm` (`boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8`, `logs/01-baremetal-qubes-readonly.log`).
- **Versions:**
  - `xen44` stock release: `xen_version : 4.22.0`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd` (debug: `build_id : 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`; no `rpm -q xen-hypervisor` in Debian kit dom0).
  - `xen44` + `CONFIG_HVM_FEP=y`: release `build_id : 643a45ef7cb51c464206fb53d8975a12b10b064f`, debug `build_id : 68a3a467ed1bbc8b31c0313181fd1c476cd1fe75`.
  - `xen43` stock release: `xen_version : 4.19.6`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`.
  - `perf2bm` (bare-metal Qubes OS 4.3.2): `xen-hypervisor-4.19.6-9.fc41.x86_64`, `xen_version : 4.19.6`, `cc_compiler : gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`.
- **KSM state:** `aws` host `/sys/kernel/mm/ksm/run = 0` (`mem_merge=off` in QEMU); `XL-063-r44`, `XL-063-fep`, `XL-063-r43` dom0 `/sys/kernel/mm/ksm/run = 0`; `perf2bm` `/sys/kernel/mm/ksm/run = 0`.
- **Commands (exact reproduction and fix-verification commands):**
  Test source in `scripts/xl063-pextr/{Makefile,main.c}`, disassembly helper in `scripts/disasm_xen_syms.py`, full suite runner in `scripts/run_xenlab_suite.sh`. To verify a fix on `xen44` (or `xen43` with `/usr/src/xen-4.19.6` and `/boot/xen-4.19.6.gz`):
  ```bash
  # On aws:
  XEN_ARGS='hvm_fep' /srv/qubes-lab/xenlab/bin/xenlab start XL-FIX-fep xen44 release
  /srv/qubes-lab/xenlab/bin/xenlab copy XL-FIX-fep /srv/qubes-lab/runs/completion-20261212/XL-063/scripts/xl063-pextr /opt/xtf/tests/
  /srv/qubes-lab/xenlab/bin/xenlab ssh XL-FIX-fep '
    set -e
    make -C /opt/xtf -j4
    # Apply fix to /usr/src/xen-4.22.0/xen/arch/x86/x86_emulate/x86_emulate.c here
    sed -i "/CONFIG_UNSUPPORTED/d; /CONFIG_HVM_FEP/d" /usr/src/xen-build/release/.config
    printf "CONFIG_UNSUPPORTED=y\nCONFIG_HVM_FEP=y\n" >> /usr/src/xen-build/release/.config
    make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/release olddefconfig
    make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/release -j4
    cp /usr/src/xen-build/release/xen.gz /boot/xen-4.22.0.gz
    cp /usr/src/xen-build/release/xen-syms /usr/lib/debug/xen-syms-4.22.0
    sync
  ' < /dev/null
  /srv/qubes-lab/xenlab/bin/xenlab reboot XL-FIX-fep release
  for n in 1 2 3; do /srv/qubes-lab/xenlab/bin/xenlab xtf XL-FIX-fep test-hvm64-xl063-pextr; done
  # Unfixed: exit 5 (FAILURE, 24/24 emulated pextr checks retain stale guest GPR bytes).
  # Fixed:   exit 0 (SUCCESS, all 24/24 checks zero-extend to 0x42 / 0x3342 and mem-dst stays 0x8877665544332242).
  /srv/qubes-lab/xenlab/bin/xenlab stop XL-FIX-fep
  ```
- **Decisive lines verbatim:**
  1. `xen44` release + `hvm_fep` Run 1 (`logs/03-xen44-fep-3x-and-normal.log`; identical across Runs 1, 2, 3, `xen44` debug, and `xen43` Runs 1, 2, 3 in `logs/04-xen43-stock-and-fep.log`):
  ```text
  (XEN) [00000001c29dfb1f] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Tue Dec 22 13:03:06 UTC 2026
  (XEN) [00000001c40c7661] Command line: placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 hvm_fep
  [2026-12-22 13:04:17] XL063_PEXTR features: SSE4.1=1 AVX=1 AVX512BW=1 FEP=1
  [2026-12-22 13:04:17]   [native] pextrb (66 0f3a 14, r32)         init=0x11223344deadbe00 -> rax=0x0000000000000042 fault=0x0 (expected=0x0000000000000042)
  [2026-12-22 13:04:17]   [fep]    pextrb (66 0f3a 14, r32)         init=0xffffffffffffffff -> rax=0x00000000ffffff42 fault=0x0 (expected=0x0000000000000042 stale_gpr=0x00000000ffffff42)
  [2026-12-22 13:04:17]   [fep]    pextrb (66 0f3a 14, r32)         init=0x11223344deadbe00 -> rax=0x00000000deadbe42 fault=0x0 (expected=0x0000000000000042 stale_gpr=0x00000000deadbe42)
  [2026-12-22 13:04:17]   [fep]    pextrb (66 48 0f3a 14, REX.W)    init=0x11223344deadbe00 -> rax=0x00000000deadbe42 fault=0x0 (expected=0x0000000000000042 stale_gpr=0x00000000deadbe42)
  [2026-12-22 13:04:17]   [fep]    pextrw (66 0f3a 15, r32)         init=0x11223344deadbe00 -> rax=0x00000000dead3342 fault=0x0 (expected=0x0000000000003342 stale_gpr=0x00000000dead3342)
  [2026-12-22 13:04:17]   [fep]    pextrw (66 0f c5, SSE2 control)  init=0x11223344deadbe00 -> rax=0x0000000000003342 fault=0x0 (expected=0x0000000000003342 stale_gpr=0x00000000dead3342)
  [2026-12-22 13:04:18]   [fep]    vpextrb (VEX 66 0f3a 14, r32)    init=0x11223344deadbe00 -> rax=0x00000000deadbe42 fault=0x0 (expected=0x0000000000000042 stale_gpr=0x00000000deadbe42)
  [2026-12-22 13:04:18]   [fep]    vpextrw (VEX 66 0f3a 15, r32)    init=0x11223344deadbe00 -> rax=0x00000000dead3342 fault=0x0 (expected=0x0000000000003342 stale_gpr=0x00000000dead3342)
  [2026-12-22 13:04:18]   [fep]    vpextrw (EVEX 66 0f c5, r32)     init=0x11223344deadbe00 -> rax=0x00000000dead3342 fault=0x0 (expected=0x0000000000003342 stale_gpr=0x00000000dead3342)
  [2026-12-22 13:04:18]   [fep]    vpextrb (EVEX 66 0f3a 14, r32)   init=0x11223344deadbe00 -> rax=0x00000000deadbe42 fault=0x0 (expected=0x0000000000000042 stale_gpr=0x00000000deadbe42)
  [2026-12-22 13:04:18]   [fep]    vpextrw (EVEX 66 0f3a 15, r32)   init=0x11223344deadbe00 -> rax=0x00000000dead3342 fault=0x0 (expected=0x0000000000003342 stale_gpr=0x00000000dead3342)
  [2026-12-22 13:04:18]   [fep] pextrb mem-dst -> slot=0x8877665544332242 fault=0x0 (expected=0x8877665544332242)
  [2026-12-22 13:04:18] Summary: 24 emulated pextr check(s) failed zero-extension
  test-hvm64-xl063-pextr                   FAILURE
  test-hvm64-xl063-pextr exit_code=5
  ```
  2. `xen-syms` codegen proving `dst.val` is zero-initialized and loaded from guest GPR before `invoke_stub` (no dead-store elimination, no Xen stack leak) in both Debian GCC 14.2.0 (`xen44` release, `logs/02-xen44-stock-and-codegen.log`) and shipped Qubes OS 4.3.2 Fedora GCC 14.3.1 (`perf2bm` `/usr/lib/debug/xen-syms-4.19.6`, `logs/01-baremetal-qubes-readonly.log`):
  ```text
  # xen44 release (GCC Debian 14.2.0-19), dst.val = -0x228(%rbp):
  /usr/src/xen-4.22.0/xen/arch/x86/x86_emulate/x86_emulate.c:1272
    ffff82d0403308be:	48 c7 85 d8 fd ff ff 	movq   $0x0,-0x228(%rbp)
  /usr/src/xen-4.22.0/xen/arch/x86/x86_emulate/x86_emulate.c:1506
    ffff82d040334f4c:	8b 02                	mov    (%rdx),%eax
    ffff82d040334f4e:	48 89 85 d8 fd ff ff 	mov    %rax,-0x228(%rbp)
  /usr/src/xen-4.22.0/xen/arch/x86/x86_emulate/x86_emulate.c:7208 (discriminator 1)
    ffff82d040336067:	48 8d 85 d8 fd ff ff 	lea    -0x228(%rbp),%rax
    ffff82d04033606e:	e8 2d e2 02 00       	call   ffff82d0403642a0 <__x86_indirect_thunk_rcx>
  /usr/src/xen-4.22.0/xen/arch/x86/x86_emulate/x86_emulate.c:8312
    ffff82d0403353e8:	48 8b 85 e8 fd ff ff 	mov    -0x218(%rbp),%rax
    ffff82d0403353ef:	8b 8d d8 fd ff ff    	mov    -0x228(%rbp),%ecx
    ffff82d0403353f5:	48 89 08             	mov    %rcx,(%rax)

  # Qubes 4.3.2 perf2bm xen-syms-4.19.6 (Fedora GCC 14.3.1-4), dst.val = -0x248(%rbp):
  /builddir/build/BUILD/xen-4.19.6-build/xen-4.19.6/xen/arch/x86/x86_emulate/x86_emulate.c:1268
    ffff82d04032a3c3:	b9 06 00 00 00       	mov    $0x6,%ecx
    ffff82d04032a3d3:	f3 48 ab             	rep stos %rax,%es:(%rdi)
  /builddir/build/BUILD/xen-4.19.6-build/xen-4.19.6/xen/arch/x86/x86_emulate/x86_emulate.c:1501
    ffff82d04032e8c0:	8b 00                	mov    (%rax),%eax
    ffff82d04032e8c2:	48 89 85 b8 fd ff ff 	mov    %rax,-0x248(%rbp)
  /builddir/build/BUILD/xen-4.19.6-build/xen-4.19.6/xen/arch/x86/x86_emulate/x86_emulate.c:7313 (discriminator 1)
    ffff82d0403300f3:	48 8d 85 b8 fd ff ff 	lea    -0x248(%rbp),%rax
    ffff82d0403300fa:	e8 21 af 02 00       	call   ffff82d04035b020 <__x86_indirect_thunk_rcx>
  /builddir/build/BUILD/xen-4.19.6-build/xen-4.19.6/xen/arch/x86/x86_emulate/x86_emulate.c:8398
    ffff82d04032ebc0:	48 8b 85 c8 fd ff ff 	mov    -0x238(%rbp),%rax
    ffff82d04032ebc7:	8b 8d b8 fd ff ff    	mov    -0x248(%rbp),%ecx
    ffff82d04032ebcd:	48 89 08             	mov    %rcx,(%rax)
  ```
- **Normal-use check:** On stock `xen44` release/debug, `xen44` + `hvm_fep` release/debug, and `xen43` stock/`hvm_fep` release, `test-hvm64-example` (`SUCCESS`), `test-pv64-example` (`SUCCESS`), `test-hvm64-fpu-exception-emulation` (`SUCCESS` with `hvm_fep`, native pass + `SKIP` without `hvm_fep`), all 9 `[native]` `pextr*` checks (`0x42`/`0x3342`), the emulated SSE2 `0x0f 0xc5` `pextrw` control (`0x3342`), and emulated memory-destination `pextrb` (`0x8877665544332242`) passed with zero Xen console warnings.
- **Evidence tier:** Live nested-Xen XTF execution (`xen44` release 3/3 + debug 1/1; `xen43` release 3/3; KSM `0`, requiring non-default `CONFIG_HVM_FEP=y` + `hvm_fep`) + binary disassembly of Debian GCC 14.2.0 (`xen44`/`xen43`) and shipped Qubes OS 4.3.2 Fedora GCC 14.3.1 (`perf2bm`) `xen-syms`.

---

## X44-0078-02 (`xen/arch/x86/x86_emulate/x86_emulate.c:8392` in `r44`, `:8477` in `r43`)

LAB X44-0078-02: blocked hardware (no reachable host exposes CMPCCXADD; KVM also strips CORE_CAPS and omits MSR_TEST_CTRL)

HARDWARE-NEEDED X44-0078-02: Bare-metal Intel x86-64 host exposing `CMPCCXADD` (`CPUID 0x7:1.EAX[7] = 1`, e.g. Intel Sierra Forest, Arrow Lake, or a Granite Rapids SKU with `CMPCCXADD` enabled) and `CORE_CAPS` (`CPUID 0x7:0.EDX[30] = 1`) / `MSR_TEST_CTRL.SPLITLOCK_DETECT` (`MSR 0x33` bit 29) booting Xen `r44` directly on metal (not nested under Linux 6.8 KVM, which masks `CORE_CAPS` and omits `MSR 0x33`/`0xcf`), to test whether `rmw_cmpccxadd` (`x86_emulate.c:8488-8616`) triggers a non-`#MF`/`#XM` stub exception reaching `x86_emulate.c:8392` with `stub.func == NULL`.

- **Non-platform checks completed (why the trigger is hardware-blocked and Qubes default exposure is settled):**
  1. **Hardware/KVM capability probe (`logs/00-hosts-and-kvm-inventory.log`, `logs/01-baremetal-qubes-readonly.log`, `logs/02-xen44-stock-and-codegen.log`):** None of the reachable hosts expose `CMPCCXADD` (`CPUID 0x7:1.EAX[7] = 0` on `aws` Xeon 6527P Granite Rapids-SP, `perf3bm`/`perf2bm` Xeon E-2386G Rocket Lake, and `amd1bm` Ryzen 7 9700X Zen 5). While L0 on `aws` has `CORE_CAPS=1`, `MSR 0xcf = 0x6ff`, and `MSR 0x33 = 0x20000000` (`SPLITLOCK_DETECT=1`), Linux 6.8 KVM `KVM_GET_SUPPORTED_CPUID` clears `CORE_CAPS` (`7:0 EDX=0xbfc14410`, bit 30 = `0`) and omits `0x33` and `0xcf` from `KVM_GET_MSR_INDEX_LIST` and `KVM_GET_MSR_FEATURE_INDEX_LIST`.
  2. **Qubes `<cpu mode='host-passthrough'>` question settled on shipped Qubes OS 4.3.2 (`perf2bm`, `logs/01-baremetal-qubes-readonly.log`):** Disassembly of `/usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so` (`libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64`) and inspection of `/usr/share/qubes/templates/libvirt/xen.xml:24-33` show that libvirt's `host-passthrough` only iterates explicit `<feature>` children (`vmx=0`, `svm=0`, `invtsc=1`) and passes them to `libxl_cpuid_parse_config()`. It does **not** opt into `hvm_max_cpu_policy` features. Because `cpufeatureset.h:308` marks `CMPCCXADD` opt-in (`/*a */`), Qubes HVM/PVH domains do not receive `vcpu_has_cmpccxadd()` by default even on `CMPCCXADD`-capable hardware.
  3. **Live `x86emul_fpu()` and `CMPCCXADD=0` XTF verification (`test-hvm64-xl063-fpu-check`, `logs/02-xen44-stock-and-codegen.log`, `logs/03-xen44-fep-3x-and-normal.log`, `logs/04-xen43-stock-and-fep.log`):** Under `CONFIG_HVM_FEP=y` + `hvm_fep` on `xen44` release (3/3), `xen44` debug (1/1), and `xen43` release (1/1), emulated `fnop`, legacy 8087/287 NOPs (`0xdb 0xe0`, `0xdb 0xe1`, `0xdb 0xe4`), `0xdb 0xe5` (`#UD` rejected pre-stub), and unmasked x87 `#MF` (`fdivrp` + `0x9b` `fwait` returning `X86EMUL_stub_failure` with `trapnr == X86_EXC_MF`, caught at `x86_emulate.c:8379` before `8392`) all passed cleanly with zero mapcache assertion failures (even in debug builds, because `map_domain_page()` returns directmap VA for `!is_pv_vcpu(v)` at `domain_page.c:76-78`). Emulated `cmpeqxadd` (`c4 e2 79 e4 11`) cleanly injected `#UD` (`0x80060000`) when `CMPCCXADD=0`.
  4. **Binary disassembly confirmation of the latent NULL-dereference sink (`logs/02-xen44-stock-and-codegen.log`, `logs/01-baremetal-qubes-readonly.log`):** In `xen-syms-4.22.0`, `x86_emulate()` zero-initializes local `stub.func` (`movq $0x0,-0x2d8(%rbp)`), `x86_emul_rmw()` returns `-2` (`0xfffffffe`, `X86EMUL_stub_failure`) at `x86_emulate.c:8616` without calling `unmap_domain_page()`, and `vsnprintf()` `%ph` (`vsprintf.c:377`, verified in `xen-syms-4.19.6` at `ffff82d04023d5f5: movzbl 0x0(%r13),%edx`) dereferences the pointer directly without a NULL check.
- **Where it ran:** `aws` (`XL-063-r44`, `XL-063-fep`, `XL-063-r43`) and read-only on `perf3bm`, `perf2bm`, `amd1bm`.
- **Versions & KSM:** Same as shared table above (all hosts and kit dom0s `/sys/kernel/mm/ksm/run = 0`).
- **Commands:** Raw CPUID + `sudo rdmsr 0xcf 0x33` + KVM ioctl probe (`logs/00-hosts-and-kvm-inventory.log`), `xen-cpuid` and `libvirt_driver_libxl.so` inspection (`logs/01-baremetal-qubes-readonly.log`), and `scripts/xl063-fpu-check/{Makefile,main.c}` via `scripts/run_xenlab_suite.sh`.
- **Decisive lines verbatim:**
  ```text
  # aws bare-metal L0 vs KVM (logs/00-hosts-and-kvm-inventory.log):
  L0 CPUID(0x7, 0x0): EAX=0x00000002 EBX=0xf3bfb7ef ECX=0xfb417ffe EDX=0xffdd4432
  L0 CPUID(0x7, 0x1): EAX=0x40201d30 EBX=0x00000001 ECX=0x00000000 EDX=0x000e4000
  L0 CMPCCXADD (7.1 EAX[7]) = 0
  L0 ARCH_CAPS (7.0 EDX[29]) = 1, CORE_CAPS (7.0 EDX[30]) = 1
  L0 rdmsr 0xcf (IA32_CORE_CAPABILITIES): rc=0 val=0x00000000000006ff err=
  L0 rdmsr 0x33 (MSR_TEST_CTRL): rc=0 val=0x0000000020000000 err=
  KVM_SUPPORTED CPUID(0x7, 0x0): EAX=0x00000002 EBX=0xf1bf27eb ECX=0x1b415f6e EDX=0xbfc14410
    KVM CORE_CAPS (7.0 EDX[30]) = 0
  KVM_SUPPORTED CPUID(0x7, 0x1): EAX=0x00201c30 EBX=0x00000000 ECX=0x00000000 EDX=0x00004000
    KVM CMPCCXADD (7.1 EAX[7]) = 0
  KVM MSR 0x33 (MSR_TEST_CTRL): in_msr_list=False in_feature_list=False
  KVM MSR 0xcf (IA32_CORE_CAPABILITIES): in_msr_list=False in_feature_list=False

  # Live xen44 release & debug + hvm_fep (logs/03-xen44-fep-3x-and-normal.log):
  [2026-12-22 13:04:19] XL063_FPU_CHECK: CPUID(7,0).max_sub=2 CPUID(7,1).EAX=0x00001c30 CMPCCXADD=0 FEP=1
  [2026-12-22 13:04:19]   [fep] fnop=0x0 db_e0=0x0 db_e1=0x0 db_e4=0x0 db_e5=0x80060000(exp #UD=0x80060000) unmasked_mf=0x80100000(exp #MF=0x80100000)
  [2026-12-22 13:04:19]   [fep] cmpeqxadd (CMPCCXADD=0) -> fault=0x80060000 (exp #UD=0x80060000)
  test-hvm64-xl063-fpu-check               SUCCESS

  # x86_emul_rmw emulation_stub_failure (xen-syms-4.22.0, logs/02-xen44-stock-and-codegen.log):
  /usr/src/xen-4.22.0/xen/arch/x86/x86_emulate/x86_emulate.c:8616
    ffff82d040356e8c:	b8 fe ff ff ff       	mov    $0xfffffffe,%eax
    ffff82d040356e91:	e9 7c e6 ff ff       	jmp    ffff82d040355512 <x86_emul_rmw+0xd2>
  ```
- **Normal-use check:** `test-hvm64-xl063-fpu-check`, `test-hvm64-fpu-exception-emulation`, `test-hvm64-example`, and `test-pv64-example` all returned `SUCCESS` on `xen44` release/debug + `hvm_fep` and `xen43` release + `hvm_fep`.
- **Evidence tier:** Live hardware/KVM CPUID & MSR probes + live nested-Xen FEP XTF checks (`x86emul_fpu` and `CMPCCXADD=0`) + read-only shipped Qubes `libvirt_driver_libxl.so` & `xen-syms` disassembly (live `rmw_cmpccxadd` stub-fault trigger blocked on missing `CMPCCXADD` + `MSR_TEST_CTRL` hardware).

---

## X44-0322-01 (`xen/arch/x86/cpu/amd.c:700` in `r44`, `:735` in `r43`)

LAB X44-0322-01: blocked hardware (no reachable AMD Family 17h Zen 1/Zen+ SMT host lacking AMD_SSBD)

HARDWARE-NEEDED X44-0322-01: Bare-metal AMD Family 17h Zen 1 or Zen+ host (e.g. Ryzen 1xxx/2xxx or EPYC 7001 Naples) with SMT enabled in BIOS (`x86_num_siblings == 2`) and without `X86_FEATURE_AMD_SSBD` (`CPUID 0x80000008.EBX[24] = 0`) or `SSB_NO` (`EBX[26] = 0`), running Xen `r44`/`r43` (with default `opt_ssbd=0`) so hardware core-scoped `MSR_AMD64_LS_CFG` (`0xc0011020`) bit 10 is used by `amd_init_ssbd()` and `core_set_legacy_ssbd()`. None of the reachable hosts provide this platform (`aws`, `perf3bm`, `perf2bm` are Intel; `amd1bm` is AMD Ryzen 7 9700X Zen 5 Family 26 with `AMD_SSBD=1`; `amdlab` is offline/unreachable; Intel KVM on `aws` neither runs AMD SVM nor implements `0xc0011020`).

- **Non-platform checks completed:**
  1. **Host inventory (`logs/00-hosts-and-kvm-inventory.log`, `logs/01-baremetal-qubes-readonly.log`):** Verified `amd1bm` is `AMD Ryzen 7 9700X` (Family 26 / `0x1a`, Model 68) with `xen-cpuid` `Host e8b=711ed205` (`AMD_SSBD` bit 24 = `1`), so `amd_init_ssbd()` returns early at `amd.c:690` (`and $0x5000000,%edx; jne` in `xen-syms`). Verified `aws` KVM omits `0xc0011020` and `0xc001011f` from `KVM_GET_MSR_INDEX_LIST` and lacks AMD SVM. Verified `amdlab` is unreachable (`ssh_rc=255`).
  2. **Disassembly of `xen-syms-4.22.0` (`logs/02-xen44-stock-and-codegen.log`) and shipped Qubes OS 4.3.2 `xen-syms-4.19.6` (`logs/01-baremetal-qubes-readonly.log`):**
     - `init_amd()` calls `amd_init_ssbd()` (`ffff82d04028e4db`) strictly before `amd_get_topology()` (`ffff82d04028e5b2: mov $0x8000001e,%eax`).
     - `amd_init_ssbd()` invokes `set_legacy_ssbd.isra.0` (`ffff82d04028e13c`) with no lock acquisition or `ssbd_ls_cfg` check, and jumps to `panic()` (`ffff82d04028e162`) if it returns `false` while `amd_legacy_ssbd != 0`.
     - `cpu_up_helper()` calls `cpu_up()` (`ffff82d0403268cf` on `r44`, `ffff82d040321d1f` on `r43`) strictly before testing `opt_smt` (`ffff82d0403268f0` on `r44`, `ffff82d040321d40` on `r43`) and calling `cpu_down()`.
  3. **Normal-use CPU hotplug check (`logs/02-xen44-stock-and-codegen.log`):** On stock `xen44` release (`XL-063-r44`), `xen-hptool cpu-offline 3` and `xen-hptool cpu-online 3` succeeded cleanly (`Removing cpu 3 from runqueue 0` / `Adding cpu 3 to runqueue 0`), confirming the `XEN_SYSCTL_cpu_hotplug` path works in the kit.
- **Where it ran:** Read-only probes on `amd1bm`, `perf2bm`, `perf3bm`, `aws`, plus normal-use hotplug on `XL-063-r44` (`xen44` release).
- **Versions & KSM:** Same as shared table above (all hosts and kit dom0s `/sys/kernel/mm/ksm/run = 0`).
- **Decisive lines verbatim:**
  ```text
  # amd1bm bare-metal Qubes OS 4.3.2 (logs/01-baremetal-qubes-readonly.log):
  Model name:                              AMD Ryzen 7 9700X 8-Core Processor
  CPU family:                              26
  Model:                                   68
  Host                            178bf3ff:76d8320b:2fd3fbff:644037ff:0000000f:f1bf97ab:19405fce:00000780:711ed205:...
  # (e8b=0x711ed205 -> bit 24 AMD_SSBD = 1, bypassing legacy MSR_AMD64_LS_CFG)

  # xen-syms-4.22.0 disassembly (logs/02-xen44-stock-and-codegen.log):
  --- init_amd ---
    ffff82d04028e4db:	e8 10 fc ff ff       	call   ffff82d04028e0f0 <amd_init_ssbd>
    ...
    ffff82d04028e5b2:	b8 1e 00 00 80       	mov    $0x8000001e,%eax   # amd_get_topology()
  --- amd_init_ssbd ---
    ffff82d04028e13c:	e8 0f fa ff ff       	call   ffff82d04028db50 <set_legacy_ssbd.isra.0>
    ffff82d04028e152:	80 3d 47 92 0d 00 00 	cmpb   $0x0,0xd9247(%rip) # <amd_legacy_ssbd>
    ffff82d04028e162:	e8 59 fe fc ff       	call   ffff82d04025dfc0 <panic>
  --- cpu_up_helper ---
    ffff82d0403268cf:	e8 0c 0b ef ff       	call   ffff82d0402173e0 <cpu_up>
    ffff82d0403268f0:	80 3d 33 28 14 00 00 	cmpb   $0x0,0x142833(%rip) # <opt_smt>

  # Normal-use CPU hotplug on XL-063-r44 (logs/02-xen44-stock-and-codegen.log):
  (XEN) [   21.696925] Removing cpu 3 from runqueue 0
  (XEN) [   21.706276] Adding cpu 3 to runqueue 0
  ```
- **Normal-use check:** `xen-hptool cpu-offline 3` / `cpu-online 3` and stock XTF domains (`test-hvm64-example`, `test-pv64-example`) succeeded on `XL-063-r44`.
- **Evidence tier:** Hardware CPUID/MSR inventory + `xen-syms` binary disassembly + normal-use Intel CPU hotplug baseline; live AMD Family 17h legacy-SSBD race **not executed** (`blocked: hardware`).

---

## V-009-02 (`xen/arch/x86/cpu/hygon.c:40` in `r44` and `r43`)

LAB V-009-02: blocked hardware (no reachable Hygon Family 18h SMT host lacking AMD_SSBD)

HARDWARE-NEEDED V-009-02: Bare-metal Hygon Family 18h (`HygonGenuine`, Dhyana) host with SMT enabled (`x86_num_siblings == 2`) and without `X86_FEATURE_AMD_SSBD` (`CPUID 0x80000008.EBX[24] = 0`) or `SSB_NO` (`EBX[26] = 0`), running Xen `r44`/`r43` (default `opt_ssbd=0`) so `init_hygon()` (`hygon.c:40`) reaches `amd_init_ssbd()` on hardware core-scoped `MSR_AMD64_LS_CFG` (`0xc0011020`) bit 10. No reachable Hygon host exists (`aws`, `perf3bm`, `perf2bm` are Intel; `amd1bm` is AMD Zen 5 Family 26; `amdlab` is offline/unreachable).

- **Non-platform checks completed:**
  - Confirmed via disassembly of `init_hygon()` in both `xen-syms-4.22.0` (`logs/02-xen44-stock-and-codegen.log`) and shipped Qubes OS 4.3.2 `xen-syms-4.19.6` (`logs/01-baremetal-qubes-readonly.log`) that `init_hygon()` calls `amd_init_ssbd()` strictly before `hygon_get_topology()` (`CPUID 0x8000001e`), sharing the exact unlocked `set_legacy_ssbd()` / `panic()` / `cpu_up_helper()` path verified above for `X44-0322-01`.
- **Where it ran:** Read-only hardware inventory (`aws`, `perf3bm`, `perf2bm`, `amd1bm`) and `xen-syms` disassembly (`XL-063-r44`, `perf2bm`).
- **Versions & KSM:** Same as shared table above (all hosts `/sys/kernel/mm/ksm/run = 0`).
- **Decisive lines verbatim:**
  ```text
  # xen-syms-4.22.0 init_hygon() (logs/02-xen44-stock-and-codegen.log):
  ffff82d04028fbb9:	e8 82 e7 ff ff       	call   ffff82d04028e340 <amd_init_de_cfg>
  ffff82d04028fbd1:	e8 1a e5 ff ff       	call   ffff82d04028e0f0 <amd_init_ssbd>
  ffff82d04028fbea:	e8 41 f5 ff ff       	call   ffff82d04028f130 <display_cacheinfo>
  ...
  ffff82d04028fc2a:	b8 1e 00 00 80       	mov    $0x8000001e,%eax   # hygon_get_topology()

  # Qubes 4.3.2 perf2bm xen-syms-4.19.6 init_hygon() (logs/01-baremetal-qubes-readonly.log):
  ffff82d04028d619:	e8 42 e6 ff ff       	call   ffff82d04028bc60 <amd_init_de_cfg>
  ffff82d04028d631:	e8 ba e3 ff ff       	call   ffff82d04028b9f0 <amd_init_ssbd>
  ffff82d04028d68a:	b8 1e 00 00 80       	mov    $0x8000001e,%eax   # hygon_get_topology()
  ```
- **Normal-use check:** Same `XL-063-r44` baseline as `X44-0322-01` (no Hygon hardware available).
- **Evidence tier:** Hardware inventory + `xen-syms` binary disassembly; live Hygon Family 18h execution **not executed** (`blocked: hardware`).

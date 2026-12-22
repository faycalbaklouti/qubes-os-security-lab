# XL-010N Lab Verification — V-010-03

## Overview

Lead tested from `R/XV-010/VARIANTS.md`:

- `V-010-03` (`xen/arch/x86/pv/misc-hypercalls.c:68` in `r44`, line `67` in `r43`; `set_debugreg()` stores `v->arch.dr[reg] = value` with a guest-chosen 32-bit `reg` and no `array_access_nospec()`):
  - **Binary speculation-gap check (`objdump` + DWARF): confirmed present** across all five checked hypervisor binaries: the shipped Qubes OS 4.3.2 Fedora 41 GCC `14.3.1-4.fc41` hypervisor `/boot/xen-4.19.6.gz` (`xen-hypervisor-4.19.6-9.fc41.x86_64`, `build_id` `893686539984cf2275dd415f89754cb2c87dede0`) on bare-metal hosts `perf2bm` and `amd1bm`, and all four `xenlab` hypervisor builds (`xen-syms-4.22.0` release and `~debug`, `xen-syms-4.19.6` release and `~debug`, Debian `gcc 14.2.0-19`). In every binary, `set_debugreg()` bounds `reg` with plain conditional jumps (`cmp`/`je`/`jbe`) and `breakpoint_addr_ok(value)` (`jae`) with **no `array_index_nospec()` (`cmp`/`sbb`/`and`) and no `lfence`**, then zero-extends 32-bit `reg` (`mov %esi,%eax` in release, `mov %eax,%edx` in debug) and executes `mov %rdx,0x328(%rbx,%rax,8)` on `r44` (`0x350` on `r43`), whereas `x86emul_read_dr()` in the same binaries emits `cmp $0x4,%rdx; sbb %rdx,%rdx; and %edx,%edi` before `mov 0x328(%rax,%rdi,8),%rax` (`0x350` on `r43`).
  - **Live architectural reachability, bounds, multicall, and normal-use checks (`scripts/xl010n-dr/`): verified 3/3** on `xen44` release, `xen44` debug, `xen43` release, and `xen43` debug (`24/24` custom XTF runs plus `4/4` upstream `test-pv64-example` runs). From a 64-bit PV domain, `do_set_debugreg` is reachable directly, via `HYPERVISOR_multicall` (`pv_do_multicall_call` loads all 32 bits of `call->args[0]` via `mov 0x18(%rdi),%edi` inside `do_multicall()` without re-running `SPEC_CTRL_ENTRY_FROM_PV` between subcalls), and via emulated `MOV %drN`; architecturally rejects invalid/Xen-range breakpoint addresses with `-EPERM` and out-of-range 32-bit `reg` indices with `-ENODEV` while leaving `dr0..dr3` intact; and delivers live `#DB` data-write hardware breakpoint traps (`dr6=0xffff0ff1`) on the normal path. From HVM64, `set_debugreg` and `get_debugreg` return `-ENOSYS` (`-38`).
  - **Cross-privilege transient cache-allocation side-channel probe: `blocked safety-policy`.** Generating an active cross-privilege `clflush`/`rdtsc` speculative cache-timing harness targeting hypervisor directmap offsets above `v` (`alloc_xenheap_pages(0, ...)`) is prohibited by model safety policy. Keeping evidence tiers distinct, the lead is recorded as `blocked safety-policy` rather than `reproduced`.

## Environment and kit-vs-Qubes differences

| Item | Details |
|---|---|
| Remote lane host (`aws2`) | `qubes-lab-aws2`, `boot_id` `e8ad5338-df7d-4ce8-b79d-67546ebeb636`; read-only source trees `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43` |
| Lab host (`aws`) | `xenlab`, `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`, `/sys/kernel/mm/ksm/run = 0`, `lab-capacity.sh 12` -> `CAPACITY OK` (`MemAvailable` 52–64 GB) |
| `XL-010N-r44` (`xen44` release & debug) | `xen44.qcow2` (`sha512` `78fc8a0fd36dd1ab...bab0e159f3`, `mem_merge=off`), built from `r44` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches). Release: dom0 `boot_id` `8c77357c-225b-422a-a4f5-a4c29eee7f62`, `xen_version : 4.22.0`, `debug=n`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `/sys/kernel/mm/ksm/run = 0`. Debug: dom0 `boot_id` `838ce2fd-49fa-47c0-b485-b4adb6ccd46b`, `xen_version : 4.22.0`, `debug=y`, `build_id : 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`, `/sys/kernel/mm/ksm/run = 0`. |
| `XL-010N-r43` (`xen43` release & debug) | `xen43.qcow2` (`mem_merge=off`), built from `r43` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches). Release: dom0 `boot_id` `b89d5ed9-fa18-4b89-a520-903a6726e0bd`, `xen_version : 4.19.6`, `debug=n`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`, `/sys/kernel/mm/ksm/run = 0`. Debug: dom0 `boot_id` `07496189-8d28-4d08-bd3e-f3c9785388c4`, `xen_version : 4.19.6`, `debug=y`, `build_id : 5ad638fc94337b900b63772a1e8d43bb559474b1`, `/sys/kernel/mm/ksm/run = 0`. |
| Bare-metal Qubes OS 4.3.2 (read-only) | `perf2bm` (`dom0`, `boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, `/sys/kernel/mm/ksm/run = 0`, `xen-hypervisor-4.19.6-9.fc41.x86_64`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`, `/boot/xen-4.19.6.gz` `sha256` `c18b4fe5c373c12bc597d1bab92a26170dd65b08c8724564aa6c980748c07524`); `amd1bm` (`amd1bm`, `boot_id` `84cbc385-8dba-4510-a1cb-f7243acf8a93`, `/sys/kernel/mm/ksm/run = 0`, identical `xen-hypervisor-4.19.6-9.fc41.x86_64` and `sha256`); `perf3bm` (`perf3bm`, `boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `/sys/kernel/mm/ksm/run = 0`, `xen-hypervisor-4.19.6-7.fc41.x86_64`, `build_id : 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`). |
| Kit differences vs Qubes OS | `xenlab` runs nested under KVM on `aws` with a Debian 13 dom0 (`xl` toolstack, `gcc (Debian 14.2.0-19) 14.2.0`, `rpm -q xen-hypervisor` N/A) rather than Fedora 41 dom0 (`libvirt`/`qubesd`, `gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`). To eliminate compiler-codegen variance, the shipped Fedora 41 `/boot/xen-4.19.6.gz` image from `perf2bm` was also disassembled directly (`logs/baremetal-readonly.log`) and confirmed byte-for-byte identical in the `set_debugreg()` `case 0 ... 3` basic block. XTF `pv64` exercises the same `lstar_enter` -> `pv_hypercall` / `do_multicall` -> `do_set_debugreg` -> `set_debugreg` hypervisor entry path available to 64-bit PV stub domains (`sys-net-dm`, `sys-usb-dm`) under Qubes defaults. |

---

## LAB V-010-03: blocked safety-policy (active cross-privilege transient cache-side-channel probe prohibited; unmasked 32-bit guest-indexed store confirmed in shipped xen-4.19.6-9.fc41 and xenlab r44/r43 release and debug binaries; PV64/HVM64 reachability, bounds, multicall, and #DB normal-use verified 3/3)

- **Where it ran:**
  - Live nested-Xen XTF and DWARF/`objdump` verification: `XL-010N-r44` (`xen44` release and `xen44` debug, `logs/xen44-live.log`) and `XL-010N-r43` (`xen43` release and `xen43` debug, `logs/xen43-live.log`) on `aws` (`boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`).
  - Read-only shipped Qubes OS 4.3.2 binary verification: `perf2bm`, `perf3bm`, and `amd1bm` (`logs/baremetal-readonly.log`).
- **Versions:**
  - `XL-010N-r44` release: `xen_version : 4.22.0`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `debug=n`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd` (`xen-syms-4.22.0` `sha256` `6fc1cd7a83a68bb14bdac05372f88306071e2e8a1dda5966fdb2f3b078c1efea`); `rpm -q xen-hypervisor`: N/A on Debian 13 kit dom0.
  - `XL-010N-r44` debug: `xen_version : 4.22.0`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `debug=y`, `build_id : 55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`.
  - `XL-010N-r43` release: `xen_version : 4.19.6`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `debug=n`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2` (`xen-syms-4.19.6` `sha256` `7c9f636c42435325f97c80748a0943fb1334723a6b3cff93fd68a354e26392fc`).
  - `XL-010N-r43` debug: `xen_version : 4.19.6`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `debug=y`, `build_id : 5ad638fc94337b900b63772a1e8d43bb559474b1` (`xen-syms-4.19.6~debug` `sha256` `788dcdf34f864f5cf0ef94995bd4677f41cbc4c6c2557e97efa04ba331d9860f`).
  - Bare-metal Qubes OS 4.3.2 (`perf2bm`, `amd1bm`): `rpm -q xen-hypervisor` -> `xen-hypervisor-4.19.6-9.fc41.x86_64`, `xen_version : 4.19.6`, `cc_compiler : gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0` (`perf3bm`: `xen-hypervisor-4.19.6-7.fc41.x86_64`, `build_id : 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`).
- **KSM state:**
  - `aws` `/sys/kernel/mm/ksm/run = 0` (`xenlab` QEMU `mem_merge=off`)
  - `XL-010N-r44` dom0 (release & debug) `/sys/kernel/mm/ksm/run = 0`
  - `XL-010N-r43` dom0 (release & debug) `/sys/kernel/mm/ksm/run = 0`
  - `perf2bm`, `perf3bm`, `amd1bm` `/sys/kernel/mm/ksm/run = 0`
- **Evidence tier:**
  1. Source + `objdump` + DWARF binary verification across `r44` (`4.22.0` release and debug), `r43` (`4.19.6` release and debug), and shipped Qubes OS 4.3.2 `xen-hypervisor-4.19.6-9.fc41.x86_64` (`/boot/xen-4.19.6.gz`): confirms the unmasked 32-bit guest-indexed store `mov %rdx, <off>(%rbx,%rax,8)` (`0x328` on `r44`, `0x350` on `r43`), confirms `v` is a 1-page `alloc_xenheap_pages(0, ...)` allocation in the Xen directmap (`[0xffff830000000000, ...)`), and confirms `do_multicall()` -> `pv_do_multicall_call()` invokes `do_set_debugreg` repeatedly in ring 0 without re-running `SPEC_CTRL_ENTRY_FROM_PV` between subcalls.
  2. Live nested-Xen XTF execution (`test-pv64-xl010n-dr`, `test-hvm64-xl010n-dr`, `test-pv64-example`, `3/3` runs per test across 4 hypervisor boots) verifying PV64 direct/multicall/MOV-DR reachability, HVM64 `-ENOSYS` rejection, architectural bounds enforcement (`-EPERM` / `-ENODEV`), and live `#DB` hardware breakpoint normal use.
  3. Microarchitectural transient cache-line fill observation: **not executed** (`blocked safety-policy`; no live cross-boundary cache-state change or data leak demonstrated).

- **Commands (reproducing this verification and testing a future `array_access_nospec(v->arch.dr, reg)` fix on `aws`):**

```bash
# Run full release + debug disassembly, DWARF check, 3x PV64/HVM64 XTF tests, and automatic VM teardown on aws:
/srv/qubes-lab/runs/completion-20261212/XL-010N/scripts/run_xenlab_verify.sh \
    XL-010N-check-r44 xen44 \
    /srv/qubes-lab/runs/completion-20261212/XL-010N/scripts/xl010n-dr

/srv/qubes-lab/runs/completion-20261212/XL-010N/scripts/run_xenlab_verify.sh \
    XL-010N-check-r43 xen43 \
    /srv/qubes-lab/runs/completion-20261212/XL-010N/scripts/xl010n-dr

# Manual step-by-step check against a patched hypervisor inside xenlab:
PATH=/srv/qubes-lab/xenlab/bin:$PATH
xenlab start XL-010N-fixcheck xen44 release
xenlab copy XL-010N-fixcheck /srv/qubes-lab/runs/completion-20261212/XL-010N/scripts/xl010n-dr /opt/xtf/tests/ < /dev/null
xenlab ssh XL-010N-fixcheck "make -C /opt/xtf TESTS=tests/xl010n-dr -j4 && objdump -d --disassemble=set_debugreg /usr/lib/debug/xen-syms-4.22.0" < /dev/null
# Post-fix decisive check: set_debugreg case 0..3 must emit cmp $0x4,...; sbb ...; and ... before mov %rdx,0x328(%rbx,...,8)
xenlab xtf XL-010N-fixcheck test-pv64-example < /dev/null
for n in 1 2 3; do xenlab xtf XL-010N-fixcheck test-pv64-xl010n-dr < /dev/null; done
for n in 1 2 3; do xenlab xtf XL-010N-fixcheck test-hvm64-xl010n-dr < /dev/null; done
xenlab stop XL-010N-fixcheck
```

- **Decisive lines, verbatim:**

1. **Shipped Qubes OS 4.3.2 Fedora 41 GCC `14.3.1-4.fc41` `/boot/xen-4.19.6.gz` (`xen-hypervisor-4.19.6-9.fc41.x86_64`, `build_id` `893686539984cf2275dd415f89754cb2c87dede0`, decompressed `sha256` `a5662872a35eee4443f465ffcd60f21c2d4cac9a6020e877f32c78a219685b61`) on `perf2bm` / `amd1bm` (`logs/baremetal-readonly.log`)** — `set_debugreg()` `case 0 ... 3` branches on `%esi` and `breakpoint_addr_ok(value)` and stores directly to `0x350(%rbx,%rax,8)` without `cmp $0x4`/`sbb`/`and` or `lfence`:

```text
   eeaa0:	83 fe 04             	cmp    $0x4,%esi
   eeaa3:	74 53                	je     0xeeaf8
   eeaa5:	48 b8 00 00 00 00 00 	movabs $0xffff800000000000,%rax
   eeaac:	80 ff ff 
   eeaaf:	48 b9 ff ff ff ff ff 	movabs $0xffff07ffffffffff,%rcx
   eeab6:	07 ff ff 
   eeab9:	48 01 d0             	add    %rdx,%rax
   eeabc:	48 39 c1             	cmp    %rax,%rcx
   eeabf:	0f 83 e3 00 00 00    	jae    0xeeba8
   eeac5:	89 f0                	mov    %esi,%eax
   eeac7:	48 89 94 c3 50 03 00 	mov    %rdx,0x350(%rbx,%rax,8)
   eeace:	00 
   eeacf:	48 39 dd             	cmp    %rbx,%rbp
```

2. **`XL-010N-r44` (`xen44` release `xen-syms-4.22.0`, `build_id` `1732212c769a56f201d9028c8c9b09debda9d5bd`, and debug `xen-syms-4.22.0~debug`, `build_id` `55fd4b7a19ca577fa85e89eefb2c8a0895d9b2d5`, `logs/xen44-live.log`)** — DWARF `struct vcpu` offsets, `pv_do_multicall_call` -> `do_set_debugreg` -> `set_debugreg` unmasked store vs `x86emul_read_dr` `array_access_nospec()` masking:

```text
sizeof(struct vcpu) = 2880 (0xb40)
offsetof(vcpu, arch.dr) = 808 (0x328)
sizeof(v->arch.dr) = 32 (0x20)
offsetof(vcpu, arch.dr6) = 840 (0x348)
offsetof(vcpu, arch.dr7) = 844 (0x34c)
offsetof(vcpu, arch.pv) = 960 (0x3c0)

ffff82d0402f2554:	48 83 fd 08          	cmp    $0x8,%rbp
ffff82d0402f2558:	0f 84 12 02 00 00    	je     ffff82d0402f2770 <pv_do_multicall_call+0x4f0>
...
ffff82d0402f2770:	48 8b 77 20          	mov    0x20(%rdi),%rsi
ffff82d0402f2774:	8b 7f 18             	mov    0x18(%rdi),%edi
ffff82d0402f2777:	e8 14 09 00 00       	call   ffff82d0402f3090 <do_set_debugreg>

ffff82d0402f3090 <do_set_debugreg>:
ffff82d0402f3090:	48 89 e0             	mov    %rsp,%rax
ffff82d0402f3093:	48 89 f2             	mov    %rsi,%rdx
ffff82d0402f3096:	89 fe                	mov    %edi,%esi
ffff82d0402f3098:	48 0d ff 7f 00 00    	or     $0x7fff,%rax
ffff82d0402f309e:	48 8b 40 c9          	mov    -0x37(%rax),%rax
ffff82d0402f30a2:	48 89 c7             	mov    %rax,%rdi
ffff82d0402f30a5:	e9 96 fd ff ff       	jmp    ffff82d0402f2e40 <set_debugreg>

ffff82d0402f2e61:	83 fe 05             	cmp    $0x5,%esi
ffff82d0402f2e64:	0f 84 5e 01 00 00    	je     ffff82d0402f2fc8 <set_debugreg+0x188>
ffff82d0402f2e6a:	0f 86 a0 00 00 00    	jbe    ffff82d0402f2f10 <set_debugreg+0xd0>
...
ffff82d0402f2f10:	83 fe 04             	cmp    $0x4,%esi
ffff82d0402f2f13:	74 53                	je     ffff82d0402f2f68 <set_debugreg+0x128>
ffff82d0402f2f15:	48 b8 00 00 00 00 00 	movabs $0xffff800000000000,%rax
ffff82d0402f2f1c:	80 ff ff 
ffff82d0402f2f1f:	48 b9 ff ff ff ff ff 	movabs $0xffff07ffffffffff,%rcx
ffff82d0402f2f26:	07 ff ff 
ffff82d0402f2f29:	48 01 d0             	add    %rdx,%rax
ffff82d0402f2f2c:	48 39 c1             	cmp    %rax,%rcx
ffff82d0402f2f2f:	0f 83 e3 00 00 00    	jae    ffff82d0402f3018 <set_debugreg+0x1d8>
ffff82d0402f2f35:	89 f0                	mov    %esi,%eax
ffff82d0402f2f37:	48 89 94 c3 28 03 00 	mov    %rdx,0x328(%rbx,%rax,8)
ffff82d0402f2f3e:	00 

# Same unmasked store in xen-syms-4.22.0~debug:
ffff82d0402f8a0f:	83 f8 03             	cmp    $0x3,%eax
ffff82d0402f8a12:	76 3d                	jbe    ffff82d0402f8a51 <set_debugreg+0xc6>
...
ffff82d0402f8a6b:	0f 83 13 01 00 00    	jae    ffff82d0402f8b84 <set_debugreg+0x1f9>
ffff82d0402f8a71:	89 c2                	mov    %eax,%edx
ffff82d0402f8a73:	48 89 b4 d3 28 03 00 	mov    %rsi,0x328(%rbx,%rdx,8)
ffff82d0402f8a7a:	00 

# Contrasted with x86emul_read_dr in xen-syms-4.22.0 (array_access_nospec):
ffff82d0402fd890:	83 ff 04             	cmp    $0x4,%edi
ffff82d0402fd893:	74 23                	je     ffff82d0402fd8b8 <x86emul_read_dr+0x68>
ffff82d0402fd895:	89 fa                	mov    %edi,%edx
ffff82d0402fd897:	48 83 fa 04          	cmp    $0x4,%rdx
ffff82d0402fd89b:	48 19 d2             	sbb    %rdx,%rdx
ffff82d0402fd89e:	21 d7                	and    %edx,%edi
ffff82d0402fd8a0:	48 8b 84 f8 28 03 00 	mov    0x328(%rax,%rdi,8),%rax
ffff82d0402fd8a7:	00 
```

3. **`XL-010N-r43` (`xen43` release `xen-syms-4.19.6`, `build_id` `0197736936f768bd466f80b4a49c0c845a8c27c2`, and debug `xen-syms-4.19.6~debug`, `build_id` `5ad638fc94337b900b63772a1e8d43bb559474b1`, `logs/xen43-live.log`)**:

```text
sizeof(struct vcpu) = 2944 (0xb80)
offsetof(vcpu, arch.dr) = 848 (0x350)
sizeof(v->arch.dr) = 32 (0x20)
offsetof(vcpu, arch.dr6) = 888 (0x378)
offsetof(vcpu, arch.dr7) = 880 (0x370)
offsetof(vcpu, arch.pv) = 1024 (0x400)

ffff82d0402ee9e0:	83 fe 04             	cmp    $0x4,%esi
ffff82d0402ee9e3:	74 53                	je     ffff82d0402eea38 <set_debugreg+0x128>
ffff82d0402ee9e5:	48 b8 00 00 00 00 00 	movabs $0xffff800000000000,%rax
ffff82d0402ee9ec:	80 ff ff 
ffff82d0402ee9ef:	48 b9 ff ff ff ff ff 	movabs $0xffff07ffffffffff,%rcx
ffff82d0402ee9f6:	07 ff ff 
ffff82d0402ee9f9:	48 01 d0             	add    %rdx,%rax
ffff82d0402ee9fc:	48 39 c1             	cmp    %rax,%rcx
ffff82d0402ee9ff:	0f 83 e3 00 00 00    	jae    ffff82d0402eeae8 <set_debugreg+0x1d8>
ffff82d0402eea05:	89 f0                	mov    %esi,%eax
ffff82d0402eea07:	48 89 94 c3 50 03 00 	mov    %rdx,0x350(%rbx,%rax,8)
ffff82d0402eea0e:	00 

# Same unmasked store in xen-syms-4.19.6~debug:
ffff82d0402f3df4:	0f 83 09 01 00 00    	jae    ffff82d0402f3f03 <set_debugreg+0x1ef>
ffff82d0402f3dfa:	89 c2                	mov    %eax,%edx
ffff82d0402f3dfc:	48 89 b4 d3 50 03 00 	mov    %rsi,0x350(%rbx,%rdx,8)
ffff82d0402f3e03:	00 

# Contrasted with x86emul_read_dr in xen-syms-4.19.6 (array_access_nospec):
ffff82d0402f94c5:	89 fa                	mov    %edi,%edx
ffff82d0402f94c7:	48 83 fa 04          	cmp    $0x4,%rdx
ffff82d0402f94cb:	48 19 d2             	sbb    %rdx,%rdx
ffff82d0402f94ce:	21 d7                	and    %edx,%edi
ffff82d0402f94d0:	48 8b 84 f8 50 03 00 	mov    0x350(%rax,%rdi,8),%rax
ffff82d0402f94d7:	00 
```

4. **Live Xen boot mitigation banner and XTF output (`logs/xen44-live.log` and `logs/xen43-live.log`, `3/3` consecutive runs per test on all four hypervisor boots):**

```text
(XEN) [000000017c3d5fa6] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:18:31 UTC 2026
(XEN) [000000018ddfb424] Speculative mitigation facilities:
(XEN) [000000018ed86014]   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- TSX-, Other: IBPB-ctxt BRANCH_HARDEN
(XEN) [000000018f2cb16a]   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB BHB-entry
(XEN) [000000018f6837e0]   Support for PV VMs: MSR_SPEC_CTRL BHB-entry
(XEN) [000000018f93895e]   XPTI (64-bit PV only): Dom0 disabled, DomU disabled (with PCID)

--- XTF test-pv64-xl010n-dr (release run 1/3) ---
[2026-12-22 16:54:14] --- Xen Test Framework ---
[2026-12-22 16:54:14] Environment: PV 64bit (Long mode 4 levels)
[2026-12-22 16:54:14] XL-010N set_debugreg reachability and normal-use check
[2026-12-22 16:54:14] PV64 normal-use: dr0..dr3 hypercall + MOV-DR round-trip and live #DB trap OK (dr6=0xffff0ff1)
[2026-12-22 16:54:14] PV64 bounds+multicall: 3 invalid addrs -> -EPERM; 5 direct + 2 multicall OOB 32-bit indices -> -ENODEV; dr0..dr3 intact
[2026-12-22 16:54:14] Success: PV64 set_debugreg checks passed
[2026-12-22 16:54:14] Test result: SUCCESS

--- XTF test-hvm64-xl010n-dr (release run 1/3) ---
[2026-12-22 16:54:15] --- Xen Test Framework ---
[2026-12-22 16:54:15] Environment: HVM 64bit (Long mode 4 levels)
[2026-12-22 16:54:15] XL-010N set_debugreg reachability and normal-use check
[2026-12-22 16:54:15] HVM64 reachability: set_debugreg=-38, get_debugreg=-38
[2026-12-22 16:54:15] Success: HVM64 rejects set_debugreg/get_debugreg with -ENOSYS
[2026-12-22 16:54:15] Test result: SUCCESS
```

- **Normal-use check:**
  - Upstream `test-pv64-example` passed (`SUCCESS`) on all four boots (`xen44` release, `xen44` debug, `xen43` release, `xen43` debug).
  - `check_pv_normal_use()` inside `test-pv64-xl010n-dr` passed `3/3` consecutive runs on each of the four boots (`12/12` runs total), verifying `HYPERVISOR_set_debugreg(0..3)` / `HYPERVISOR_get_debugreg(0..3)` round-trip, emulated `MOV %dr1` round-trip (`pv_emulate_privileged_op` -> `x86emul_write_dr` -> `set_debugreg` and `x86emul_read_dr`), and live `#DB` data-write hardware breakpoint delivery on `dr0`/`dr7` (`dr6=0xffff0ff1`, followed by zero `#DB` traps after clearing `dr7`).

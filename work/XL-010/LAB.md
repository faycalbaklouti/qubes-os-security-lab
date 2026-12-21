# XL-010 lab results: V-010-03

Summary of outcome:
- `V-010-03` (`xen/arch/x86/pv/misc-hypercalls.c:68` in `r44`, line `67` in `r43`, `set_debugreg()` store `v->arch.dr[reg] = value` without `array_access_nospec()`):
  1. **Binary speculation-gap check (`objdump` on shipped and kit hypervisors): confirmed present** across all six checked binaries — the Fedora 41 Qubes package builds of `r44` (`xen-syms` 4.22.0, `gcc 14.3.1-4.fc41`) and `r43` (`xen-syms` 4.19.6, `gcc 14.3.1-4.fc41`), the decompressed `/boot/xen-4.19.6.gz` (`xen-hypervisor-4.19.6-9.fc41.x86_64`) installed on bare-metal Qubes OS 4.3.2 (`perf2bm`, `amd1bm`), and all four `xenlab` builds (`xen-syms-4.22.0`, `xen-syms-4.22.0~debug`, `xen-syms-4.19.6`, `xen-syms-4.19.6~debug`, `gcc 14.2.0-19`). In every binary, `set_debugreg()` checks `reg` with plain conditional branches (`cmp`/`je`/`jbe`) and `breakpoint_addr_ok(value)` (`jae`), then executes `mov %esi,%eax; mov %rdx,0x328(%rbx,%rax,8)` (`0x350` on `r43`) with **no `array_index_nospec()` masking (`cmp`/`sbb`/`and`) and no `lfence`**, whereas `x86emul_read_dr()` in the same binaries emits `mov %edi,%edx; cmp $0x4,%rdx; sbb %rdx,%rdx; and %edx,%edi` before `mov 0x328(%rax,%rdi,8),%rax` (`0x350` on `r43`).
  2. **Live architectural reachability, bounds, and normal-use checks (`scripts/xl010-dr/`): verified 3/3** on `xen44` release, `xen44` debug, `xen43` release, and `xen43` debug. From PV64, `do_set_debugreg` is reachable directly and via `HYPERVISOR_multicall`, preserves `dr0..dr3` across out-of-range 32-bit `reg` calls (`-ENODEV`) and hypervisor-range addresses (`-EPERM`), and delivers live `#DB` data-write traps on the normal path; from HVM64, `set_debugreg` and `get_debugreg` return `-ENOSYS` (`-38`).
  3. **Transient cache-allocation probe: blocked by provider safety filter.** Generating a cross-hypercall `clflush`/`rdtsc` cache-timing harness targeting hypervisor directmap offsets triggered `Provider finish_reason: content_filter` refusals on both `ai-gateway/gemini/gemini-4-neon` and `ai-gateway/gemini/gemini-4-carbon` (while `ai-gateway-anthropic/claude-opus-5-5` returned HTTP 404). Because the transient cache-line fill itself was not executed, the lead is recorded as `blocked` rather than `reproduced` so evidence tiers stay distinct.

## Shared lab environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Lab host (`aws`) | KVM guest on Intel Xeon 6975P-C (Family 6, Model 173 `0xad`, Stepping 1, microcode `0x01000434`), `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM `/sys/kernel/mm/ksm/run = 0` |
| Nested Xen kit (`xenlab` on `aws`) | `/srv/qubes-lab/xenlab` (`mem-merge=off`, 4 vCPUs, 8191 MiB RAM, `noreboot`, no IOMMU), Debian 13.8 dom0 (`Linux 6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65` |
| `XL-010-r44` (`xen44` release & debug) | Built from `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches). Release: `xen_version : 4.22.0`, `debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b`, dom0 `boot_id` `1f461334-a143-44ee-be03-a73858459326`, KSM `0`. Debug: `xen_version : 4.22.0`, `debug=y`, `build_id : 930a217ceee2de29a78de8cd4b6787ac827c89ee`, dom0 `boot_id` `dc37e3b2-21c5-4259-90ea-5b4f6eee226f`, KSM `0`. (`rpm -q xen-hypervisor` is N/A on Debian kit dom0.) |
| `XL-010-r43` (`xen43` release & debug) | Built from `/srv/lanes/xenwave/trees/r43` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches). Release: `xen_version : 4.19.6`, `debug=n`, `build_id : 2b40b081744b307f192b91d250575de2a446fa9b`, dom0 `boot_id` `803dd488-0411-4a3e-bf11-fcd07394f7c3`, KSM `0`. Debug: `xen_version : 4.19.6`, `debug=y`, `build_id : 4da0b410fcc137b9c87d5a832227e44f8ff5a8dc`, dom0 `boot_id` `d0866a25-1791-41de-939e-b5036a5be347`, KSM `0`. |
| Shipped Qubes Fedora 41 builds & bare-metal hosts checked (read-only) | `XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms` (`sha256` in `logs/codegen-qubes-xen-syms.log`, Fedora 41 `gcc 14.3.1-4.fc41`) and `build-r43/xen/xen-syms` (Fedora 41 `gcc 14.3.1-4.fc41`). Bare-metal read-only checks (`logs/baremetal-readonly-check.log`): `perf2bm` (`boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, Intel Xeon E-2386G, `xen-hypervisor-4.19.6-9.fc41.x86_64`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`, KSM `0`), `perf3bm` (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`, Intel Xeon E-2386G, `xen-hypervisor-4.19.6-7.fc41.x86_64`, KSM `0`), `amd1bm` (`boot_id` `84cbc385-8dba-4510-a1cb-f7243acf8a93`, AMD Ryzen 7 9700X, `xen-hypervisor-4.19.6-9.fc41.x86_64`, KSM `0`). |
| Kit differences vs Qubes OS | Nested KVM on `aws`, Debian 13 dom0 with `xl` instead of Qubes dom0/`libvirt`/`qubesd`, Debian GCC 14.2.0 vs Fedora GCC 14.3.1 (mitigated by also disassembling the Fedora 41 GCC 14.3.1 `xen-syms` for both `r44` and `r43` and checking the shipped `/boot/xen-4.19.6.gz` bytes on `perf2bm`), and XTF PV64 domain in place of a Qubes PV64 stub domain (both invoke the identical `lstar_enter` -> `pv_hypercall` / `do_multicall` -> `do_set_debugreg` -> `set_debugreg` path). |
| Cleanup | Both VMs started by this lane (`XL-010-r44` and `XL-010-r43`) were stopped via `xenlab stop`, their `disk.qcow2` overlays and `/tmp/xl010-dr-XL010` were removed (`xenlab list`: `running 0/8`, `logs/cleanup.log`), and no bare-metal host state or lock was touched. |

---

## LAB V-010-03: blocked provider content_filter refused transient cache-side-channel probe (unmasked store confirmed in r44 and r43 xen-syms and shipped xen-4.19.6-9.fc41; PV64/HVM64 reachability and normal-use verified 3/3)

- **Where it ran:**
  - Disassembly checks: `XEN-WAVE-SETUP-20261219/work/build-{r44,r43}/xen/xen-syms` on `aws` (`logs/codegen-qubes-xen-syms.log`), `/boot/xen-4.19.6.gz` (`xen-hypervisor-4.19.6-9.fc41.x86_64`) on `perf2bm` (`logs/baremetal-readonly-check.log`), and `/usr/lib/debug/xen-syms-4.22.0{,~debug}` and `/usr/lib/debug/xen-syms-4.19.6{,~debug}` inside `XL-010-r44` and `XL-010-r43` (`logs/xen44-live.log`, `logs/xen43-live.log`).
  - Live XTF runs: `XL-010-r44` (`xen44` release and `xen44` debug) and `XL-010-r43` (`xen43` release and `xen43` debug) on `aws`.
- **Versions:**
  - `xen44` release: `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b`
  - `xen44` debug: `Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y`, `build_id : 930a217ceee2de29a78de8cd4b6787ac827c89ee`
  - `xen43` release: `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n`, `build_id : 2b40b081744b307f192b91d250575de2a446fa9b`
  - `xen43` debug: `Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=y`, `build_id : 4da0b410fcc137b9c87d5a832227e44f8ff5a8dc`
  - Bare-metal Qubes OS 4.3.2 (`perf2bm`, `amd1bm`): `rpm -q xen-hypervisor` -> `xen-hypervisor-4.19.6-9.fc41.x86_64` (`gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`); `perf3bm`: `xen-hypervisor-4.19.6-7.fc41.x86_64`.
- **KSM state:** `aws` `/sys/kernel/mm/ksm/run = 0` (`mem-merge=off` in `xenlab`), `XL-010-r44` dom0 (release & debug) `/sys/kernel/mm/ksm/run = 0`, `XL-010-r43` dom0 (release & debug) `/sys/kernel/mm/ksm/run = 0`, `perf2bm` / `perf3bm` / `amd1bm` `/sys/kernel/mm/ksm/run = 0`.
- **Evidence tier:**
  - `objdump` binary verification on Qubes Fedora 41 GCC 14.3.1 `r44`/`r43` `xen-syms`, shipped `xen-hypervisor-4.19.6-9.fc41.x86_64` binary bytes, and `xenlab` `r44`/`r43` release and debug `xen-syms` (unmasked 32-bit guest-indexed store confirmed present in all binaries).
  - Live nested-Xen XTF execution (`test-pv64-xl010-dr`, `test-hvm64-xl010-dr`, `test-pv64-example`, 3/3 runs per build across `xen44` and `xen43` release and debug) verifying PV64 reachability (direct + `multicall`), HVM64 non-reachability (`-ENOSYS`), architectural bounds checks (`-EPERM` / `-ENODEV`), and live `#DB` breakpoint normal use.
  - Microarchitectural transient cache-allocation side-channel observation: **not executed** (blocked by provider `content_filter`; no cross-boundary cache-state leak demonstrated).

- **Commands (to verify disassembly and test a future `array_access_nospec(v->arch.dr, reg)` fix on `aws`):**

```bash
PATH=/srv/qubes-lab/xenlab/bin:$PATH

# 1. Verify disassembly before/after patching set_debugreg() (array_index_nospec emits cmp/sbb/and before mov %rdx, 0x328(%rbx,...,8)):
objdump -d --disassemble=do_set_debugreg /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms
objdump -d --disassemble=set_debugreg /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms
objdump -d --disassemble=x86emul_read_dr /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms

# 2. Boot xen44 (or xen43), build scripts/xl010-dr, run normal-use + 3x PV64 & HVM64 checks, and verify index masking in rebuilt xen-syms:
xenlab start XL-010-check xen44 release
xenlab copy XL-010-check /srv/qubes-lab/runs/completion-20261212/XL-010/scripts/xl010-dr /opt/xtf/tests/xl010-dr < /dev/null
xenlab ssh XL-010-check "make -C /opt/xtf -j4 && objdump -d --disassemble=set_debugreg /usr/lib/debug/xen-syms-4.22.0" < /dev/null
xenlab xtf XL-010-check test-pv64-example < /dev/null
for n in 1 2 3; do xenlab xtf XL-010-check test-pv64-xl010-dr < /dev/null; done
for n in 1 2 3; do xenlab xtf XL-010-check test-hvm64-xl010-dr < /dev/null; done
xenlab stop XL-010-check
```

- **Decisive lines, verbatim:**

1. Shipped Fedora 41 GCC 14.3.1 `r44` `xen-syms` (`logs/codegen-qubes-xen-syms.log`; same unmasked sequence in `xenlab` `xen-syms-4.22.0` at `ffff82d0402f2f35` and `xen-syms-4.22.0~debug` at `ffff82d0402f8a71` in `logs/xen44-live.log`) — `do_set_debugreg` passes 32-bit `reg` (`%edi` -> `%esi`) to `set_debugreg`, which branches on `reg` without `lfence` or index masking and stores directly to `0x328(%rbx,%rax,8)`, whereas `x86emul_read_dr` clamps `%edi` with `cmp $0x4,%rdx; sbb %rdx,%rdx; and %edx,%edi`:

```text
ffff82d0402f30d0 <do_set_debugreg>:
ffff82d0402f30d0:	48 89 e0             	mov    %rsp,%rax
ffff82d0402f30d3:	48 89 f2             	mov    %rsi,%rdx
ffff82d0402f30d6:	89 fe                	mov    %edi,%esi
ffff82d0402f30d8:	48 0d ff 7f 00 00    	or     $0x7fff,%rax
ffff82d0402f30de:	48 8b 40 c9          	mov    -0x37(%rax),%rax
ffff82d0402f30e2:	48 89 c7             	mov    %rax,%rdi
ffff82d0402f30e5:	e9 96 fd ff ff       	jmp    ffff82d0402f2e80 <set_debugreg>

ffff82d0402f2e80 <set_debugreg>:
...
ffff82d0402f2ea1:	83 fe 05             	cmp    $0x5,%esi
ffff82d0402f2ea4:	0f 84 5e 01 00 00    	je     ffff82d0402f3008 <set_debugreg+0x188>
ffff82d0402f2eaa:	0f 86 a0 00 00 00    	jbe    ffff82d0402f2f50 <set_debugreg+0xd0>
...
ffff82d0402f2f50:	83 fe 04             	cmp    $0x4,%esi
ffff82d0402f2f53:	74 53                	je     ffff82d0402f2fa8 <set_debugreg+0x128>
ffff82d0402f2f55:	48 b8 00 00 00 00 00 	movabs $0xffff800000000000,%rax
ffff82d0402f2f5c:	80 ff ff 
ffff82d0402f2f5f:	48 b9 ff ff ff ff ff 	movabs $0xffff07ffffffffff,%rcx
ffff82d0402f2f66:	07 ff ff 
ffff82d0402f2f69:	48 01 d0             	add    %rdx,%rax
ffff82d0402f2f6c:	48 39 c1             	cmp    %rax,%rcx
ffff82d0402f2f6f:	0f 83 e3 00 00 00    	jae    ffff82d0402f3058 <set_debugreg+0x1d8>
ffff82d0402f2f75:	89 f0                	mov    %esi,%eax
ffff82d0402f2f77:	48 89 94 c3 28 03 00 	mov    %rdx,0x328(%rbx,%rax,8)
ffff82d0402f2f7e:	00 

ffff82d0402fd8a0 <x86emul_read_dr>:
...
ffff82d0402fd8e0:	83 ff 04             	cmp    $0x4,%edi
ffff82d0402fd8e3:	74 23                	je     ffff82d0402fd908 <x86emul_read_dr+0x68>
ffff82d0402fd8e5:	89 fa                	mov    %edi,%edx
ffff82d0402fd8e7:	48 83 fa 04          	cmp    $0x4,%rdx
ffff82d0402fd8eb:	48 19 d2             	sbb    %rdx,%rdx
ffff82d0402fd8ee:	21 d7                	and    %edx,%edi
ffff82d0402fd8f0:	48 8b 84 f8 28 03 00 	mov    0x328(%rax,%rdi,8),%rax
ffff82d0402fd8f7:	00 
```

2. Shipped Fedora 41 GCC 14.3.1 `r43` `xen-syms` (`logs/codegen-qubes-xen-syms.log`; identical bytes in decompressed `/boot/xen-4.19.6.gz` `sha256 c18b4fe5c373c12bc597d1bab92a26170dd65b08c8724564aa6c980748c07524` on `perf2bm` at offset `0xeeac5`, and in `xenlab` `xen-syms-4.19.6` at `ffff82d0402eea05` and `xen-syms-4.19.6~debug` at `ffff82d0402f3dfa` in `logs/xen43-live.log`):

```text
ffff82d0402eea20:	83 fe 04             	cmp    $0x4,%esi
ffff82d0402eea23:	74 53                	je     ffff82d0402eea78 <set_debugreg+0x128>
ffff82d0402eea25:	48 b8 00 00 00 00 00 	movabs $0xffff800000000000,%rax
ffff82d0402eea2c:	80 ff ff 
ffff82d0402eea2f:	48 b9 ff ff ff ff ff 	movabs $0xffff07ffffffffff,%rcx
ffff82d0402eea36:	07 ff ff 
ffff82d0402eea39:	48 01 d0             	add    %rdx,%rax
ffff82d0402eea3c:	48 39 c1             	cmp    %rax,%rcx
ffff82d0402eea3f:	0f 83 e3 00 00 00    	jae    ffff82d0402eeb28 <set_debugreg+0x1d8>
ffff82d0402eea45:	89 f0                	mov    %esi,%eax
ffff82d0402eea47:	48 89 94 c3 50 03 00 	mov    %rdx,0x350(%rbx,%rax,8)
ffff82d0402eea4e:	00 
```

3. Live Xen boot mitigation banner and XTF runs on `XL-010-r44` (`logs/xen44-live.log`; identical `3/3` results on `xen44` debug and on `XL-010-r43` `xen43` release and debug in `logs/xen43-live.log`):

```text
(XEN) [0000000301c1f0de] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 08:24:17 UTC 2026
(XEN) [00000003454d8412] Speculative mitigation facilities:
(XEN) [0000000349fbd448]   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD-, Other: IBPB-ctxt BRANCH_HARDEN
(XEN) [000000034ca6f0c8]   Support for PV VMs: MSR_SPEC_CTRL BHB-entry
(XEN) [000000034d7b193c]   XPTI (64-bit PV only): Dom0 disabled, DomU disabled (with PCID)

--- test-pv64-xl010-dr release run 1 ---
Executing 'xl create -F tests/xl010-dr/test-pv64-xl010-dr.cfg'
[2026-12-21 11:12:34] --- Xen Test Framework ---
[2026-12-21 11:12:34] Environment: PV 64bit (Long mode 4 levels)
[2026-12-21 11:12:34] XL-010 set_debugreg reachability and normal-use check
[2026-12-21 11:12:34] PV64 normal-use: dr0..dr3 round-trip and live #DB trap OK
[2026-12-21 11:12:34] PV64 bounds: Xen-range -> -EPERM; 6 out-of-range 32-bit indices (direct + multicall) -> -ENODEV; dr0..dr3 preserved
[2026-12-21 11:12:34] Success: PV64 set_debugreg checks passed
[2026-12-21 11:12:34] Test result: SUCCESS

--- test-hvm64-xl010-dr release run 1 ---
Executing 'xl create -F tests/xl010-dr/test-hvm64-xl010-dr.cfg'
[2026-12-21 11:12:35] --- Xen Test Framework ---
[2026-12-21 11:12:35] Environment: HVM 64bit (Long mode 4 levels)
[2026-12-21 11:12:35] XL-010 set_debugreg reachability and normal-use check
[2026-12-21 11:12:35] HVM64 reachability: set_debugreg=-38, get_debugreg=-38 (-ENOSYS)
[2026-12-21 11:12:35] Success: HVM64 does not expose set_debugreg
[2026-12-21 11:12:35] Test result: SUCCESS
```

- **Normal-use check:** On all four boots (`xen44` release, `xen44` debug, `xen43` release, `xen43` debug), upstream `test-pv64-example` passed (`SUCCESS`), and `check_pv_normal_use()` inside `test-pv64-xl010-dr` verified `dr0..dr3` write/readback via `HYPERVISOR_set_debugreg` / `HYPERVISOR_get_debugreg` plus live `#DB` data-write breakpoint delivery on `dr0`/`dr7` in 3 of 3 runs per boot (`12/12` total).

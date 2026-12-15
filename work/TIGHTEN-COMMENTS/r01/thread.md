# Thread https://github.com/QubesOS/qubes-issues/issues/11369 as read on 2026-12-15T09:37Z (GitHub API)

Issue "Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:mid]" by faycalbaklouti, open, created 2026-12-11T08:46:47Z, last update 2026-12-15T08:45:31Z. Labels: C: Xen, security, P: default.

## Opening text by faycalbaklouti

### The problem you're addressing (if any)

Qubes OS sets strong Xen defaults (`smt=off`, `CONFIG_DIT_DEFAULT=y`, `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` in `qubes-vmm-xen` `release4.3` `9a0e6ec` and `main` `9b0525d`), but four x86_64 microarchitectural mitigations remain off or unconfigured by default:

- Intel hybrid E-core shared-L2 co-scheduling: Xen parses CPUID leaf `0xB` rather than leaf `0x1F` (`Module`), so `smt=off` keeps all 4 E-cores per shared-L2 cluster in the default Credit2 pool. `dom0`/`vault` can share an L2 cluster with `untrusted` unless users manually configure `xl cpupool`, CPU affinity, or `sched-gran=socket`.
- Lazy FPU on AMD (and future non-Family-6 Intel): `should_use_eager_fpu()` returns `false` outside Intel Family 6 (`opt_eager_fpu = 0`). A `CR4.PKE=0` guest can read the prior vCPU's `XINUSE` bits via unintercepted `XGETBV(ECX=1)` (no register values leak). `spec-ctrl=eager-fpu=1` is not set by default.
- Lock hardening (XSA-453 / GhostRace): `CONFIG_SPECULATIVE_HARDEN_LOCK=y` is compiled in, but `opt_lock_harden` defaults to `false` (NOPing the `lfence` barriers) unless `spec-ctrl=lock-harden` is passed.
- Intel HWP + HDC: patch `1016` enables HWP with Hardware Duty Cycling by default (`cpufreq=hwp:hdc=no` is not set), coupling frequency/power states across cores.

These are source-level observations; no live exploit or real-hardware benchmark was run.

### The solution you'd like

Decide which belong in Qubes OS defaults vs documented opt-in settings (weighing performance and hardware trade-offs):

- Adding `spec-ctrl=eager-fpu=1` (and possibly `spec-ctrl=lock-harden` or `cpufreq=hwp:hdc=no`) to `CONFIG_CMDLINE` or GRUB defaults, or documenting them as opt-in flags.
- Supporting P-core/E-core CPU pool separation (or Xen `Module` topology support) on Intel hybrid systems.

### The value to a user and who that user might be

Users on Intel 12th-15th Gen hybrid laptops and AMD Zen 4/5 systems get defaults or supported options aligned with Qubes's `smt=off` isolation model.

### Completion criteria checklist

(This section is for developer use only. Please do not modify it.)

Written with AI assistance.

## comment 7690500383 by faycalbaklouti (ours), 2026-12-14T07:03:50Z

We ran defensive cross-qube measurements and overhead benchmarks on shipped Qubes OS 4.3.2 (`xen-hypervisor-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53-1.fc41`) to back up the source-only notes above with live hardware data.

Under Qubes OS's threat model, an unprivileged ring-3 process in one qube tries to observe activity in, or signal to, another qube across Xen isolation with `smt=off`. The preconditions are either sharing a physical CPU across vCPU switches (Lazy FPU) or running on separate cores sharing package power or cache (HWP and LLC). All cross-qube runs used consenting throwaway `fedora-44-xfce` PVH qubes sending a benign 64-bit ASCII string (`"QUBES432"`) or alternating benign AVX2 and OpenSSL SHA-512 bursts against idle windows. No memory contents or secret keys were read, and for `spec-ctrl=lock-harden` we measured overhead only.

Bare-metal runs used Intel Xeon E-2386G (Rocket Lake, 6 P-cores, `smt=off`, dom0 KSM off). Stock-cmdline AMD Family 25, non-Family-6 Intel, and leaf `0x1F` topology checks ran in nested KVM Qubes 4.3.2 VMs (L0 KVM host KSM on, QEMU `mem-merge=off`, dom0 KSM off). We do not have a bare-metal Intel 12th-15th Gen hybrid CPU or a bare-metal AMD Zen 4/5 CPU in this lab.

| Item | Evidence tier | Unmitigated / stock | Mitigated | Bare-metal overhead (KSM off) |
|---|---|---|---|---|
| Lazy FPU (`spec-ctrl=eager-fpu=1`) | Bare-metal 3-arm + nested stock-cmdline | Bare metal (`eager-fpu=0`, PKRU active `XCR0=0x2e7`): 64/64 covert at 20 bps, 61/64 (95.3%) at 200 bps; 20/20 (0 FP) passive AVX2 and OpenSSL SHA-512. Nested AMD Fam 25 and Intel Fam 15 confirm `EAGER_FPU` absent on stock cmdline. | Bare metal (`eager-fpu=1` stock): 0 / 674.9M YMM-dirty reads (0.000%). Nested Intel Fam 15 (`spec-ctrl=eager-fpu=1`): 0 / 8.03M reads (0.000%). | ~0% (within run-to-run noise on `qrexec`, qube cold boot, guest microbenchmarks, and 3-run shared-pCPU vCPU switches) |
| Intel HWP + HDC | Bare-metal 2x2 factorial (`smt=off`, separate cores pCPU 2 vs 6) | `CPUID.06H:EAX=0x0003eff7` (HWP=1, HDC=1); Xen enables HDC by default. Stock (`EPP=128`): +359.1 MHz, 64/64 at 5 bps. `cpufreq=hwp:hdc=no` disables HDC yet still leaks +388.7 MHz, 64/64 (and +264.3 MHz, 64/64 with turbo off). | `xenpm set-cpufreq-cppc performance` (`min=max=51, EPP=0`): -3.0 MHz (HDC on, 35/64) and -6.8 MHz (HDC off, 33/64). Fixed `desired:35`: +5.8 MHz (32/64). | `cpufreq=hwp:hdc=no` alone does not close this channel on Rocket Lake; pinning frequency via `performance` or `desired` closes it at higher power |
| Lock hardening (`spec-ctrl=lock-harden`) | Bare-metal A/B (overhead only) | Stock: `HARDEN_LOCK` compiled in, `LOCK_HARDEN` absent from `Xen settings:`. | `spec-ctrl=lock-harden`: `LOCK_HARDEN` active in `Xen settings:`. | Credit2 `sched_yield` hypercalls: +1.2% (+31 ns, 1T min) and +1.4% (+8 ns, 4T min). Guest microbenchmarks ~0%; `qrexec` (+0.5%) and 3x cold boot (+1.2%) within run spread |
| Hybrid E-core L2 clusters | Nested Xen 4.19.6 leaf `0x1F` + bare-metal L3 lower bound | No bare-metal hybrid Intel CPU tested. Nested Xen 4.19.6 (`-smp 8,sockets=1,dies=2,cores=4,threads=1`, max leaf `0x24`) omits leaf `0x1F` and places all 8 cores in one flat `Pool-0` / `Runqueue 0`. Bare-metal 12 MiB shared L3 lower bound: 64/64 at 10 bps (+319.7 cyc/load) and 20 bps (+269.4 cyc/load). | Manual `xl cpupool` / pinning or Xen leaf `0x1F` `Module` topology support. | N/A |

Two findings change the default-setting trade-off compared to the original issue text.

First, `spec-ctrl=eager-fpu=1` has no measurable bare-metal overhead and closes a wider leak than noted earlier. With `eager-fpu=0` on bare metal, unprivileged `XGETBV(ECX=1)` leaked YMM `XINUSE` bit 2 on default `fedora-44-xfce` PVH qubes even with PKRU enabled (`XCR0=0x2e7`, `INIT_XINUSE=0x2a2`). Because Xen uses non-compacted XSAVE when no supervisor `XSAVES`-only state is active, `xstate_all(v)` (`xen/arch/x86/include/asm/xstate.h:125-135`) returns `false`. As a result, `vcpu_restore_fpu_nonlazy()` (`xen/arch/x86/i387.c:222-239`) restores only PKRU and leaves hardware YMM dirty from the prior qube. Ring-3 polling separated OpenSSL `libcrypto` SHA-512 bursts from idle at 20/20 (0 FP) and decoded 64 bits at 20 bps (64/64) and 200 bps (61/64). Nested boots confirmed the stock Qubes 4.3.2 command line leaves `EAGER_FPU` off on AMD Family 25 and non-Family-6 Intel (`should_use_eager_fpu()` in `xen/arch/x86/spec_ctrl.c:963-971`), making `spec-ctrl=eager-fpu=1` a low-cost default candidate.

Second, `cpufreq=hwp:hdc=no` alone did not close the cross-core frequency channel on Rocket Lake Xeon E-2386G. Xen enables HDC by default (`HDC supported, enabled`), and `cpufreq=hwp:hdc=no` disables it (`HDC supported, disabled`), yet the clock jump stayed intact (+388.7 MHz, 64/64 at 5 bps). Disabling Turbo Boost on top of `hdc=no` still left +264.3 MHz (64/64) with the same busy-higher polarity, ruling out turbo throttling as the sole cause. The signal dropped to coin-flip noise only after leaving autonomous `EPP=128` scaling: `xenpm set-cpufreq-cppc performance` sets `min=max=51, EPP=0` (-3.0 MHz with HDC on, -6.8 MHz with HDC off), and fixed `desired:35` gave +5.8 MHz. On this hardware, `cpufreq=hwp:hdc=no` alone would not mitigate cross-core frequency coupling.

Third, `spec-ctrl=lock-harden` (XSA-453) added 1.2-1.4% on tight dom0 Credit2 `sched_yield` lock hypercalls (+30.7 ns 1T min, +8.4 ns 4T min across 5 runs). Because default HWP `EPP=128` caused clock dips in 3 of 5 clean-stock runs, steady-state full-clock minimums are compared and match a second all-full-clock stock boot. Guest syscalls, pipe context switches, and `hackbench`-lite showed ~0% change. Both 30x `qrexec` (136.4 vs 137.1 ms, ranges 123.5-146.8 vs 124.8-146.9 ms) and 3x cold boot (6.93 vs 7.01 s, ranges 6.87-6.97 vs 6.96-7.08 s) stayed inside run-to-run spread.

Fourth, we do not have bare-metal Intel 12th-15th Gen hybrid hardware, so we did not run an E-core measurement. The nested multi-die boot confirms Xen 4.19.6 never parses or stores CPUID leaf `0x1F` (`detect_extended_topology()` in `xen/arch/x86/cpu/common.c:660-717` reads only leaf `0x0B`), flattening all 8 cores into `Pool-0` / `Runqueue 0`. The bare-metal 12 MiB shared-L3 contention run across separate Xeon P-cores (64/64 at 10-20 bps under `smt=off`) gives a conservative lower bound for a smaller 2-4 MiB shared E-core L2 cluster.

Full raw logs, probe C sources, exact commands, `boot_id`s, and KSM states are published at [proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/99b92ef5ef15d435a6ba95a9e36c53d31b7c1a99/proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md).

[[FOLD: Lazy FPU trace: Bare-metal 3-arm XGETBV(1) (KSM off) and nested AMD / non-Family-6 | 2794 chars, 46 lines]]

[[FOLD: Intel HWP + HDC trace: Bare-metal CPUID, boot log, and 2x2 cross-core frequency factorial (KSM off, smt=off) | 1642 chars, 26 lines]]

[[FOLD: Overhead trace: Bare-metal stock vs spec-ctrl=lock-harden vs spec-ctrl=eager-fpu=0 (KSM off) | 2394 chars, 35 lines]]

[[FOLD: Topology trace: Nested Xen 4.19.6 leaf 0x1F omission and bare-metal shared-LLC lower bound (KSM off) | 1410 chars, 28 lines]]

Written with AI assistance.

## comment 7728989667 by ryrona2 (author_association NONE), 2026-12-15T08:45:31Z

I have access to a 12th gen Intel CPU laptop with performance and efficiency cores.

Is there something you want me to test?

To me, it sounds odd mitigations like what you suggest would even be needed. Wouldn't this affect regular operating systems too, where a multi-threaded app, if there is a weakness, could deduce access pattern from other more privileged processes? That sounds like CPU vulnerabilities that should be fixed by CPU microcode update instead. But I am not certain I understand the worry fully. To be fair, these walls of AI written text is very hard to understand.

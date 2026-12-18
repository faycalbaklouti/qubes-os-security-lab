# Xen `stime2tsc()`: a far-future timer from an ordinary guest overflows the TSC conversion

An unprivileged PV, PVH or HVM guest can set a timer so far in the future that Xen's conversion of it to TSC ticks overflows and returns a time in the past. `stime2tsc()` overflows a 64-bit shift. On a host CPU in TSC-deadline mode, Xen then programs a deadline that has already passed while the timer stays pending in its timer heap, which causes a continuous host APIC timer hard-IRQ loop on that pCPU. Default guests reach it through `VCPUOP_set_singleshot_timer` and `MSR_IA32_TSC_DEADLINE`, with no Viridian enlightenment.

A unit test showed the overflow at five CPU frequencies. Live tests confirmed reachability from default HVM64 and PV64 guests on stock `staging` and tested the fix. Two other records show the host CPU effect: a soft lockup through Viridian on 12 Dec, and a CPU that ran no other guest for 40 s after a PV guest's single-shot timer on 15 Dec (see below).

On 16 Dec 2026 the bug went to the Xen security team as a report without the patch on this page, as the Xen Project asks when a contributor can't sign off a patch ([Stefano Stabellini on xen-devel](https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01088.html)). The report cites [the record of 15 Dec](../xenproject__xen__kits-2026-12-15/README.md), where a guest pinned to the host CPU that held the far timer got no CPU time in the 40 seconds the test waited, on a release build. The team acknowledged it privately that day. No advisory or fix is public yet ([upstream status, 18 Dec](../../advisories/UPSTREAM-STATUS.md)).

## Results

| Check | Stock | Patched |
|---|---|---|
| conversion math, unit test | wraps into the past | saturates to `~0ULL` |
| far-future timers, HVM64 and PV64, live | overflows | no far-future IRQ, SUCCESS |
| XTF `hvm64` and `pv64` `selftest`, live | N/A | SUCCESS on both builds |
| Qubes `4.19.6` build, `objdump` | no overflow check | saturation checks in place |

Stock is `staging` at `fd1959f`, and patched means `fix.patch`. The unit test checks the `scale_delta` / `stime2tsc` math in an ASan/UBSan harness. The live XTF `hvm64` and `pv64` `selftest` give `Test result: SUCCESS` on both patched builds. Stock `objdump` shows no overflow check in the Qubes R4.3 `4.19.6` `-Werror` build.

1. Conversion math, in an ASan/UBSan C harness (`-Wall -Wextra -Werror`) at 2.10, 2.70, 3.50, 4.50 and 6.00 GHz. Stock wraps to `local_tsc + 67..+192` ticks, in the past. The patch saturates cleanly to `0xffffffffffffffff` (`~0ULL`), and a normal 5 ms delta comes out identical.
2. Default-guest reachability, with no Viridian, live on nested Xen (`stock-debugn`, pinned CPU 0, non-hanging). HVM64: `set(0x4000000080000000)=0`, `CPUID.TDT=1`, and `wrmsr(~0ULL)` accepted. PV64: `set(0x4000000080000000)=0`.
3. The host pCPU soft lockup of the `stime2tsc()` `delta <<= 2` path, live on nested Xen (`stock-debugn`), from [the earlier Viridian record](../xenproject__xen__viridian-stimer-overflow/README.md): `watchdog: BUG: soft lockup - CPU#1 stuck for 26s!`. The patch fixes it at the `stime2tsc()` sink.
4. Far-future timers, live on nested Xen with `CONFIG_DEBUG=n` and `=y`: HVM64 and PV64 guests set `VCPUOP_set_singleshot_timer` to `0x4000000080000000`, `0x7ffffffffffffffe` and `0x7fffffffffffffff`, and `MSR_IA32_TSC_DEADLINE = ~0ULL`, pinned solo on CPU 1 after `VCPUOP_stop_periodic_timer` (`stop_per=0`). Stock overflows `stime2tsc()` there. Patched HVM64: `stop_per=0 rc1=0 elapsed1=~136M cycles (~50 ms) rc2=0 rc3=0`, `far_future_irqs=0`, `short_irqs=1`. Patched PV64: `stop_per=0 rc1=0 elapsed1=~135M cycles (~50 ms)` (`Test result: SUCCESS`).
5. Binary disassembly of the Qubes R4.3 `4.19.6` build. Stock has `shl %cl,%rdi` without an overflow check. Patched has the shift-width, `delta >= (1ULL << (64 - shift))` and addition carry checks, which saturate to `0xffffffffffffffff`.

## The bug and the patch

In `xen/arch/x86/time.c`, `stime2tsc()` passes `stime_delta` directly to `scale_delta(stime_delta, &sys_to_tsc)`, which shifts `delta <<= sys_to_tsc.shift` (`+2` on 2-4 GHz CPUs, `+3` on 4-8 GHz CPUs). On any host CPU using TSC-deadline APIC timer mode (`tdt_enabled`), a far-future timer with `delta >= (1ULL << (64 - sys_to_tsc.shift))` overflows the 64-bit left shift and wraps `stime2tsc()` into the past. `reprogram_timer()` then writes a past value to `MSR_IA32_TSC_DEADLINE` while the timer remains far in the future in Xen's timer heap.

An earlier RFC patch ([`xenproject__xen__viridian-stimer-overflow`](../xenproject__xen__viridian-stimer-overflow/README.md), sent 12 December 2026) capped only the opt-in Viridian `start_stimer()`, which is disabled in default Qubes OS. Default unprivileged PV, PVH and HVM guests reach `stime2tsc()` directly through `VCPUOP_set_singleshot_timer` (`xen/common/domain.c`) and `MSR_IA32_TSC_DEADLINE` (`xen/arch/x86/hvm/vlapic.c`).

The patch checks `stime <= t->stamp.local_stime` before subtracting in unsigned arithmetic, which avoids a signed subtraction overflow. It saturates `stime2tsc()` to `~0ULL` whenever shifting `delta` or adding `t->stamp.local_tsc` would overflow `uint64_t`.

## Environment and versions

- Upstream `xen.git` `staging`: `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` (`Xen 4.23-unstable`), built with `CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`, `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`.
- Upstream `xen.git` `stable-4.19`: `43da705865dda30f7edc7ed76710388f5d729e11`, built with the config of Qubes OS R4.3 `xen-hypervisor-4.19.6-7.fc41` (`# CONFIG_DEBUG is not set`, `# CONFIG_XSM is not set`). The patch also passes `git apply --check` on the Qubes patched 4.19.6 tree.
- Live test harness: nested KVM QEMU (`-machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 4096`) on a 2.70 GHz x86_64 host. KSM was on at L0 (`host_ksm=1`) and off in dom0 (`dom0_ksm=0`); no result here depends on timing or memory.

## What was not covered

No host pCPU livelock was triggered against unpatched Xen via `VCPUOP_set_singleshot_timer` or `MSR_IA32_TSC_DEADLINE` in this verification pass. The `stime2tsc()` `delta <<= 2` pCPU soft lockup on stock `fd1959f` is already documented in `proofs/xenproject__xen__viridian-stimer-overflow/README.md`, and the record of 15 Dec later showed the effect through `VCPUOP_set_singleshot_timer`. Not tested on bare-metal Xen hardware.

Under the Qubes OS threat model this is a DoS-only bug (non-QSB). Under upstream Xen's security policy it is a guest-triggered host DoS.

## Files

- `fix.patch`, `fix-4.19.patch`: the `stime2tsc()` saturation patch on `xen/arch/x86/time.c`.
- `verify_exp_u19_ver_unit.c`, `unit_asan_ubsan.log`: the ASan/UBSan verification across 2.1-6.0 GHz.
- `expu19v-timer-reach-main.c`, `expu19v-timer-check-main.c`: the XTF HVM64/PV64 tests.
- `stock-debugn-dom0.log`, `patched-all-debugn-dom0.log`, `patched-all-debugy-dom0.log`: the verbatim nested Xen traces.
- `objdump-stime2tsc-*.txt`: stock and patched `xen-syms` disassembly on `staging` and Qubes `4.19.6`.

Models used: finding by a model the records don't name, patch by Gemini 4 Neon, code verification, builds and live tests by Claude Fable 5.2, page text rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.

Written with AI assistance.

# Nested Xen Verification: `stime2tsc()` 64-bit Shift Overflow from Default PV/PVH/HVM Guests

## Summary

In `xen/arch/x86/time.c`, `stime2tsc()` passes `stime_delta` directly to `scale_delta(stime_delta, &sys_to_tsc)`, which shifts `delta <<= sys_to_tsc.shift` (`+2` on 2-4 GHz CPUs, `+3` on 4-8 GHz CPUs). On any host CPU using TSC-deadline APIC timer mode (`tdt_enabled`), a far-future timer with `delta >= (1ULL << (64 - sys_to_tsc.shift))` overflows the 64-bit left shift and wraps `stime2tsc()` into the past. `reprogram_timer()` then writes a past value to `MSR_IA32_TSC_DEADLINE` while the timer remains far in the future in Xen's timer heap, causing a continuous host APIC timer hard-IRQ loop on that pCPU.

An earlier RFC patch (`xenproject__xen__viridian-stimer-overflow`, sent 12 December 2026) capped only opt-in Viridian `start_stimer()`, which is disabled in default Qubes OS. Default unprivileged PV, PVH, and HVM guests reach `stime2tsc()` directly through `VCPUOP_set_singleshot_timer` (`xen/common/domain.c`) and `MSR_IA32_TSC_DEADLINE` (`xen/arch/x86/hvm/vlapic.c`).

The patch checks `stime <= t->stamp.local_stime` before subtracting in unsigned arithmetic (avoiding signed subtraction overflow) and saturates `stime2tsc()` to `~0ULL` whenever shifting `delta` or adding `t->stamp.local_tsc` would overflow `uint64_t`.

## Environment and Versions

- Upstream `xen.git` `staging`: `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` (`Xen 4.23-unstable`), built with `CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`, `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`.
- Upstream `xen.git` `stable-4.19`: `43da705865dda30f7edc7ed76710388f5d729e11`, built with Qubes OS R4.3 `xen-hypervisor-4.19.6-7.fc41` config (`# CONFIG_DEBUG is not set`, `# CONFIG_XSM is not set`); patch also passes `git apply --check` on Qubes's patched 4.19.6 tree.
- Live test harness: nested KVM QEMU (`-machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 4096`), 2.70 GHz x86_64 host, KSM on at L0 (`host_ksm=1`, `dom0_ksm=0`).

## Before / After Results

| Check | Evidence Tier | Before (Stock `fd1959f`) | After (`fix.patch`) |
|---|---|---|---|
| `scale_delta` / `stime2tsc` math (2.10, 2.70, 3.50, 4.50, 6.00 GHz) | ASan/UBSan C harness (`-Wall -Wextra -Werror`) | Wraps to `local_tsc + 67..+192` ticks (in the past) | Saturates cleanly to `0xffffffffffffffff` (`~0ULL`); normal 5 ms delta identical |
| Default HVM64 & PV64 guest reachability (no Viridian) | Live nested Xen (`stock-debugn`, pinned CPU 0, non-hanging) | HVM64: `set(0x4000000080000000)=0`, `CPUID.TDT=1`, `wrmsr(~0ULL)` accepted; PV64: `set(0x4000000080000000)=0` | N/A |
| `stime2tsc()` `delta <<= 2` host pCPU soft-lockup mechanism | Live nested Xen (`stock-debugn`, prior proof `xenproject__xen__viridian-stimer-overflow`) | `watchdog: BUG: soft lockup - CPU#1 stuck for 26s!` | Fixed at the `stime2tsc()` sink |
| HVM64 & PV64 far-future `VCPUOP_set_singleshot_timer` (`0x4000000080000000`, `0x7ffffffffffffffe`, `0x7fffffffffffffff`) + `MSR_IA32_TSC_DEADLINE = ~0ULL`, pinned solo on CPU 1 with `VCPUOP_stop_periodic_timer` (`stop_per=0`) | Live nested Xen (`CONFIG_DEBUG=n` & `=y`) | Overflows `stime2tsc()` | HVM64: `stop_per=0 rc1=0 elapsed1=~136M cycles (~50 ms) rc2=0 rc3=0`, `far_future_irqs=0`, `short_irqs=1`; PV64: `stop_per=0 rc1=0 elapsed1=~135M cycles (~50 ms)` (`Test result: SUCCESS`) |
| Standard XTF `hvm64` and `pv64` `selftest` | Live nested Xen (`CONFIG_DEBUG=n` & `=y`) | N/A | `Test result: SUCCESS` on both builds |
| Qubes R4.3 `4.19.6` `-Werror` build & `objdump` | Binary disassembly | `shl %cl,%rdi` without overflow check | Shift-width, `delta >= (1ULL << (64 - shift))`, and addition carry checks saturate to `0xffffffffffffffff` |

## Untested Scope

No host pCPU livelock was triggered against unpatched Xen via `VCPUOP_set_singleshot_timer` or `MSR_IA32_TSC_DEADLINE` in this verification pass (defensive scope; the `stime2tsc()` `delta <<= 2` pCPU soft-lockup on stock `fd1959f` is already documented in `proofs/xenproject__xen__viridian-stimer-overflow/README.md`). Not tested on bare-metal Xen hardware. Under the Qubes OS threat model this is a DoS-only bug (non-QSB); under upstream Xen's security policy it is a guest-triggered host DoS.

## Artifacts

- `fix.patch`, `fix-4.19.patch` -- `stime2tsc()` saturation patch on `xen/arch/x86/time.c`
- `verify_exp_u19_ver_unit.c`, `unit_asan_ubsan.log` -- ASan/UBSan verification across 2.1-6.0 GHz
- `expu19v-timer-reach-main.c`, `expu19v-timer-check-main.c` -- XTF HVM64/PV64 tests
- `stock-debugn-dom0.log`, `patched-all-debugn-dom0.log`, `patched-all-debugy-dom0.log` -- verbatim nested Xen traces
- `objdump-stime2tsc-*.txt` -- stock vs patched `xen-syms` disassembly on `staging` and Qubes `4.19.6`

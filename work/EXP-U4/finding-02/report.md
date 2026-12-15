# EXP-U4-02: Signed 64-Bit Overflow, 32-Bit Missed-Tick Wrap, and Zero-Delta Division in Xen Viridian `start_stimer()`

## Summary
In `xen/arch/x86/hvm/viridian/time.c:166-224` (`xen-hypervisor-4.19.6-7.fc41`, `xen.git` `stable-4.19`, and `xen.git` `staging` HEAD), `start_stimer()` computes `int64_t expiration` from an unvalidated guest-controlled 64-bit `vs->count` (`HV_X64_MSR_STIMER0_COUNT..STIMER3_COUNT`) and asserts `ASSERT(expiration - now > 0)`.

## Mechanics
1. **Signed 64-bit overflow:** In periodic mode (`vs->config.periodic = 1`), `expiration = now + vs->count` overflows `int64_t` whenever `vs->count > INT64_MAX - now` (for example `0x8000000000000000ULL`), making `expiration - now <= 0`. On `CONFIG_DEBUG=y` hypervisors this immediately panics the Xen host in Ring -1 via `ASSERT(expiration - now > 0)` (`line 215`). On release builds (`CONFIG_DEBUG=n`), `timeout = (expiration - now) * 100ULL` also overflows `s_time_t` (`int64_t`) for large positive deltas (`> INT64_MAX / 100`).
2. **Integer division truncation to zero (`vs->count < missed`):** When a non-lazy periodic timer (`vs->started && !vs->config.lazy`) misses `2` or `3` ticks with `vs->count` equal to `1` or `2` (e.g. `vs->count = 1, missed = 2`), `vs->count / missed` evaluates to `0`, setting `expiration = now` (`expiration - now == 0`), which also trips `ASSERT(expiration - now > 0)` on debug hypervisors and arms a `0`-ns timer on release builds.
3. **32-bit `unsigned int missed` truncation:** `unsigned int missed = ((now - expiration) / vs->count) + 1` truncates a 64-bit quotient to 32 bits; if `(uint32_t)(((now - expiration) / vs->count) + 1) == 0`, `missed` wraps to `0` and leaves `expiration <= now`.

## Qubes OS Configuration Scope
Default Qubes OS R4.3.2 `<viridian/>` enables `BASE`, `FREQ`, `TIME_REF_COUNT`, `APIC_ASSIST`, `CRASH_CTL`, `NO_VP_LIMIT`, and `CPU_HOTPLUG`, but **not** `STIMER`. `HVMPV_stimer` is opt-in (via `viridian=['defaults','stimer']` or libvirt `<hyperv><stimer state='on'/>`), and Qubes ships `CONFIG_DEBUG=n`, so this is LOW severity on Qubes OS and an upstream Xen `ASSERT`/timer fix.

## Minimal Maintainer-View Fix
Clamp `count` / single-shot `delta` to `(~0ULL >> 2) / 100` (preventing `int64_t` and `s_time_t` `* 100` overflow), widen `missed` to `uint64_t`, and floor `count / missed` at `1` tick with `max_t(uint64_t, count / missed, 1)`. Full `xen.gz` build verified with `-Werror` on both `xen-4.19.6-qubes` and `xen-staging` (`CONFIG_DEBUG=y`).

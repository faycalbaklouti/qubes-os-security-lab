# EXP-U4-xen-e2e Summary

All 3 Xen findings from `EXP-U4-ver` were verified end to end on real nested Xen `staging` (`fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`, `Xen 4.23-unstable`, `gcc 13.3.0`) inside KVM QEMU, with proofs published to the public tracker and anonymous `[RFC PATCH]` mails (no `Signed-off-by:`) queued in `JUDGE-QUEUE/items/`.

## Before / After Results

| Finding | Build(s) Tested | Stock (`fd1959f`) | Patched | Regression | `security@` Cc? |
|---|---|---|---|---|---|
| `EXP-U4-04` (`memory.c` + `p2m-pod.c`) | `CONFIG_DEBUG=n` & `=y` | Dom0 `order=18` odd GFN: `51.0 ms` (`debug=n`) / `296.7 ms` (`debug=y`). Non-control `XSM_TARGET` stubdom `order=18`: allowed (`rc=1`, `820.9M` TSC cycles / ~297 ms, `173 ms` wall on `debug=n`). | Dom0 `order=18` odd GFN: `0.076 ms` (`debug=n`, 671x faster) / `0.700 ms` (`debug=y`). Stubdom `order=18`: rejected (`rc=0`, `5.8k` TSC cycles / ~2 us, `20 ms` wall on `debug=n`); `order=9` still allowed (`rc=1`). | Normal PoD HVM boot (`memory=128, maxmem=512`, XTF `hvm64` `selftest`): `SUCCESS` on both builds. | **NO** (`CONFIG_PAGEALLOC_MAX_ORDER` is `18` on x86_64, not `20`; `populate_physmap()` preempts between extents; worst-case release non-preemptible latency ~51–59 ms from compromised non-PCI stubdom, well below 5 s watchdog). |
| `EXP-U4-02` (`viridian/time.c`) | `CONFIG_DEBUG=n` & `=y` | `debug=y`: `count=0x8000000000000000ULL` -> immediate host panic `Assertion 'expiration - now > 0' failed at arch/x86/hvm/viridian/time.c:215`. **`debug=n` (release!)**: `count=0x00a3d70a3d70a3d8ULL` -> `stime2tsc()` `delta <<= 2` overflow -> permanent host pCPU APIC-timer hard-IRQ livelock (`watchdog: BUG: soft lockup - CPU#1 stuck for 26s!`). | Patch improved from `(~0ULL >> 2) / 100` (which live E2E caught triggering the same `stime2tsc()` livelock!) to `DAYS(365) / 100` + unsigned missed-expiration math. All 4 edge cases survive cleanly on both `debug=y` and `debug=n` (50 ms wait finishes in 50.35 ms, 0 premature one-shot IRQs). | Pre/post 5 ms periodic STIMER delivery (5/5 IRQs) + XTF `hvm64` `selftest`: `SUCCESS` on both builds. | **YES** (live E2E proved an unprivileged HVM guest with `HVMPV_stimer` enabled permanently livelocks a host pCPU on **release** `CONFIG_DEBUG=n` Xen; already public per zero-embargo policy; note default Qubes OS 4.3 `<viridian/>` does not enable `stimer`). |
| `EXP-U4-03` (`hpet.c` + `vpt.c`) | `CONFIG_DEBUG=y` | Unassisted 3-vCPU HVM32 XTF guest crashes stock `debug=y` in seconds (3/3 runs): `Assertion 'unreachable' failed at arch/x86/hvm/hpet.c:222`. | Patch improved to also balance `gsi_assert_count` via `hvm_ioapic_deassert()` in `hpet_timer_fired()` (duplicate fire) and `pt_update_irq()` (generation mismatch). Survives 250,000 BSP iters (`117,024` AP1 + `96,003` AP2 writes, `10,666` `HPET_STATUS` clears) with 0 crashes. | Pre/post normal HPET level-triggered IRQ on the same raced GSI 20 (`hpet_irqs=1 HPET_STATUS=0x0 RTE20=0x8061`) + XTF `hvm64` `selftest`: `SUCCESS`. | **NO** (on `CONFIG_DEBUG=n`, `ASSERT_UNREACHABLE()` compiles out and the `gsi_assert_count` leak only affects that guest's own virtual HPET GSI). |

## Proof Permalinks
- `EXP-U4-04`: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2176727090c46dd9c1f535269ca7eb34623b7cd2/proofs/xenproject__xen__pod-order-and-chunk/README.md
- `EXP-U4-02`: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/435f9e1c623b269d6f67517363f500527464a05e/proofs/xenproject__xen__viridian-stimer-overflow/README.md
- `EXP-U4-03`: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c7b2f1ee9ef4b05b13f821cdf1c36cda64c938a8/proofs/xenproject__xen__hpet-isr-race/README.md

## Judge Queue Manifests
- `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/EXP-U4-xen-e2e-pod-order-chunk-rfc.json`
- `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/EXP-U4-xen-e2e-viridian-stimer-rfc.json`
- `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/EXP-U4-xen-e2e-hpet-isr-race-rfc.json`

#!/usr/bin/env python3
import json
from pathlib import Path

BASE = Path("/srv/qubes-lab/runs/completion-20261212/EXP-U4-xen-e2e")
RFC = BASE / "rfc"
QUEUE = Path("/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items")

d03 = RFC / "03-hpet-isr-race"
d03.mkdir(parents=True, exist_ok=True)

patch03_diff = (BASE / "patches/03-xen-staging-hpet-isr-race.patch").read_text()
proof03_url = "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c7b2f1ee9ef4b05b13f821cdf1c36cda64c938a8/proofs/xenproject__xen__hpet-isr-race/README.md"

(d03 / "recipients.txt").write_text("""to: xen-devel@lists.xenproject.org
cc: Jan Beulich <jbeulich@suse.com>
cc: Andrew Cooper <andrew.cooper3@citrix.com>
cc: "Roger Pau Monné" <roger.pau@amd.com>
cc: Teddy Astie <teddy.astie@vates.tech>
""")

(d03 / "0001-x86-hpet-handle-concurrent-level-timer-re-arming-in-.patch").write_text(f"""From 0000000000000000000000000000000000000000 Mon Sep 17 00:00:00 2001
From: faycalbaklouti <uugzozefng@proton.me>
Date: Sat, 12 Dec 2026 17:45:00 +0000
Subject: [RFC PATCH] x86/hpet: handle concurrent level timer re-arming in hpet_timer_fired()

In pt_update_irq(), PTSRC_ioapic level timers call hvm_ioapic_assert()
and, when the IO-APIC pin is masked, acquire pt_vcpu_lock(v), call
pt_irq_fired(), drop pt_vcpu_lock(v), and invoke pt->cb
(hpet_timer_fired()) outside the lock.

When another vCPU concurrently writes HPET_Tn_CMP on the same timer, two
races occur:

1. After pt_vcpu_unlock(v) and before hpet_timer_fired() acquires
   write_lock(&h->lock), the second vCPU sees h->hpet.isr[tn] still
   clear and re-arms the level timer.  When the second callback fires,
   __test_and_set_bit(tn, &h->hpet.isr) returns true and triggers
   ASSERT_UNREACHABLE() on CONFIG_DEBUG=y builds, while leaking one
   gsi_assert_count increment on CONFIG_DEBUG=n builds.
2. Between hvm_ioapic_assert() and re-acquiring pt_vcpu_lock(v) in
   pt_update_irq(), if the second vCPU destroys or re-arms the timer
   (changing pt->generation), pt_irq_fired() and cb are skipped without
   deasserting the IO-APIC pin, also leaking gsi_assert_count.

Balance both paths: have hpet_timer_fired() call hvm_ioapic_deassert()
when h->hpet.isr[tn] is already set instead of asserting unreachable,
and have pt_update_irq() call hvm_ioapic_deassert() if the level timer
was removed or replaced before pt_irq_fired() ran.
---
Sent as an anonymous RFC without a Signed-off-by line (this account
contributes anonymously; a maintainer is welcome to adopt and sign off
on the change under their own name).  Prepared with AI assistance.

Tested on Xen staging fd1959f8f6f5 (CONFIG_DEBUG=y, gcc 13.3.0) booted
inside nested KVM QEMU (4 vCPUs, 2.70 GHz x86_64; host KSM=1, dom0
KSM=0) with a 3-vCPU HVM32 XTF guest (vcpus=3, hpet=1).  Not tested on
bare-metal Xen hardware.

Key before/after results:

  Stock CONFIG_DEBUG=y (3/3 runs crashed within seconds):
    (XEN) Xen call trace:
    (XEN)    [<ffff82d040302f3d>] R arch/x86/hvm/hpet.c#hpet_timer_fired+0x92/0xe1
    (XEN)    [<ffff82d04031d8e0>] F pt_update_irq+0x3b3/0x3ee
    (XEN) Panic on CPU 1:
    (XEN) Assertion 'unreachable' failed at arch/x86/hvm/hpet.c:222

  Patched CONFIG_DEBUG=y:
    Pre-race normal HPET level IRQ: hpet_irqs=1 HPET_STATUS=0x0 RTE20=0x8061
    Completed 250000 BSP race iterations (ap1_writes=117024, ap2_writes=96003, ap_clears=10666)
    Post-race normal HPET level IRQ: hpet_irqs=1 HPET_STATUS=0x0 RTE20=0x8061
    Test result: SUCCESS
    XTF hvm64 selftest: Test result: SUCCESS

Full verbatim logs and test source:
{proof03_url}

{patch03_diff}-- 
2.43.0
""")

(QUEUE / "EXP-U4-xen-e2e-hpet-isr-race-rfc.json").write_text(json.dumps({
    "id": "EXP-U4-xen-e2e-hpet-isr-race-rfc",
    "lane": "EXP-U4-xen-e2e",
    "kind": "mail",
    "target": "xen-devel@lists.xenproject.org",
    "planned": [
        str(d03 / "0001-x86-hpet-handle-concurrent-level-timer-re-arming-in-.patch"),
        str(d03 / "recipients.txt"),
    ],
    "proof": proof03_url,
    "not_before": "",
    "notes": "Live nested Xen staging fd1959f8f6f5 CONFIG_DEBUG=y E2E verified (unassisted 3-vCPU HVM32 XTF guest). Stock crashes 3/3 times in seconds at Assertion 'unreachable' failed at arch/x86/hvm/hpet.c:222. Live E2E post-race level-IRQ regression also caught that simply removing ASSERT_UNREACHABLE() leaked gsi_assert_count[gsi] in both hpet_timer_fired() (duplicate fire) and pt_update_irq() (generation mismatch after hvm_ioapic_assert()), breaking subsequent level IRQs on that GSI. Refined 2-file fix (hpet.c + vpt.c) balances gsi_assert_count on both paths; patched Xen survives 250,000 BSP iterations (117,024 AP1 + 96,003 AP2 writes, 10,666 HPET_STATUS clears) and passes post-race normal level IRQ delivery on the same raced GSI 20 plus XTF hvm64 selftest. security@xenproject.org is intentionally NOT Cc'd: on CONFIG_DEBUG=n, ASSERT_UNREACHABLE() compiles out and the gsi_assert_count leak only affects the guest's own virtual HPET GSI. Anonymous [RFC PATCH] with NO Signed-off-by.",
}, indent=2) + "\n")

# Write lane SUMMARY.md
(BASE / "SUMMARY.md").write_text(f"""# EXP-U4-xen-e2e Summary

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
""")

print("RFC3_AND_SUMMARY_OK")

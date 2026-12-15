#!/usr/bin/env python3
import json
from pathlib import Path

BASE = Path("/srv/qubes-lab/runs/completion-20261212/EXP-U4-xen-e2e")
RFC = BASE / "rfc"
QUEUE = Path("/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items")

# ============================================================================
# 1. RFC for EXP-U4-04 (x86/PoD order limit and chunk coalescing)
# ============================================================================
d04 = RFC / "04-pod-order-and-chunk"
d04.mkdir(parents=True, exist_ok=True)

patch04_diff = (BASE / "patches/04-xen-staging-pod-order-and-chunk.patch").read_text()
proof04_url = "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2176727090c46dd9c1f535269ca7eb34623b7cd2/proofs/xenproject__xen__pod-order-and-chunk/README.md"

(d04 / "recipients.txt").write_text("""to: xen-devel@lists.xenproject.org
cc: Jan Beulich <jbeulich@suse.com>
cc: Andrew Cooper <andrew.cooper3@citrix.com>
cc: "Roger Pau Monné" <roger.pau@amd.com>
cc: Teddy Astie <teddy.astie@vates.tech>
cc: Anthony PERARD <anthony.perard@vates.tech>
cc: Michal Orzel <michal.orzel@amd.com>
cc: Julien Grall <julien@xen.org>
cc: Stefano Stabellini <sstabellini@kernel.org>
""")

(d04 / "0001-x86-PoD-restrict-MAX_ORDER-bypass-to-control-domain-.patch").write_text(f"""From 0000000000000000000000000000000000000000 Mon Sep 17 00:00:00 2001
From: faycalbaklouti <uugzozefng@proton.me>
Date: Sat, 12 Dec 2026 17:20:00 +0000
Subject: [RFC PATCH] x86/PoD: restrict MAX_ORDER bypass to control domain and coalesce chunks

populate_physmap() currently raises the extent_order limit to MAX_ORDER
(18 on x86_64, 1 GiB) whenever MEMF_populate_on_demand is set, regardless
of whether the caller is a control domain.  A non-control domain with
XSM_TARGET permission over a non-PCI HVM guest (such as a device-model
stubdomain) can therefore bypass max_order(curr_d) (9, 2 MiB) and submit
1 GiB PoD requests.

In addition, guest_physmap_mark_populate_on_demand() computes chunk_order
once from ffsl(gfn | left) - 1 before entering its loop.  An unaligned
order=18 GFN sets chunk_order=0 and executes 262,144 single-page
mark_populate_on_demand() calls without preemption.  Even if unaligned
ranges are coalesced, a pre-shattered 1 GiB range followed by an aligned
order=18 request scans all 262,144 4 KiB entries continuously under
gfn_lock(p2m).

Restrict the MAX_ORDER PoD exemption in populate_physmap() to
is_control_domain(curr_d), reject order > PAGE_ORDER_1G in
guest_physmap_mark_populate_on_demand(), and recompute chunk_order per
iteration from the current GFN alignment and remaining page count so
unaligned 1 GiB ranges coalesce to at most 19 chunks.
---
Sent as an anonymous RFC without a Signed-off-by line (this account
contributes anonymously; a maintainer is welcome to adopt and sign off
on the change under their own name).  Prepared with AI assistance.

Tested on Xen staging fd1959f8f6f5 (both CONFIG_DEBUG=n and
CONFIG_DEBUG=y, gcc 13.3.0) booted inside nested KVM QEMU (4 vCPUs,
2.70 GHz x86_64; host KSM=1, dom0 KSM=0).  Not tested on bare-metal Xen
hardware or non-x86 architectures.

Key before/after results:

  CONFIG_DEBUG=n (dom0, order=18, odd gfn=0x100001):
    stock:   rc=1 elapsed_us=51003 (51.003 ms)
    patched: rc=1 elapsed_us=76    (0.076 ms, 671x faster)

  CONFIG_DEBUG=y (non-control XSM_TARGET PV64 stubdom):
    stock:   order18_odd_gfn           -> rc=1 tsc_delta=820883052 (~297 ms)
             order18_shattered_aligned -> rc=1 tsc_delta=304216450 (~110 ms)
             order9_aligned_valid      -> rc=1 tsc_delta=16006
    patched: order18_odd_gfn           -> rc=0 tsc_delta=5848 (~2 us)
             order18_shattered_aligned -> rc=0 tsc_delta=3542 (~1 us)
             order9_aligned_valid      -> rc=1 tsc_delta=14626

  Normal PoD HVM regression (memory=128, maxmem=512, XTF hvm64 selftest):
    patched (debug=n & debug=y): Test result: SUCCESS

Full verbatim logs and test sources:
{proof04_url}

{patch04_diff}-- 
2.43.0
""")

(QUEUE / "EXP-U4-xen-e2e-pod-order-chunk-rfc.json").write_text(json.dumps({
    "id": "EXP-U4-xen-e2e-pod-order-chunk-rfc",
    "lane": "EXP-U4-xen-e2e",
    "kind": "mail",
    "target": "xen-devel@lists.xenproject.org",
    "planned": [
        str(d04 / "0001-x86-PoD-restrict-MAX_ORDER-bypass-to-control-domain-.patch"),
        str(d04 / "recipients.txt"),
    ],
    "proof": proof04_url,
    "not_before": "",
    "notes": "Live nested Xen staging fd1959f8f6f5 E2E verified on both CONFIG_DEBUG=n and CONFIG_DEBUG=y (dom0 + non-control XSM_TARGET PV64 stubdom + normal PoD HVM boot regression). security@xenproject.org is intentionally NOT Cc'd: on x86_64 CONFIG_PAGEALLOC_MAX_ORDER is 18 (1 GiB, not 20), and populate_physmap() preempts between extents, so worst-case release-build non-preemptible latency is ~51-59 ms per extent from a compromised non-PCI stubdom (well below the 5s NMI watchdog). Anonymous [RFC PATCH] with NO Signed-off-by per AGENTS.md section 7. Untested on bare-metal Xen.",
}, indent=2) + "\n")

# ============================================================================
# 2. RFC for EXP-U4-02 (x86/viridian start_stimer overflow & stime2tsc livelock)
# ============================================================================
d02 = RFC / "02-viridian-stimer-overflow"
d02.mkdir(parents=True, exist_ok=True)

patch02_diff = (BASE / "patches/02-xen-staging-viridian-stimer.patch").read_text()
proof02_url = "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/435f9e1c623b269d6f67517363f500527464a05e/proofs/xenproject__xen__viridian-stimer-overflow/README.md"

(d02 / "recipients.txt").write_text("""to: xen-devel@lists.xenproject.org
cc: Paul Durrant <paul@xen.org>
cc: Jan Beulich <jbeulich@suse.com>
cc: Andrew Cooper <andrew.cooper3@citrix.com>
cc: "Roger Pau Monné" <roger.pau@amd.com>
cc: Teddy Astie <teddy.astie@vates.tech>
cc: Xen.org security team <security@xenproject.org>
""")

(d02 / "0001-x86-viridian-prevent-overflow-and-zero-interval-in-s.patch").write_text(f"""From 0000000000000000000000000000000000000000 Mon Sep 17 00:00:00 2001
From: faycalbaklouti <uugzozefng@proton.me>
Date: Sat, 12 Dec 2026 17:20:00 +0000
Subject: [RFC PATCH] x86/viridian: prevent overflow and zero interval in start_stimer()

In start_stimer(), guest-supplied 64-bit vs->count values are added
directly to signed int64_t now and then multiplied by 100ULL before
programming vs->timer via set_timer(&vs->timer, timeout + NOW()).

This causes three problems from an unprivileged HVM guest when
HVMPV_stimer is enabled:

1. Signed overflow on CONFIG_DEBUG=y: writing vs->count = 1ULL << 63
   wraps expiration - now negative and triggers
   ASSERT(expiration - now > 0), crashing the host.
2. Host pCPU APIC-timer livelock on release builds (CONFIG_DEBUG=n):
   writing vs->count = 0x00a3d70a3d70a3d8ULL produces a positive
   timeout (~0x4000000000000020 ns) that overflows delta <<= scale->shift
   inside stime2tsc() on >= 2 GHz CPUs (scale->shift >= 2).
   MSR_IA32_TSC_DEADLINE is programmed in the past while vs->timer
   remains in the future, causing a continuous APIC timer interrupt
   storm and permanently stalling that host pCPU (dom0 soft lockup /
   RCU stall).
3. Zero catch-up interval: for non-lazy periodic timers with
   vs->count < missed <= 3, vs->count / missed truncates to 0, setting
   expiration == now and failing ASSERT(expiration - now > 0).

Cap the per-timer delta in start_stimer() to DAYS(365) / 100 (1 year in
100 ns ticks, < 2^55 ns so * 100ULL and stime2tsc() cannot overflow),
compute missed periodic expirations using unsigned subtraction, and clamp
the catch-up period to at least 1 tick.
---
Sent as an anonymous RFC without a Signed-off-by line (this account
contributes anonymously; a maintainer is welcome to adopt and sign off
on the change under their own name).  Prepared with AI assistance.

Note on security@xenproject.org Cc: this finding is already public (no
embargo), and live testing on CONFIG_DEBUG=n confirmed an unprivileged
HVM guest with HVMPV_stimer enabled can permanently livelock a host pCPU
via stime2tsc() overflow.  Note also that stime2tsc() itself does not
saturate when delta <<= scale->shift overflows; clamping in start_stimer()
fixes the Viridian entry point directly, and saturating stime2tsc() may
be worth a follow-up patch.

Tested on Xen staging fd1959f8f6f5 (both CONFIG_DEBUG=n and
CONFIG_DEBUG=y, gcc 13.3.0) booted inside nested KVM QEMU (4 vCPUs,
2.70 GHz x86_64; host KSM=1, dom0 KSM=0) with an HVM64 XTF guest
configured with viridian = [ "base", "time_ref_count", "synic",
"stimer", "stimer_direct" ].  Not tested on bare-metal Xen or Windows
guests.

Key before/after results:

  Stock CONFIG_DEBUG=y (periodic count=0x8000000000000000ULL):
    (XEN) Panic on CPU 1:
    (XEN) Assertion 'expiration - now > 0' failed at arch/x86/hvm/viridian/time.c:215

  Stock CONFIG_DEBUG=n (periodic count=0x00a3d70a3d70a3d8ULL):
    [   45.335394] watchdog: BUG: soft lockup - CPU#1 stuck for 26s! [sshd:949]
    (guest hung permanently, timed out after 35s)

  Patched CONFIG_DEBUG=y and CONFIG_DEBUG=n:
    Pre-edge normal periodic STIMER (5ms): received 5 periodic interrupts (want >= 5)
    Edge case 1 (0x8000000000000000ULL periodic): survived cleanly
    Edge case 2 (0x00a3d70a3d70a3d8ULL stime2tsc boundary): completed 50ms wait in 50.35ms
    Edge case 3 (0x8000000000000000ULL one-shot): survived cleanly (premature irqs=0)
    Edge case 4 (non-lazy periodic count=1): survived cleanly
    Post-edge normal periodic STIMER (5ms): received 5 periodic interrupts (want >= 5)
    XTF hvm64 selftest: Test result: SUCCESS

Full verbatim logs and test sources:
{proof02_url}

{patch02_diff}-- 
2.43.0
""")

(QUEUE / "EXP-U4-xen-e2e-viridian-stimer-rfc.json").write_text(json.dumps({
    "id": "EXP-U4-xen-e2e-viridian-stimer-rfc",
    "lane": "EXP-U4-xen-e2e",
    "kind": "mail",
    "target": "xen-devel@lists.xenproject.org (Cc: security@xenproject.org + Viridian/x86 maintainers)",
    "planned": [
        str(d02 / "0001-x86-viridian-prevent-overflow-and-zero-interval-in-s.patch"),
        str(d02 / "recipients.txt"),
    ],
    "proof": proof02_url,
    "not_before": "",
    "notes": "IMPORTANT: Live nested Xen E2E discovered that EXP-U4-02 is NOT debug-only! On stock release Xen (CONFIG_DEBUG=n, fd1959f8f6f5), writing HV_X64_MSR_STIMER0_COUNT = 0x00a3d70a3d70a3d8ULL produces timeout ~0x4000000000000020 ns, which overflows delta <<= scale->shift (+2 at 2.70 GHz) inside stime2tsc(), programming MSR_IA32_TSC_DEADLINE in the past and causing a permanent host pCPU APIC-timer hard-IRQ livelock (watchdog: BUG: soft lockup - CPU#1 stuck for 26s!). Our E2E run also caught that the initial (~0ULL >> 2)/100 clamp hit the exact same stime2tsc() livelock, so the patch was fixed to cap at DAYS(365)/100 (< 2^55 ns) with unsigned missed-expiration math, and re-verified on BOTH CONFIG_DEBUG=y and CONFIG_DEBUG=n (all 4 edge cases + pre/post 5ms periodic STIMER + XTF selftest PASS). Proof is already public (zero-embargo rule); security@xenproject.org is Cc'd because CONFIG_DEBUG=n release Xen with HVMPV_stimer enabled has a demonstrated unprivileged guest-to-host DoS (default Qubes OS 4.3 <viridian/> does not enable stimer). Anonymous [RFC PATCH] with NO Signed-off-by.",
}, indent=2) + "\n")

print("RFC_AND_QUEUE_1_AND_2_OK")

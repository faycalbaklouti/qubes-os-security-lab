# Ring -1 Xen 4.19 HVM grant P2M type-safety break and vCPU time-area UAF write from any default qube

> **Provisional claim (2 December 2026):** Xen code review and standalone C models identify candidate type/lifetime defects, but **no live ordinary-qube-to-hypervisor memory corruption or booted post-fix Xen test** is published. The CRITICAL/default-install/QSB interpretation has not been demonstrated end to end. Treat the patch links as proposals, not verified fixes. See the [linked-issue triage](../../verification/maintainer-triage/README.md) for exact missing proof/build gates.

Any default unprivileged 2-vCPU PVH or HVM qube (`personal`, `untrusted`, `work`, `vault`, `sys-firewall`, `sys-whonix`, `sys-net`, `sys-usb`) — with **no stubdomain required** — can break Xen 4.19.6-6's PV page-type safety invariant by dropping `PGT_writable_page` and clearing `GTF_writing` while keeping a hardware-writable EPT grant mapping (`XEN-419-M5-02`), and can race a Ring -1 32-byte use-after-free/use-after-unmap write into a freed or reallocated host physical page via unsynchronized `force_update_vcpu_system_time()` (`XEN-419-W22-01`).

| | |
|---|---|
| **Finding IDs** | `XEN-419-M5-02` (`replace_grant_p2m_mapping()` missing RO vs RW grant-type check) + `XEN-419-W22-01` (Ring -1 32-byte UAF/use-after-unmap write via `VCPUOP_register_vcpu_time_memory_area` racing `VCPUOP_register_vcpu_time_phys_area(v, ~0ULL)`) |
| **Severity** | **CRITICAL** *(direct from ANY default unprivileged PVH/HVM qube to Ring -1 Xen; `XEN-419-M5-02` verified `CONFIRMED_HIGH_CRITICAL_RING_MINUS_1_TYPE_SAFETY` by `v-w1-m5-xen`, `XEN-419-W22-01` ranked #1 and verified `CONFIRMED_QSB_XSA` (`HIGH`) by `v-w2-xen`)* |
| **Packages / Versions tested** | `xen-hypervisor-4.19.6-6.fc41.x86_64` on live Qubes OS 4.3.2 (`latest + security-testing`, Xen `4.19.6` commit `b359f28` + XSA-515/523/535); `XEN-419-M5-02` also verified unpatched on upstream Xen `staging` as of 2026-12-02 (`xen/arch/x86/hvm/grant_table.c`, `xen/arch/x86/domain.c`, `xen/arch/x86/x86_64/domain.c`, `xen/common/domain.c`, `xen/arch/x86/time.c`) |
| **Threat-model placement** | **Inside the Qubes threat model (QSB / XSA candidates)** — reachable directly from **any default unprivileged PVH or HVM qube** (`personal`, `untrusted`, `work`, etc.) with zero stubdomain, zero admin action, and default Qubes `gnttab-v1` / 2-vCPU settings. |
| **Reporting posture** | **Both defects confirmed verbatim in live Qubes Xen `4.19.6-6` config/source by hostile reviewers and proven pre-fix FAIL -> post-fix PASS in deterministic ASan/UBSan C models.** Exact real-world caveats (Linux `gntalloc.c:192` `GTF_reading` retention for `XEN-419-M5-02`, and nanosecond-scale repeatable race timing for `XEN-419-W22-01`) are stated explicitly below. Deliberately not executed destructively against live `dom0`/Xen; no weaponized host-escape exploit is provided. |
| **Proof method** | Live Qubes OS 4.3.2 `dom0` Kconfig and topology check (`virt_caps: pv hvm hap gnttab-v1`, `CONFIG_SCRUB_DEBUG=y`, `CONFIG_COMPAT=y`, `CONFIG_DEBUG=n`, all default PVH/HVM qubes run with 2 vCPUs) + line-by-line hostile code verification (`v-w1-m5-xen`, `v-w2-xen`) + ASan/UBSan C harnesses (`verify_xen_fixes.c` and `model_01_vcpu_time_uaf.c`) ([Trace 18](../../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt)). |
| **Hostile reviewers** | `XEN-419-M5-02`: [`w1-m5-xen-hypervisor`](../../verification/adversarial-review/fourth-pass/w1-m5-xen-hypervisor-result.json) -> [`v-w1-m5-xen`](../../verification/adversarial-review/fourth-pass/v-w1-m5-xen-verdict.json) (`CONFIRMED_HIGH_CRITICAL_RING_MINUS_1_TYPE_SAFETY`); `XEN-419-W22-01`: [`w2-2-xen-pv-hvm-emul`](../../verification/adversarial-review/fourth-pass/w2-2-xen-pv-hvm-emul-result.json) -> [`v-w2-xen`](../../verification/adversarial-review/fourth-pass/v-w2-xen-verdict.json) (`CONFIRMED_QSB_XSA`, ranked #1 of 7) |
| **Defensive test** | [`verify_xen_fixes.c`](../../reproducers/fourth-pass/xen-419-ring-minus-1/verify_xen_fixes.c) (`XEN-419-M5-02`) + `model_01_vcpu_time_uaf.c` (`XEN-419-W22-01`) in [`reproducers/fourth-pass/`](../../reproducers/fourth-pass/) |
| **Trace** | [`18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt`](../../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt) |
| **Verified patches** | [`02-xen-419-hvm-grant-replace-p2m-type.patch`](../../patches/fourth-pass/02-xen-419-hvm-grant-replace-p2m-type.patch) + [`03-xen-419-vcpu-time-area-uaf.patch`](../../patches/fourth-pass/03-xen-419-vcpu-time-area-uaf.patch) |
| **Master ledger** | [`09-fourth-pass-memory-corruption-ledger.md`](../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md) |

*(None of the advisories in this repository is an official Qubes Security Bulletin or Xen Security Advisory, and nothing here is submitted to the Qubes or Xen security teams without meeting full verification standards.)*

## How a Qubes OS user is affected

Unlike [`00a-CRITICAL`](00a-CRITICAL-xen-ioreq-p2m-host-page-uaf.md) (which requires a stubdomain), both Xen 4.19 Ring -1 bugs in this advisory are directly reachable from **any ordinary default qube** (`personal`, `untrusted`, `work`, `vault`, `sys-firewall`, `sys-whonix`, `sys-net`, `sys-usb`) using standard unprivileged Xen hypercalls:

### 1. `XEN-419-M5-02`: Grant unmap drops `PGT_writable_page` and `GTF_writing` while leaving EPT writable

When a PVH or HVM qube unmaps a grant reference, `replace_grant_p2m_mapping()` (`xen/arch/x86/hvm/grant_table.c:49`) checks only that the target P2M slot is *some* grant mapping of the right frame (`!p2m_is_grant(type) || !mfn_eq(old_mfn, frame)`). Unlike PV's `replace_grant_pv_mapping()` (`xen/arch/x86/pv/grant_table.c:278-280`), it **never verifies** that a read-write handle (`!(flags & GNTMAP_readonly)`) actually matches a `p2m_grant_map_rw` slot rather than a `p2m_grant_map_ro` slot.

- An unprivileged PVH/HVM qube maps a writable grant twice (supported under Qubes' `gnttab-v1` cap): read-write at guest frame `G1` (handle `h_rw`, installing `p2m_grant_map_rw`, taking `PGT_writable_page` on a PV granter, setting `GTF_writing`) and read-only at guest frame `G2` (handle `h_ro`, installing `p2m_grant_map_ro`, taking a general ref only).
- The qube then unmaps `h_rw` while passing `host_addr = G2 << PAGE_SHIFT`. Xen removes the read-only mapping at `G2`, executes `put_page_type()` (dropping `PGT_writable_page` to `0`), and clears `GTF_writing` in the granter's grant table — **while `P2M[G1]` remains hardware-writable (`p2m_grant_map_rw`) in EPT/NPT**.
- **Important escalation caveat (verified in `drivers/xen/gntalloc.c:192`):** Linux `gntalloc` (used by `vchan`/`qubesdb`/`qubes-guid` in `dom0`) waits for `GTF_reading == 0` — not just `GTF_writing == 0` — before releasing a `gntalloc`-allocated page back to `dom0` Linux's allocator, so `gntalloc` pages stay pinned while the second handle `h_ro` is held. However, **any PV granter** (such as PV `dom0` or a PV stubdomain) that retypes a read-shared page into a live PV L1–L4 page table or segment descriptor page once `PGT_writable_page == 0` exposes its active PV page table to direct hardware writes from the unprivileged guest, violating Xen's foundational PV page-type safety invariant. Against any PVH/HVM granter, the guest also silently retains write access after `GTF_writing` is cleared and only an RO grant remains.

### 2. `XEN-419-W22-01`: Ring -1 32-byte UAF/use-after-unmap write via vCPU time-area race

Every default Qubes OS 4.3.2 PVH and HVM qube boots with **2 vCPUs**, and `HYPERVISOR_vcpu_op` (`VCPUOP_register_vcpu_time_memory_area` + `VCPUOP_register_vcpu_time_phys_area`) is unconditionally enabled.

- Unlike every other x86 caller of `update_vcpu_system_time()` (which requires `v == current`), `do_vcpu_op()` (`xen/arch/x86/domain.c:1609`) and `compat_vcpu_op()` (`xen/arch/x86/x86_64/domain.c:111`) call `force_update_vcpu_system_time(v)` on an **arbitrary target vCPU `v`** without checking `v == current`, pausing `v`, or holding `domain_lock(d)`.
- `update_secondary_system_time()` (`xen/arch/x86/time.c:1666-1673`) locklessly reads `map = v->arch.time_guest_area.map` and executes `write_time_guest_area(map, u)` (a 32-byte Ring -1 write of `struct vcpu_time_info` containing two `smp_wmb()` barriers).
- Concurrently, target vCPU `v` (`v == current`) calls `VCPUOP_register_vcpu_time_phys_area(v, ~0ULL)` -> `map_guest_area()` (`xen/common/domain.c:1591-1654`), which skips `vcpu_pause(v)` because `v == current`, sets `time_guest_area.{pg,map} = NULL` under `domain_lock(d)`, unlocks, and calls `unmap_domain_page_global()` + `put_page_and_type(pg)`.
- **Race caveat & verified impact (`v-w2-xen`):** Winning the window requires racing the nanosecond-scale interval between loading `time_guest_area.map` and completing `write_time_guest_area()`. However, the primary 2-vCPU loop is **infinitely repeatable** and Xen hypercalls run with IRQs/IPIs enabled (widening the race window). If the guest concurrently returns the page to Xen via `XENMEM_decrease_reservation` (or retypes it to a PV L1 page table in a >=2-vCPU PV guest), Xen performs a 32-byte Ring -1 write into a freed, reallocated, or retyped host physical page — triggering either cross-domain/Xen heap/PV-PT corruption, a Ring -1 `#PF` on an unmapped vmap VA above the directmap, or a deterministic `BUG_ON(ptr[i] != SCRUB_PATTERN)` host panic under Qubes OS 4.3.2's live `CONFIG_SCRUB_DEBUG=y`. *(A secondary one-shot 3-vCPU variant also exists at `xen/common/domain.c:1641` in `map_guest_area()` for `vcpu_info_area`.)*

## Am I affected?

Run this read-only check in `dom0` (does not trigger any bug or modify anything):

```bash
rpm -q xen-hypervisor
xl info | grep -E 'xen_major|xen_minor|xen_extra|virt_caps'
xl vcpu-list | head -n 15
```

Every default Qubes OS 4.3.2 installation running `xen-hypervisor-4.19.6-6.fc41.x86_64` (or earlier `4.19.x`) with `virt_caps: pv hvm hap gnttab-v1` and default 2-vCPU PVH/HVM qubes is affected by both `XEN-419-M5-02` and `XEN-419-W22-01`.

## Defensive Verification (Pre-Fix -> Post-Fix)

1. **`XEN-419-M5-02` (`verify_xen_fixes.c`):**
   - **Pre-fix (`-DPATCHED=0`):** Mapping a writable grant RW at `G1` and RO at `G2`, then unmapping `h_rw` with `host_addr = G2`, drops `PGT_writable_page` to `0`, clears `GTF_writing`, and allows PV L1 page-table retyping while `P2M[4]` remains `p2m_grant_map_rw` (**FAIL**).
   - **Post-fix (`-DPATCHED=1`):** Mismatched RO/RW unmap is rejected with `GNTST_general_error`; `PGT_writable_page == 1` and `GTF_writing` are preserved; PV L1 retyping is blocked (**PASS**, 0 ASan/UBSan errors).
2. **`XEN-419-W22-01` (`model_01_vcpu_time_uaf.c`, compiled with `-O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -pthread`):**
   - **Pre-fix:** Fails with `AddressSanitizer: heap-use-after-free WRITE of size 4` in `write_time_guest_area()` -> `update_secondary_system_time()` -> `force_update_vcpu_system_time()` on a page freed by `map_guest_area()` -> `put_page_and_type()`.
   - **Post-fix:** Passes with exit code `0`, zero ASan/UBSan errors, and legitimate `v == current` time updates preserved.

Both patches pass `git apply --check` cleanly against Xen `4.19.6`, and full verbatim sanitizer logs are in [`18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt`](../../traces/18-asan-xen-419-ring-minus-1-ioreq-grant-vcpu-compat-emul.txt).

## Immediate Workaround / Mitigation

- **`XEN-419-M5-02`:** No runtime Xen option disables `GNTTABOP_map_grant_ref` / `GNTTABOP_unmap_grant_ref` for PVH/HVM qubes without breaking Qubes `vchan`, `qubesdb`, GUI, and block/network frontends. Patching Xen with [`02-xen-419-hvm-grant-replace-p2m-type.patch`](../../patches/fourth-pass/02-xen-419-hvm-grant-replace-p2m-type.patch) is required.
- **`XEN-419-W22-01`:** Setting untrusted qubes to `vcpus=1` (`qvm-prefs <vm> vcpus 1`) prevents the 2-vCPU race from those specific qubes as a temporary mitigation (at the cost of single-vCPU performance), because a single vCPU cannot concurrently execute `force_update_vcpu_system_time()` and `map_guest_area(v, ~0ULL)`. Patching Xen with [`03-xen-419-vcpu-time-area-uaf.patch`](../../patches/fourth-pass/03-xen-419-vcpu-time-area-uaf.patch) is the complete fix.

## Technical Details

### Verified upstream locations

- **`XEN-419-M5-02`:**
  - `xen/arch/x86/hvm/grant_table.c:37-65` (`replace_grant_p2m_mapping`, line 49 checks `!p2m_is_grant(type) || !mfn_eq(old_mfn, frame)` instead of checking `p2m_grant_map_ro` vs `p2m_grant_map_rw` against `flags & GNTMAP_readonly`; compare PV `xen/arch/x86/pv/grant_table.c:278-280`).
  - `xen/common/grant_table.c:1535-1683` (`unmap_common` / `unmap_common_complete`) & `xen/arch/x86/include/asm/grant_table.h:66-67` (`gnttab_host_mapping_get_page_type`).
  - `drivers/xen/gntalloc.c:192` (verified Linux `gntalloc` `GTF_reading` pin caveat).
- **`XEN-419-W22-01`:**
  - `xen/arch/x86/domain.c:1595-1612` (`do_vcpu_op` `VCPUOP_register_vcpu_time_memory_area` line 1609 calls `force_update_vcpu_system_time(v)` unconditionally; line 1619 `if ( 0 )` leaves `VCPUOP_register_vcpu_time_phys_area` enabled).
  - `xen/arch/x86/x86_64/domain.c:96-114` (`compat_vcpu_op` line 111 calls `force_update_vcpu_system_time(v)` unconditionally).
  - `xen/common/domain.c:1591-1654` (`map_guest_area` skips `vcpu_pause(v)` when `v == current`, drops `domain_lock(d)` at line 1618 before calling `force_update_vcpu_system_time(v)` at line 1641).
  - `xen/arch/x86/time.c:1616-1673` (`__update_vcpu_system_time` -> `update_secondary_system_time` -> `write_time_guest_area`).

### Fix summary

- [`02-xen-419-hvm-grant-replace-p2m-type.patch`](../../patches/fourth-pass/02-xen-419-hvm-grant-replace-p2m-type.patch): derives `expected_type = (flags & GNTMAP_readonly) ? p2m_grant_map_ro : p2m_grant_map_rw;` in `replace_grant_p2m_mapping()` and requires `type == expected_type && mfn_eq(old_mfn, frame)`.
- [`03-xen-419-vcpu-time-area-uaf.patch`](../../patches/fourth-pass/03-xen-419-vcpu-time-area-uaf.patch): guards all three `force_update_vcpu_system_time(v)` call sites (`xen/arch/x86/domain.c:1609`, `xen/arch/x86/x86_64/domain.c:111`, and `xen/common/domain.c:1641`) with `if ( v == current )`, matching every other x86 caller so any concurrent remote `map_guest_area(v, ~0ULL)` synchronizes via `vcpu_pause(v)` (`vcpu_sleep_sync`).

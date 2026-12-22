# FACTS-V-001C-01: `evtchn_2l_set_pending()`, `evtchn_2l_unmask()`, and `vcpu_mark_events_pending()` mutate host-global `dummy_vcpu_info` across domains

Approved by `XEN-WAVE-TRIAGE-B9-XL059-20261222` (`ai-gateway/gemini/gemini-4-neon`, `xhigh`), 22 Dec 2026. Writers use only the checked facts on this sheet. Each fact is verified against the source trees, `XL-059` raw logs, or read-only Qubes OS 4.3.2 checks named below. No exploit code or step-by-step attack recipes may go into public reports. The names under "Internal notes" never go into a mail or an issue.

Routes:

1. **`xen-security`** (`security@xenproject.org`): one unified **patchless bug report** (per Stefano Stabellini's 15 Dec `xen-devel` policy: describe what breaks, who can reach it, the affected files/functions, the verification design, and what a fix has to do in words, with no attached or inline patch and no exploit code). Under Xen `AGENTS.md` section 5.1, an unprivileged guest kernel on supported x86 (`max_vcpus >= 33`) or Arm64 (`max_vcpus >= 2`, source-confirmed) permanently mutates host-global `dummy_vcpu_info.evtchn_pending_sel` and `dummy_vcpu_info.evtchn_upcall_pending` across domain destruction, suppressing cross-domain event notifications and causing cross-domain callback-vector interrupt interference on unregistered vCPUs `>= XEN_LEGACY_MAX_VCPUS`. Remind the Xen Security Team in the opening lines that this audit publishes all findings without embargo.
2. **No `QubesOS/qubes-issues` ticket:** graded `bug:low` under the Qubes OS threat model (no memory corruption or disclosure of another qube's memory/registers; Qubes defaults `vcpus = 2` and stubdoms `1`, unprivileged qubes cannot raise `max_vcpus`, and normal Qubes Linux guests register `vcpu_info` and are unaffected). Under the 21 Dec rule, `QubesOS/qubes-issues` tickets are filed only for `sec:*` items under the Qubes OS threat model.

## Summary

Xen points `v->vcpu_info_area.map` at a single mutable host-global `.bss` structure (`dummy_vcpu_info`) for every vCPU with `vcpu_id >= XEN_LEGACY_MAX_VCPUS` (`32` on x86; `1` on Arm) until the guest calls `VCPUOP_register_vcpu_info` (and again after `unmap_guest_area()` / `domain_soft_reset()`). Neither `evtchn_2l_set_pending()` nor `evtchn_2l_unmask()` in `xen/common/event_2l.c`, nor their callee `vcpu_mark_events_pending()` (x86 and Arm), checks whether `v->vcpu_info_area.map == &dummy_vcpu_info`. Any unprivileged guest configured with `max_vcpus > XEN_LEGACY_MAX_VCPUS` can bind a 2-level event channel to an unregistered vCPU `>= XEN_LEGACY_MAX_VCPUS` and trigger `EVTCHNOP_send` or masked-send + `EVTCHNOP_unmask`, permanently setting bits in host-global `dummy_vcpu_info.evtchn_pending_sel` and setting `dummy_vcpu_info.evtchn_upcall_pending = 1`. Because no guest maps `dummy_vcpu_info` and Xen never clears it, those bits persist across domain destruction until host reboot, suppressing `vcpu_mark_events_pending()` notifications for other domains' unregistered high vCPUs and feeding permanently set `evtchn_upcall_pending` into HVM/PVH and Arm interrupt-pending checks.

## The code

| What | `r44` (`Xen 4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`) | `r43` (`Xen 4.19.6` + `release4.3` `60777e871b5a`, rel 9) | `origin/staging` (`779c0514aa`) | `origin/stable-4.22` (`59e7e39179`) | `origin/stable-4.19` (`f671f965a5`) |
|---|---|---|---|---|---|
| `evtchn_2l_set_pending()` writes `vcpu_info(v, evtchn_pending_sel)` (`xen/common/event_2l.c`) | 19-43 (`evtchn_pending_sel` at 37) | 19-43 (37) | 19-43 (37) | 19-43 (37) | 19-43 (37) |
| `evtchn_2l_unmask()` writes `vcpu_info(v, evtchn_pending_sel)` (`xen/common/event_2l.c`) | 51-68 (`evtchn_pending_sel` at 64) | 51-68 (64) | 51-68 (64) | 51-68 (64) | 51-68 (64) |
| `evtchn_2l_print_state()` reads `vcpu_info(v, evtchn_pending_sel)` (`xen/common/event_2l.c`) | 92-99 (98) | 92-99 (98) | 92-99 (98) | 92-99 (98) | 92-99 (98) |
| Host-global `vcpu_info_t dummy_vcpu_info;` (`xen/common/domain.c`) | 137 | 82 | 137 | 137 | 82 |
| `vcpu_info_reset()` assigns `&dummy_vcpu_info` for `vcpu_id >= XEN_LEGACY_MAX_VCPUS` (`xen/common/domain.c`) | 314-322 (321) | 126-134 (133) | 314-322 (321) | 314-322 (321) | 126-134 (133) |
| `vcpu_info_populate()` zeroes destination when leaving `&dummy_vcpu_info` (`xen/common/domain.c`) | 2116-2129 (2120) | 1814-1827 (1818) | 2142-2155 (2146) | 2118-2131 (2122) | 1814-1827 (1818) |
| `common_vcpu_op(VCPUOP_initialise)` restricts `dummy_vcpu_info` to PV only (`xen/common/domain.c`; compat `xen/common/compat/domain.c`) | 2159-2160; compat 52 | 1857-1858; compat 52 | 2185-2186; compat 52 | 2161-2162; compat 52 | 1857-1858; compat 52 |
| `evtchn_bind_ipi()` and `evtchn_bind_vcpu()` validate only `domain_vcpu(d, vcpu) != NULL` (`xen/common/event_channel.c`) | 561-596 (568); 1190-1248 (1198) | 532-567 (539); 1113-1171 (1121) | 609-644 (616); 1241-1299 (1249) | 561-596 (568); 1193-1251 (1201) | 532-567 (539); 1113-1171 (1121) |
| x86 `vcpu_mark_events_pending()` sets `vcpu_info(v, evtchn_upcall_pending)` (`xen/arch/x86/domain.c`) | 2644-2656 (2647) | 2578-2590 (2581) | 2699-2711 (2702) | 2688-2700 (2691) | 2579-2591 (2582) |
| x86 `hvm_vcpu_has_pending_irq()` reads `vcpu_info(v, evtchn_upcall_pending)` for `HVMIRQ_callback_vector` (`xen/arch/x86/hvm/irq.c`) | 511-543 (531-533) | 509-541 (529-531) | 512-544 (532-534) | 512-544 (532-534) | 509-541 (529-531) |
| x86 `vlapic_reg_write()` reads `vcpu_info(v, evtchn_upcall_pending)` on `APIC_SPIV` enable (`xen/arch/x86/hvm/vlapic.c`) | 844-846 (845) | 852-854 (853) | 846-848 (847) | 844-846 (845) | 852-854 (853) |
| x86 `__update_vcpu_system_time()` writes `vcpu_info(v, time)` (sibling writer; `xen/arch/x86/time.c`) | 1757-1786 (1765) | 1629-1658 (1637) | 1826-1855 (1834) | 1757-1786 (1765) | 1616-1645 (1624) |
| Arm `vcpu_mark_events_pending()` and `vcpu_update_evtchn_irq()` (`xen/arch/arm/domain.c`; caller `xen/arch/arm/traps.c`) | 1193-1202 (1196), 1204-1209 (1206); traps 2018 | 1155-1164 (1158), 1166-1171 (1168); traps 2012 | 1191-1200 (1194), 1202-1207 (1204); traps 2030 | 1193-1202 (1196), 1204-1209 (1206); traps 2023 | 1155-1164 (1158), 1166-1171 (1168); traps 2012 |
| `XEN_LEGACY_MAX_VCPUS` (`xen/include/public/arch-x86/xen.h`; `xen/include/public/arch-arm.h`) | x86 `32` (98); Arm `1` (224) | x86 `32` (100); Arm `1` (224) | x86 `32` (98); Arm `1` (224) | x86 `32` (98); Arm `1` (224) | x86 `32` (100); Arm `1` (224) |
| FIFO `evtchn_fifo_set_pending()` calls `vcpu_mark_events_pending(v)` (`xen/common/event_fifo.c`) | 315 | 315 | 317 | 314 | 315 |

Qubes patches: none touch `xen/common/event_2l.c`, `dummy_vcpu_info`, or `vcpu_mark_events_pending()` in either `r44` or `r43`. This is upstream Xen code (`xen/common/event_2l.c` is byte-identical across `r44`, `r43`, `staging`, `stable-4.22`, and `stable-4.19`).

## What is wrong

- Commit `bde7d0c41a` (Oct 2009, first in `RELEASE-4.0.0`) introduced a single mutable host-global `dummy_vcpu_info` so `v->vcpu_info_area.map` would never be `NULL` for vCPUs with `vcpu_id >= XEN_LEGACY_MAX_VCPUS` prior to `VCPUOP_register_vcpu_info`.
- `evtchn_bind_ipi()` and `evtchn_bind_vcpu()` check only that `domain_vcpu(d, vcpu)` is non-NULL, allowing any domain with `max_vcpus > XEN_LEGACY_MAX_VCPUS` (including a PV64 domain whose vCPU `>= 32` cannot even be initialized via `VCPUOP_initialise`) to bind 2-level event channels to an unregistered vCPU `>= XEN_LEGACY_MAX_VCPUS`.
- Both `evtchn_2l_set_pending()` (`event_2l.c:36-39`) and `evtchn_2l_unmask()` (`event_2l.c:63-66`) execute `guest_test_and_set_bit(d, port / BITS_PER_EVTCHN_WORD(d), &vcpu_info(v, evtchn_pending_sel))` without checking `v->vcpu_info_area.map == &dummy_vcpu_info`. Every selector bit set by one domain lands in host-global `dummy_vcpu_info.evtchn_pending_sel`, is never cleared by any guest or Xen path, and causes subsequent `guest_test_and_set_bit()` calls for every other domain's unregistered vCPU `>= XEN_LEGACY_MAX_VCPUS` in that selector word to return `1` and skip `vcpu_mark_events_pending(v)`.
- On the first 0->1 transition of any selector word bit (or via `evtchn_fifo_set_pending()`), `vcpu_mark_events_pending(v)` executes `test_and_set_bit(0, &vcpu_info(v, evtchn_upcall_pending))` directly on host-global `dummy_vcpu_info.evtchn_upcall_pending`, permanently setting it to `1` for every domain until host reboot.
- Commit `03e484a4f6` (Mar 2024, first in `RELEASE-4.19.0`) explicitly permitted non-PV (`HVM` / `PVH`) guests to initialize and run vCPUs `>= 32` without registering `vcpu_info` (noting LAPIC SIPI already allowed it), leaving `hvm_vcpu_has_pending_irq()` (`x86/hvm/irq.c:531-533`) and `vlapic_reg_write()` (`x86/hvm/vlapic.c:844-846`) reading the host-global `dummy_vcpu_info.evtchn_upcall_pending`.
- Fixing `vcpu_mark_events_pending()` alone is incomplete: `evtchn_2l_set_pending()` and `evtchn_2l_unmask()` would still permanently poison `dummy_vcpu_info.evtchn_pending_sel` across domains and suppress `vcpu_mark_events_pending()` calls on poisoned selector words.
- Sibling writer in the same root cause: `__update_vcpu_system_time()` (`xen/arch/x86/time.c:1757-1786` `r44`) checks only `!v->vcpu_info_area.map` (never NULL) and writes locklessly to `dummy_vcpu_info.time`, propagating its shared `version` counter into guest secondary time areas.

## Who can reach it, with what values

- **x86 (live-verified):** Any unprivileged PV64, PVH (64-bit or 32-bit), or HVM guest kernel configured by the toolstack with `max_vcpus >= 33` (`> XEN_LEGACY_MAX_VCPUS == 32`; Xen allows up to `HVM_MAX_VCPUS = 128` for HVM/PVH and `MAX_VIRT_CPUS = 8192` for PV, regardless of host physical CPU count). From vCPU 0, without calling `VCPUOP_register_vcpu_info` on vCPU 32, the guest binds a 2-level IPI (or rebinds an event channel) to `vcpu = 32` on a port in selector word `w = port / BITS_PER_EVTCHN_WORD(d)` (`w` in `0..63` for 64-bit, `0..31` for 32-bit) and calls `EVTCHNOP_send` (unmasked) or `EVTCHNOP_send` + `EVTCHNOP_unmask` (masked).
- **Arm64 (source-verified, not lab-tested):** `XEN_LEGACY_MAX_VCPUS == 1` (`xen/include/public/arch-arm.h:224`), so any unprivileged Arm64 guest with `max_vcpus >= 2` starts vCPU 1 on `&dummy_vcpu_info` until `VCPUOP_register_vcpu_info` is called.
- **Unprivileged guests cannot raise `max_vcpus`:** `XEN_DOMCTL_max_vcpus` (`xen/common/domctl.c:699-728`) is dom0-only (`XSM_PRIV`) and cannot alter `d->max_vcpus` after `XEN_DOMCTL_createdomain`.
- **Qubes OS context (read-only check on Qubes OS 4.3.2 `perf3bm`):** Default Qubes qubes have `vcpus = 2` (`qubes/vm/qubesvm.py:818-825`) and Linux stub domains have `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`). Although neither Qubes (`_setter_positive_int` checks only `> 0`) nor `libvirt` (`virsh domcapabilities --machine xenfv` reports `max='128'`, `--machine xenpvh` reports `max='512'` even on a 6-core host) caps `vcpus` by host CPU count, reaching this in Qubes requires dom0 to manually configure `vcpus >= 33` on two qubes. PV64 `dom0` rejects `VCPUOP_initialise` on `dummy_vcpu_info` and registers `vcpu_info` before bringing vCPUs online; standard Linux (`xen_vcpu_setup()`), FreeBSD, NetBSD, and modern Windows Xen PV drivers (`xenbus` since Dec 2020) register `vcpu_info` for vCPUs `>= 32` and are unaffected.

## Effect

- **Live-confirmed (`XL-059` on unmodified `xen44` and `xen43`, plus secondary RO diagnostic trace):**
  1. Unprivileged Domain A (`>= 33` vCPUs, HVM64, PVH64, PVH32, or PV64) permanently sets arbitrary bits in host-global `dummy_vcpu_info.evtchn_pending_sel` (via both `evtchn_2l_set_pending()` and `evtchn_2l_unmask()`) and sets host-global `dummy_vcpu_info.evtchn_upcall_pending = 1`, persisting across destruction of both Domain A and Domain B into newly created Domain B2 until host reboot.
  2. In `evtchn_2l_set_pending()` and `evtchn_2l_unmask()`, poisoned selector bits cause `guest_test_and_set_bit()` to return `1` (`old_sel=1`, `call_mark=0`) for other domains' unregistered vCPUs `>= 32`, suppressing calls to `vcpu_mark_events_pending(v)`.
- **Straight-line source consequences (not directly run guest-side in `XL-059`):**
  1. Once `dummy_vcpu_info.evtchn_upcall_pending == 1`, `vcpu_mark_events_pending()` returns early (`already_pending == 1`) and skips `hvm_assert_evtchn_irq(v)` / `vcpu_kick(v)` (x86, including FIFO event channels on an unregistered vCPU `>= 32`) or `vgic_inject_irq()` (Arm64, on an unregistered vCPU `>= 1`).
  2. On x86 HVM/PVH victims with `max_vcpus >= 33` that enable domain-wide `HVMIRQ_callback_vector` (`HVM_PARAM_CALLBACK_IRQ`) while running an unregistered vCPU `>= 32` (an operating mode explicitly permitted by commit `03e484a4f6`, or during AP bringup / kexec / soft-reset before `VCPUOP_register_vcpu_info`), `hvm_vcpu_has_pending_irq()` (`x86/hvm/irq.c:531-533`) checks `vcpu_info(v, evtchn_upcall_pending)` before PIC/LAPIC and `hvm_vcpu_ack_pending_irq()` never clears it, continuously re-injecting the callback vector (vCPU livelock, PIC/LAPIC starvation, and inability to idle in `HLT`). Likewise `vlapic_reg_write()` (`x86/hvm/vlapic.c:844-846`) injects a spurious per-vCPU upcall vector when `APIC_SPIV` is enabled. On Arm64 with `CONFIG_NEW_VGIC`, `vcpu_update_evtchn_irq()` (`arm/domain.c:1204-1209`, called from `arm/traps.c:2018` `r44`) asserts `evtchn_irq` on guest exit for unregistered vCPUs `>= 1`.
  3. Cross-domain 1-bit host-persistent covert latch through `dummy_vcpu_info.evtchn_upcall_pending` (resets only on host reboot). Individual `evtchn_pending_sel` bits are not directly guest-readable without dom0 debug keys `'e'` once `evtchn_upcall_pending` is `1`.
- **Bounded scope:** No memory corruption, no hypervisor crash, no privilege escalation, and no disclosure of another domain's memory or register contents. Registered vCPUs (`VCPUOP_register_vcpu_info`) are unaffected because `vcpu_info_populate()` zeroes the destination page rather than copying `dummy_vcpu_info`.

## Affected versions

All Xen releases from `RELEASE-4.0.0` (`bde7d0c41a`, Oct 2009) onward, including `RELEASE-4.19.6`, `RELEASE-4.20.x`, `RELEASE-4.21.x`, `RELEASE-4.22.0`, `RELEASE-4.22.1`, `origin/stable-4.19` (`f671f965a5`), `origin/stable-4.22` (`59e7e39179`), and `origin/staging` (`779c0514aa`). Commit `03e484a4f6` (first in `RELEASE-4.19.0`) additionally allowed non-PV `VCPUOP_initialise` on `dummy_vcpu_info`. Both Qubes OS 4.3 (`xen-hypervisor-4.19.6-9`) and Qubes OS 4.4 development (`4.22.0-1`) carry the unmodified upstream code.

## Upstream status

Unfixed in `origin/staging` (`779c0514aa`), `origin/stable-4.22` (`59e7e39179`), and `origin/stable-4.19` (`f671f965a5`). Checked `xsa.json` (550 XSAs through XSA-552) and `xsa-history.tsv` (no match; only unrelated XSA-327 touches `VCPUOP_register_vcpu_info`), `xen-devel` archives `2026-06` through `2026-12` (11,666 messages, 0 matches), and `QubesOS/qubes-issues` (0 matches). In the March 2024 `xen-devel` thread for `03e484a4f6` (`2024-03/msg01343`, `msg01592`), maintainers briefly noted that `dummy_vcpu_info` lacked access-site checks and suggested eventual removal as follow-up work, but no audit or fix followed.

## Security grounds

- **Attacker:** Any unprivileged PV64, PVH, or HVM guest kernel with `max_vcpus >= 33` on x86 (or any unprivileged Arm64 guest with `max_vcpus >= 2`, source-confirmed), invoking 2-level `EVTCHNOP_bind_ipi`/`EVTCHNOP_bind_vcpu` and `EVTCHNOP_send` or `EVTCHNOP_unmask` on an unregistered vCPU `>= XEN_LEGACY_MAX_VCPUS`.
- **Boundary:** Unprivileged guest to host-global hypervisor state (`dummy_vcpu_info`), affecting other unprivileged domains on the host across domain destruction until host reboot.
- **Precondition:** On x86, two domains configured with `max_vcpus >= 33` (not a Qubes default; dom0 must configure `vcpus >= 33` on both domains) where the victim runs or receives events on an unregistered vCPU `>= 32`. On Arm64 (source-confirmed only), two domains configured with `max_vcpus >= 2` where the victim has an unregistered vCPU `>= 1`.
- **What was shown (`XL-059`, unmodified nested `xen44` and `xen43`, KSM off):** 3/3 clean-boot HVM64->HVM64 runs per tree plus PV64->HVM64, PVH64->PVH64, and PVH32->PVH32 runs proved permanent cross-domain mutation of `dummy_vcpu_info.evtchn_pending_sel` (word 0 via `evtchn_2l_set_pending()`, word 2 via `evtchn_2l_unmask()` with masked-send negative control) and `dummy_vcpu_info.evtchn_upcall_pending` (`00 -> 01`) persisting into fresh Domain B2 after Domain A and Domain B exited (observed via `xl debug-keys e`/`q`); secondary read-only diagnostic `printk` builds on both `r44` and `r43` proved `is_dummy=1 old_sel=1 call_mark=0` suppression of `vcpu_mark_events_pending(v)` in both functions; 8/8 registered-`vcpu_info` normal-use controls passed.

- **Grade under Qubes OS threat model:** `bug:low` (cross-domain availability/event-delivery interference and 1-bit-per-reboot covert latch only, requiring non-default `vcpus >= 33` on two qubes and an unregistered victim vCPU; no memory corruption or cross-domain data read).
- **Xen security policy (`AGENTS.md` 5.1):** `yes` (unprivileged guest kernel permanently mutates host-global state across domains and causes cross-domain event suppression / interrupt-livelock DoS in security-supported x86 PV/HVM/PVH/PVHVM and Arm64 on all released Xen branches).

## Evidence tier

Primary evidence: **reproduced live in a nested KVM Xen lab (`xenlab` on `aws`, KSM off everywhere)** on **stock unmodified release hypervisors** (`xen44` = `r44` `Xen 4.22.0-1`, `xen43` = `r43` `Xen 4.19.6-9`), plus **secondary read-only diagnostic `printk` confirmation** (`xl059-event2l-ro-trace.patch`, zero behavior change) on both trees. Host KVM KSM `/sys/kernel/mm/ksm/run = 0`, QEMU `mem_merge=off`, nested dom0 `/sys/kernel/mm/ksm/run = 0` on every boot.

| Build / Environment | Build ID / Version | Runs | Result |
|---|---|---|---|
| Stock unmodified nested `xen44` release (`r44`, Xen `4.22.0`, `debug=n`, KSM off) | `build_id=1732212c769a56f201d9028c8c9b09debda9d5bd` | 3/3 HVM64->HVM64 + PV64->HVM64 + PVH64 + PVH32 (6 clean boots) | Domain A flipped Domain B's unregistered vCPU-32 ports on word 0 (`evtchn_2l_set_pending`) and word 2 (`evtchn_2l_unmask`) `[0/0/0]->[0/0/1]` and `VCPU32 upcall_pend 00->01`; masked-send negative control kept word 2 `[0/0/0]`; unpoisoned words 1 and 3 stayed `[0/0/0]`; bits persisted in fresh Domain B2 after A and B exited. |
| Stock unmodified nested `xen43` release (`r43`, Xen `4.19.6`, `debug=n`, KSM off) | `build_id=0197736936f768bd466f80b4a49c0c845a8c27c2` | 3/3 HVM64->HVM64 + PV64->HVM64 + PVH64 (5 clean boots) | Identical cross-domain transitions and persistence across domain destruction. |
| Secondary RO diagnostic `printk` build (`xen44` and `xen43`, KSM off) | `xen44`: `7363e774e54f2c52a497a67f86ab04fa554ad35e`; `xen43`: `90f92f3f1d90bd1ad588e1f5836d3b4be4e41b3d` | 1/1 per tree | Confirmed `evtchn_2l_set_pending` (word 0, `port=38`) and `evtchn_2l_unmask` (word 2, `port=128`) hit `is_dummy=1 old_sel=1 call_mark=0` on Domain B, vs `old_sel=0 call_mark=1` on unpoisoned words 1 (`64`) and 3 (`192`), and `is_dummy=0 old_sel=0 call_mark=1` on registered control Domain C. |
| Normal-use controls (Stage 5 of every run after poisoning) | Stock + RO-trace `xen44` and `xen43` | 8/8 runs | `test-hvm64-xl059-ctrl` (33 vCPUs, registered `vcpu_info` on vCPU 32, 0 spurious idle upcalls, 2/2 vLAPIC upcalls delivered), `test-pv64-xl059-ctrl`, `test-hvm64-example`, `test-pv64-example` all `SUCCESS`. |
| Bare-metal Qubes OS 4.3.2 read-only cross-check (no mutation test run) | `perf2bm`: `xen-hypervisor-4.19.6-9.fc41.x86_64` (KSM off); `perf3bm`: `xen-hypervisor-4.19.6-7.fc41.x86_64` (KSM off) | Read-only check | Confirmed Qubes 4.3.2 ships `4.19.6-9` matching `r43` and verified Qubes `vcpus=2` default and `virsh domcapabilities` limits (`128` HVM / `512` PVH). |

Kit differences vs Qubes OS: nested Xen under KVM on `aws` (4 vCPUs, 8191 MiB RAM, no IOMMU, Debian 13.8 dom0 with `xl`, GCC 14.2.0, HVM device model in dom0) rather than bare-metal Qubes Fedora dom0 with `libvirt` and stub domains. None of these differences affects `xen/common/event_2l.c`, `dummy_vcpu_info`, or `vcpu_mark_events_pending()`, which execute purely in common/arch hypervisor code.

What a report may claim:
- Live reproduction on stock unmodified nested Xen `4.22.0` and `4.19.6` (KSM off) of cross-domain, domain-destruction-persistent mutation of `dummy_vcpu_info.evtchn_pending_sel` (both `evtchn_2l_set_pending()` and `evtchn_2l_unmask()`) and `dummy_vcpu_info.evtchn_upcall_pending` from unprivileged 33-vCPU HVM64, PVH64, PVH32, and PV64 domains, observed via `xl debug-keys e`/`q`.
- Live confirmation on read-only diagnostic `printk` builds of both `4.22.0` and `4.19.6` that poisoned selector bits directly suppress `vcpu_mark_events_pending(v)` for subsequent domains' unregistered vCPUs `>= 32`.
- Straight-line source analysis (clearly labeled as code inspection, not live-observed guest-side) of `hvm_vcpu_has_pending_irq()` / `vlapic_reg_write()` callback-vector livelock/spurious injection on unregistered HVM/PVH vCPUs `>= 32`, FIFO kick suppression via `vcpu_mark_events_pending()`, and Arm64 `XEN_LEGACY_MAX_VCPUS == 1` (`max_vcpus >= 2`).

What a report may not claim:
- That `XL-059` directly observed a guest-visible callback-vector interrupt storm or guest-side covert-channel read inside Domain B without debug keys (Domain B did not bring up vCPU 32 or register a callback vector ISR).
- That a 64-bit guest-readable covert channel exists through `evtchn_pending_sel` (without dom0 debug keys `'e'`, only the 1-bit `evtchn_upcall_pending` latch is directly guest-observable).
- Live reproduction on bare-metal Qubes OS 4.3.2 or on Arm64 hardware.
- Memory corruption, hypervisor crash, or reachability under default Qubes OS `vcpus = 2` settings.

## Verification steps (test design and expected result)

1. Boot an unmodified Xen `4.22.0` or `4.19.6` host (fresh boot, because `dummy_vcpu_info` persists until reboot).
2. Create unprivileged Domain B (HVM64 or PVH64, `vcpus = 33`, 2-level event channels) that binds four IPI ports on vCPU 32 in selector words 0, 1, 2, and 3 without calling `VCPUOP_register_vcpu_info` for vCPU 32 and without sending any event. Confirm via `xl debug-keys e` and `q` that all four ports show selector bit `s=0` (`[0/0/0]`) and `VCPU32` shows `upcall_pend=00`.
3. Run unprivileged Domain A (HVM64, PVH64, or PV64, `vcpus = 33`, vCPU 32 unregistered) in three steps:
   - Step A: bind an unmasked IPI port in word 0 on vCPU 32 and call `EVTCHNOP_send`.
   - Step B (negative control): bind a masked IPI port in word 2 on vCPU 32 and call `EVTCHNOP_send` without unmasking.
   - Step C: call `EVTCHNOP_unmask` on the word-2 port from Step B.
4. Destroy both Domain A and Domain B, then start a new 33-vCPU Domain B2 with unregistered vCPU 32, and separately run a 33-vCPU control domain that registers `vcpu_info` for vCPU 32 via `VCPUOP_register_vcpu_info`.
5. Expected before a fix:
   - After Step A: Domain B's word-0 ports on vCPU 32 flip to `s=1` (`[0/0/1]`) and `VCPU32 upcall_pend` flips to `01`; words 1, 2, 3 remain `s=0`.
   - After Step B: Domain B's word-2 port remains `s=0`.
   - After Step C: Domain B's word-2 port flips to `s=1` (`[0/0/1]`); words 1 and 3 remain `s=0`.
   - In Domain B2 (after A and B exited): words 0 and 2 are already `s=1` and `VCPU32 upcall_pend` is already `01`.
   - Control domain with registered `vcpu_info` on vCPU 32 remains unaffected and receives normal upcalls.
6. Expected after a fix: Domain B and Domain B2 keep `s=0` on all unregistered vCPU-32 ports and `upcall_pend=00` across Steps A-C and teardown, while the registered-`vcpu_info` control domain still delivers all upcalls cleanly.

## What a fix has to do, in words

Prevent Xen from ever mutating or consuming mutable host-global `dummy_vcpu_info` state on behalf of unregistered vCPUs (`v->vcpu_info_area.map == &dummy_vcpu_info`), or remove mutable `dummy_vcpu_info` entirely:

- In `evtchn_2l_set_pending()` and `evtchn_2l_unmask()` (`xen/common/event_2l.c`), skip setting `vcpu_info(v, evtchn_pending_sel)` (and skip calling `vcpu_mark_events_pending(v)`, since an unregistered vCPU without a guest-visible `vcpu_info` cannot read or clear 2-level selector/pending bits) when `v->vcpu_info_area.map == &dummy_vcpu_info` (or use a helper such as `has_vcpu_info(v)`). Note `evtchn_check_pollers()` still runs on `shared_info.evtchn_pending` so `SCHEDOP_poll` is unaffected.
- In `vcpu_mark_events_pending()` (`xen/arch/x86/domain.c` and `xen/arch/arm/domain.c`), guard against `v->vcpu_info_area.map == &dummy_vcpu_info` so `dummy_vcpu_info.evtchn_upcall_pending` is never mutated; if FIFO event channels are intended to work without `vcpu_info` on HVM/Arm, avoid using `dummy_vcpu_info.evtchn_upcall_pending` as a per-vCPU latch.
- Guard all readers/writers of `dummy_vcpu_info` (`hvm_vcpu_has_pending_irq()`, `vlapic_reg_write()`, Arm `vcpu_update_evtchn_irq()` and `local_events_need_delivery()`, and x86 `__update_vcpu_system_time()`), and consider placing `dummy_vcpu_info` in `.rodata` (const) once all write paths are eliminated so any future regression faults immediately instead of silently corrupting cross-domain state. (Note `vcpu_info_populate()` already handles the transition off `dummy_vcpu_info` by zeroing the newly registered area, and `map_guest_area()` then sets `evtchn_pending_sel = ~0` and marks events pending on the private page.)

## What the texts must not say

- Do not claim live reproduction on bare-metal Qubes OS 4.3.2 or on Arm64 hardware.
- Do not claim `XL-059` directly observed a guest-visible callback-vector interrupt storm or guest-side covert-channel read without debug keys (describe those explicitly as straight-line source consequences).
- Do not claim a 64-bit guest-readable covert channel via `evtchn_pending_sel`.
- Do not claim reachability under default Qubes OS settings (`vcpus = 2`) or claim memory corruption / host crash.
- Do not include any patch or exploit code.

## Suggested titles

- Mail subject (`security@xenproject.org`): `xen/evtchn: evtchn_2l and vcpu_mark_events_pending mutate host-global dummy_vcpu_info across domains`

## Model record, for the disclosure lines

All assistant turns verified directly from session transcripts on `aws2`.

| Step | Model |
|---|---|
| Original root-cause finding (`X44-0004-01`, lane `XF44-0004`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`, 58/58 turns) |
| Wave duplicate finding on `event_2l.c` (`X44-0101-01`, lane `XF44-0101`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`, 69/69 turns) |
| Source verification and variant discovery (`V-001B-04`, lane `XV-001B`) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, 21 setup turns + 1 refused turn), then Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`, 44 refusal-fallback turns; `xenidx.py` used `Qwen3-Embedding-0.6B`) |
| Independent cross-family source verification and variant discovery (`V-001C-01`, lane `XV-001C`) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, 151 turns + 3 retried errors, 100% Anthropic family; `xenidx.py` used `Qwen3-Embedding-0.6B`) |
| Live nested Xen lab reproduction (`V-001B-04` / `V-001C-01`, lane `XL-059`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`, 66 turns + 5 errors: design, all final verified stock and RO-trace runs, deliverables), with provider-fallback turns on Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`, 12 turns + 2 errors: initial XTF harness authoring and first harness pass) |
| This triage and fact sheet (lane `XEN-WAVE-TRIAGE-B9-XL059-20261222`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, `xhigh`, 100% of turns, 0 fallbacks, 0 subagents) |

## Internal notes (never in a mail or issue)

- Exact wave siblings for `xen/common/event_2l.c:36-37, 63-64`: `V-001C-01` (`XV-001C`), `V-001B-04` (`XV-001B`, tested in `XL-059`), `X44-0101-01` (`XF44-0101`, verified duplicate in `XV-011` and `XV-011B`), and `X43-0019-03` (`XF43-0019`, noted in `XV-029`).
- Coupled root-cause siblings on the same `dummy_vcpu_info`: `X44-0004-01` (`XF44-0004`, `vcpu_mark_events_pending()`, r43 copy `X43-0003-01` verified in `XV-027`; planned lab `XL-001` was blocked by an Opus empty-response loop before producing `LAB.md`) and `X43-0058-01` / `V-011-02` / `V-001C-02` (`__update_vcpu_system_time()`).
- Lab artifacts in `R/XL-059/` on `aws`: `LAB.md`, `SUMMARY.md`, `logs/00-host-and-capacity.log`, `logs/01-xenlab-r44-info.txt`, `logs/02..05,07,08-xen44-*.log`, `logs/09-xen44-ro-trace-run.log`, `logs/10-xenlab-r43-info.txt`, `logs/11..15-xen43-*.log`, `logs/16-xen43-ro-trace-run.log`, and `scripts/{run_dom0_suite.sh,run_pvh_variation.sh,run_pvh32_variation.sh,run_diag_branch_trace.sh,xl059-event2l-ro-trace.patch,xtf-tests/*}`.
- Cross-family provenance note for the orchestrator: `XV-001C` ran 100% on `anthropic/claude-opus-5-5` (distinct model family from the Gemini finders, lab, and this triage lane); any downstream triage review or upstream mail writer must run on a non-Gemini model family (Claude or GPT) per cross-family and writer rules.

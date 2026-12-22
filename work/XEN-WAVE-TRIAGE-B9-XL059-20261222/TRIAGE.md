# XEN-WAVE-TRIAGE-B9-XL059-20261222: Triage Reasoning and Duplicate Checks

Read-only skeptical triage and priority review of finding `V-001C-01` (also identified as `V-001B-04` in `XV-001B` and `XL-059`; `xen/common/event_2l.c:36-37, 63-64`).

## Scope and methodology

1. Read `R/XV-001C/VARIANTS.md`, `R/XV-001C/VERIFY.md`, `R/XV-001B/VARIANTS.md`, `R/XV-001B/VERIFY.md`, `R/XF44-0004/FINDINGS.md`, `R/XF44-0101/FINDINGS.md`, `R/XL-059/{LAB.md,SUMMARY.md,STATUS}`, `R/XL-059/scripts/*`, and the raw logs in `R/XL-059/logs/*` on `aws`.
2. Read the exact hypervisor code in local read-only trees `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches) and `/srv/lanes/xenwave/trees/r43` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches), plus a fresh partial clone of upstream `https://xenbits.xen.org/git-http/xen.git` in this lane's scratch directory at:
   - `origin/staging`: `779c0514aa` (2026-12-21)
   - `origin/stable-4.22`: `59e7e39179` (2026-12-15)
   - `origin/stable-4.19`: `f671f965a5` (2026-12-15)
3. Checked `origin/staging:AGENTS.md` (section 5 / 5.1) and `r44/SUPPORT.md`.
4. Performed read-only verification of Qubes OS 4.3.2 guest vCPU configuration and `libvirt` limits on bare-metal `perf3bm` (`qubes-core-dom0-4.3.53-1.fc41`, `qubes-manager-4.3.25-1.fc41`, `libvirt-daemon-driver-libxl-10.5.0-3.fc41`; no `/root/e2e/LOCK` taken, zero state modified).
5. Verified session transcripts directly on `aws2` (`/srv/lanes/{XF44-0004,XF44-0101,XV-001B,XV-001C,XL-059,XEN-WAVE-TRIAGE-B9-XL059-20261222}/out.jsonl`) for a self-contained model record.

---

## Lead: `V-001C-01` (`V-001B-04`, `xen/common/event_2l.c:37,64`)

### 1. Code check and verdict: `agree`

The defect is present exactly as described in `r44`, `r43`, `origin/staging` (`779c0514aa`), `origin/stable-4.22` (`59e7e39179`), and `origin/stable-4.19` (`f671f965a5`), with zero Qubes patches touching `xen/common/event_2l.c` or `dummy_vcpu_info` (`upstream code`):

- `xen/common/domain.c:137` (`r44`, `staging`, `stable-4.22`; line `82` in `r43`, `stable-4.19`) declares a single mutable host-global `.bss` variable `vcpu_info_t dummy_vcpu_info;` (introduced in `bde7d0c41a`, Oct 2009, first in `RELEASE-4.0.0`).
- `vcpu_info_reset()` (`xen/common/domain.c:314-322` `r44`/`staging`/`stable-4.22`; `:126-134` `r43`/`stable-4.19`) initializes `v->vcpu_info_area.map = &dummy_vcpu_info` whenever `v->vcpu_id >= XEN_LEGACY_MAX_VCPUS` (`32` on x86, `xen/include/public/arch-x86/xen.h:98` `r44`/`:100` `r43`; `1` on Arm, `xen/include/public/arch-arm.h:224`). It is called at `vcpu_create()` (`r44:498`, `r43:263`) and `unmap_guest_area()` (`r44:1977`, `r43:1675`, including `domain_soft_reset()`).
- `evtchn_bind_ipi()` (`xen/common/event_channel.c:561-596` `r44`, `:532-567` `r43`, `:609-644` `staging`) and `evtchn_bind_vcpu()` (`r44:1190-1248`, `r43:1113-1171`, `staging:1241-1299`) validate only `domain_vcpu(d, vcpu) != NULL` and do not check whether `v->vcpu_info_area.map == &dummy_vcpu_info` or whether `v` is initialized. Thus any unprivileged PV64, PVH, or HVM guest with `max_vcpus > XEN_LEGACY_MAX_VCPUS` can bind a 2-level event channel to vCPU `>= XEN_LEGACY_MAX_VCPUS` and invoke `EVTCHNOP_send` or masked-send + `EVTCHNOP_unmask` from vCPU 0.
- `evtchn_2l_set_pending()` (`xen/common/event_2l.c:19-43`, lines `35-40`, byte-identical across all 5 trees) and `evtchn_2l_unmask()` (`xen/common/event_2l.c:51-68`, lines `61-67`, byte-identical across all 5 trees) both execute `guest_test_and_set_bit(d, port / BITS_PER_EVTCHN_WORD(d), &vcpu_info(v, evtchn_pending_sel))` directly on host-global `dummy_vcpu_info.evtchn_pending_sel` without checking `v->vcpu_info_area.map != &dummy_vcpu_info`.
- On the 0->1 transition of any selector word bit, both functions invoke `vcpu_mark_events_pending(v)` (`xen/arch/x86/domain.c:2644-2656` `r44`, `:2578-2590` `r43`, `:2699-2711` `staging`; `xen/arch/arm/domain.c:1193-1202` `r44`, `:1155-1164` `r43`, `:1191-1200` `staging`), which executes `test_and_set_bit(0, &vcpu_info(v, evtchn_upcall_pending))` directly on host-global `dummy_vcpu_info.evtchn_upcall_pending` (coupled sibling `X44-0004-01` / `X43-0003-01`).
- No guest maps `dummy_vcpu_info`, and nothing in Xen clears `dummy_vcpu_info.evtchn_pending_sel` or `dummy_vcpu_info.evtchn_upcall_pending`. Both mutations persist across domain destruction until host reboot.
- Coupling with `X44-0004-01`: `V-001C-01` (`event_2l.c`) and `X44-0004-01` (`vcpu_mark_events_pending()`) are two halves of one shared-`dummy_vcpu_info` defect. Fixing only `vcpu_mark_events_pending()` would still leave `evtchn_2l_set_pending()` and `evtchn_2l_unmask()` permanently poisoning bits of `dummy_vcpu_info.evtchn_pending_sel` and suppressing `vcpu_mark_events_pending(v)` for subsequent domains' unregistered vCPUs `>= XEN_LEGACY_MAX_VCPUS` in poisoned selector words. Conversely, `event_2l.c` is the default entry path that triggers `vcpu_mark_events_pending()` (and `XL-059` simultaneously observed both `evtchn_pending_sel` and `evtchn_upcall_pending` flipping across domains). One unified upstream report should cover `event_2l.c`, `vcpu_mark_events_pending()` (x86 and Arm), and the coupled readers/writers (`hvm_vcpu_has_pending_irq()`, `vlapic_reg_write()`, `vcpu_update_evtchn_irq()`, and `__update_vcpu_system_time()`).

#### Reconciling the `XV-001B` vs `XV-001C` verifier split

- `XV-001B` (Gemini 4 Neon fallback) rated `V-001B-04` and `X44-0004-01` `needs-lab`.
- `XV-001C` (Claude Opus 5.5) rated `V-001C-01` and `X44-0004-01` `code-note`, reasoning that (a) Qubes defaults have 2 vCPUs and (b) an unregistered vCPU `>= 32` "cannot see its own pending state anyway... and its own events set the same bit, so it already gets spurious or missed upcalls without any other domain."
- **Partial disagreement with `XV-001C` on (b):** Point (b) is technically false for a normal HVM guest that uses domain-wide `HVM_PARAM_CALLBACK_IRQ` (`HVMIRQ_callback_vector`, set once on vCPU 0) and runs vCPUs `>= 32` without registering `vcpu_info` (which Xen commit `03e484a4f6`, Mar 2024, explicitly describes as normal HVM operation: *"Note an HVM vCPU can operate normally without making use of vcpu_info, and in fact does so when brought up via the local APIC"*). A guest that only binds Xen event channels to vCPUs `0..31` never writes `dummy_vcpu_info` itself and runs cleanly on a fresh host; only *another* domain poisoning `dummy_vcpu_info` flips `dummy_vcpu_info.evtchn_upcall_pending = 1`, which then causes `hvm_vcpu_has_pending_irq()` (`xen/arch/x86/hvm/irq.c:531-533`) to livelock the victim's unregistered vCPU `>= 32` with infinite spurious callback-vector interrupts (and starves PIC/LAPIC and `HLT`). Likewise, a guest using FIFO event channels (`EVTCHNOP_init_control`) on an unregistered vCPU `>= 32` never touches `evtchn_pending_sel`, yet loses `hvm_assert_evtchn_irq()` kicks once another domain sets `dummy_vcpu_info.evtchn_upcall_pending = 1`. Moreover, on **Arm64** (`XEN_LEGACY_MAX_VCPUS == 1`), every 2-vCPU guest starts vCPU 1 on `dummy_vcpu_info` without needing `> 32` vCPUs.
- **Agreement with `XV-001C` on Qubes OS severity:** Under the Qubes OS threat model specifically, Qubes defaults (`vcpus = 2`, stubdoms `1`), the lack of memory corruption or cross-domain data disclosure, and the fact that registered Linux/Qubes guests are unaffected (`XL-059` controls passed 8/8) keep this `bug:low` for Qubes OS.

### 2. Duplicate searches performed

| Source | Query / Scope | Result |
|---|---|---|
| `/srv/lanes/xenwave/xsa-history.tsv` | `event_2l.c`, `common/domain.c`, `event_channel.c` | No match (only XSA-221/295/342/343 on `event_2l.c`, none on `dummy_vcpu_info`). |
| `https://xenbits.xen.org/xsa/xsa.json` | All 550 XSAs through XSA-552; keywords `dummy_vcpu_info`, `evtchn_pending_sel`, `event_2l`, `vcpu_mark_events_pending`, `legacy_max_vcpus`, `vcpu_info` | No match (only XSA-327: `Missing alignment check in VCPUOP_register_vcpu_info`). |
| Upstream `xen.git` (`origin/staging` `779c0514aa`, `origin/stable-4.22` `59e7e39179`, `origin/stable-4.19` `f671f965a5`) | `git log` on `xen/common/event_2l.c` and `-S dummy_vcpu_info`; `diff` against `r44` and `r43` | Unfixed; `event_2l.c` byte-identical across all 5 trees (last commit `fcbae94ea4`, Feb 2022); `dummy_vcpu_info` unchanged since `03e484a4f6` (Mar 2024). |
| `lists.xenproject.org/archives/html/xen-devel/` | Monthly indexes `2026-06` through `2026-12` (11,666 messages) + web search across all years for `dummy_vcpu_info`, `evtchn_2l_set_pending`, `evtchn_pending_sel`, `vcpu_mark_events_pending` | 0 matches in 2026-06..2026-12. Historical March 2024 thread (`2024-03/msg01272`, `msg01343`, `msg01592`) on `03e484a4f6` noted in passing that `dummy_vcpu_info` lacks checks at access sites and speculated about future removal, but no bug report, security audit, or patch was ever posted. |
| `QubesOS/qubes-issues` (open and closed) | GitHub API search + web search for `dummy_vcpu_info`, `event_2l`, `evtchn_pending_sel`, `vcpu_mark_events_pending` | 0 matches (`total_count=0` on all 4 API queries; web search returned only unrelated issues). |
| `/srv/qubes-lab/tracker/` (`advisories/`, `proofs/`, `work/`, `docs/submissions.md`, `ops/completion-2026-12-12/ACTIONS.md`), `R/JUDGE-QUEUE/`, `R/XEN-RECHECK-20261221/`, `R/XEN-WAVE-TRIAGE-B1..B8` | `grep` for `dummy_vcpu_info`, `event_2l`, `evtchn_pending_sel`, `vcpu_mark_events_pending`, `X44-0004`, `V-001C-01`, `V-001B-04`, `X44-0101` | 0 prior submissions, 0 advisories, 0 `JUDGE-QUEUE` items, 0 prior triage batch rows. Only internal wave cross-references: `V-001B-04` (same finding tested in `XL-059`), `X44-0101-01` (`XF44-0101`), `X43-0019-03` (`XF43-0019`), coupled sibling `X44-0004-01` (`XF44-0004`) / `X43-0003-01` (`XF43-0003`), and time-writer sibling `X43-0058-01` / `V-011-02` / `V-001C-02`. |

Result: **`none`** (new externally; wave siblings cross-referenced).

### 3. Qubes OS `maxvcpus` and host CPU count analysis

Checked read-only on bare-metal Qubes OS 4.3.2 (`perf3bm`, `nr_cpus=6`, `max_cpu_id=11`):

- **Default `vcpus`:** `qubes/vm/qubesvm.py:818-825` defines `vcpus` with `default=_default_with_template("vcpus", 2)`. Linux device-model stub domains are hardcoded to `dm_config->b_info.max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`).
- **Does Qubes or host CPU count gate `vcpus >= 33`?** **No.**
  - `qubes/vm/qubesvm.py:101-109` (`_setter_positive_int`) enforces only `value > 0` with no upper cap and no check against `host.no_cpus`.
  - `/usr/share/qubes/templates/libvirt/xen.xml:20` emits `<vcpu placement="static">{{ vm.vcpus }}</vcpu>`.
  - `qubesmanager/settings.py:1027` sets only `self.vcpus.setMinimum(1)` (Qt `QSpinBox` default maximum is `99`).
  - `virsh domcapabilities` on the 6-core `perf3bm` reports `<vcpu max='128'/>` for `xenfv` (HVM) and `<vcpu max='512'/>` for `xenpvh` and `xenpv`; Xen's `arch_sanitise_domain_config()` (`xen/arch/x86/domain.c:608-615`) enforces `HVM_MAX_VCPUS = 128` for all HVM/PVH domains and `MAX_VIRT_CPUS = 8192` for PV domains, independent of host `nr_cpu_ids`. (`XL-059` itself ran 33-vCPU HVM64, PVH64, PVH32, and PV64 domains on a 4-vCPU nested `xenlab`.)
- **What DOES gate reachability in Qubes OS:**
  1. **Unprivileged qubes cannot set or raise `max_vcpus`:** `XEN_DOMCTL_max_vcpus` (`xen/common/domctl.c:699-728`) requires `XSM_PRIV` (dom0), forbids `d == current->domain`, and refuses `max != d->max_vcpus` (`max_vcpus` is fixed at `XEN_DOMCTL_createdomain`). Only dom0 can configure `vcpus >= 33` via `qvm-prefs` or Qubes Settings.
  2. **Both domains must have `vcpus >= 33`:** Under Qubes defaults (`vcpus = 2`), no domain uses `dummy_vcpu_info`. Reaching cross-domain interference requires dom0 to explicitly assign `>= 33` vCPUs to both an attacker qube and a victim HVM/PVH qube (realistically only on >32-core workstations/servers).
  3. **PV64 `dom0` is unaffected:** Qubes `dom0` is PV64 by default; `common_vcpu_op(VCPUOP_initialise)` rejects `is_pv_domain(d) && v->vcpu_info_area.map == &dummy_vcpu_info` (`xen/common/domain.c:2160` `r44`, `:1858` `r43`), so PV64 dom0 registers per-vCPU `vcpu_info` before bringing vCPUs `>= 32` online, and `vcpu_info_populate()` (`r44:2120-2126`) zeroes newly registered areas rather than copying `dummy_vcpu_info`.
  4. **Standard registered Linux/Qubes guests are unaffected:** Standard Linux (`xen_vcpu_setup()`), FreeBSD, NetBSD, and modern Windows Xen PV drivers (`xenbus` since Dec 2020) call `VCPUOP_register_vcpu_info` for vCPUs `>= 32`, isolating them from `dummy_vcpu_info` (confirmed 8/8 by `XL-059`'s `test-hvm64-xl059-ctrl` and `test-pv64-xl059-ctrl`).

### 4. Security grounds, Qubes grade, and Xen security policy

- **Attacker:** Any unprivileged PV64, PVH, or HVM guest kernel configured with `max_vcpus >= 33` on x86 (or any unprivileged guest with `max_vcpus >= 2` on Arm64, source-confirmed), invoking `EVTCHNOP_bind_ipi`/`EVTCHNOP_bind_vcpu` and `EVTCHNOP_send` or `EVTCHNOP_unmask` on an unregistered vCPU `>= XEN_LEGACY_MAX_VCPUS`.
- **Boundary crossed:** Unprivileged guest to host-global hypervisor state (`dummy_vcpu_info.evtchn_pending_sel` and `dummy_vcpu_info.evtchn_upcall_pending`), affecting every other domain on the host with an unregistered vCPU `>= XEN_LEGACY_MAX_VCPUS` and persisting across domain destruction until host reboot.
- **Precondition:** On x86, two domains configured with `max_vcpus >= 33` (not a Qubes default; requires explicit dom0 `vcpus >= 33` configuration on both domains) where the victim runs or routes events to an unregistered vCPU `>= 32` (for example, an HVM/PVH guest using domain-wide `HVMIRQ_callback_vector` without registering `vcpu_info` on APs `>= 32`, or during AP bringup / kexec / soft-reset before registration). On Arm64 (source-confirmed only), `XEN_LEGACY_MAX_VCPUS == 1`, so any 2-vCPU guest has vCPU 1 on `dummy_vcpu_info` until registration.
- **Effect:** Permanent cross-domain hypervisor state mutation (`evtchn_pending_sel` and `evtchn_upcall_pending`), cross-domain suppression of `vcpu_mark_events_pending()` notifications on unregistered vCPUs `>= XEN_LEGACY_MAX_VCPUS` (live-confirmed in `XL-059`), and from straight-line source (not directly observed guest-side in `XL-059`) permanent spurious `HVMIRQ_callback_vector` interrupt livelock / PIC+LAPIC starvation / `HLT` spin on x86 HVM/PVH victims (or `vcpu_update_evtchn_irq()` spurious IRQ assertion on Arm64 `CONFIG_NEW_VGIC`) plus a 1-bit once-per-host-reboot cross-domain covert latch through `dummy_vcpu_info.evtchn_upcall_pending`. No memory corruption, no hypervisor crash, and no disclosure of another domain's memory or register contents.

#### Qubes OS threat model grade: `bug:low` (no `qubes-issue`)

- Under the Qubes OS threat model, `sec` is reserved for an isolation break exposing data across domains, memory corruption reachable from a guest/stub domain, or privilege escalation.
- Here there is **no memory corruption** and **no read of another qube's or dom0's memory/registers**. The cross-domain effects are (a) event-delivery / interrupt-livelock denial of service on a victim's unregistered vCPU `>= 32` (denial of service is `bug`, not `sec`, in Qubes — consistent with `V-016-02` in B4 where cross-domain device DoS was graded `bug:low`), and (b) a 1-bit-per-reboot covert latch between cooperating `>= 33`-vCPU qubes (covert channels between cooperating qubes are outside the Qubes security boundary).
- Furthermore, Qubes defaults (`vcpus = 2`, stubdoms `1`), dom0-only `max_vcpus`, and normal `VCPUOP_register_vcpu_info` registration in Qubes Linux guests make this an extreme edge case on Qubes OS -> **`bug:low`**.
- Per the user's settled 21 Dec rule (`QubesOS/qubes-issues` tickets are ONLY for `sec:*` items under the Qubes OS threat model, never `[bug:*]`), **do NOT file a `QubesOS/qubes-issues` ticket**.

#### Xen security policy (`xen.git` `AGENTS.md` 5.1): `yes` -> route `xen-security`

- **Step 1 (Who can trigger it?):** An unprivileged PV64, PVH, or HVM guest kernel on x86 (or Arm64 guest) — no dom0 privilege, no stub-domain privilege, no debug/EXPERT Kconfig, and no debug key required to cause the cross-domain mutation and interference.
- **Step 2 (Security supported in `SUPPORT.md`?):** Yes. `x86/PV` (`x86_64`), `x86/HVM` (domU), `x86/PVH` (domU), `x86/PVHVM`, and `ARM` (`Arm64` + `GICv3`) are all `Status: Supported` / `Security supported` in `SUPPORT.md`, with no `<= 32` vCPU security-support cap under `Guest Limits`. Present in all released branches (`4.19.x` through `4.22.x`).
- **Step 3 (Cross-boundary effect?):** Yes. An unprivileged guest permanently mutates host-global hypervisor state (`dummy_vcpu_info`) across domain destruction, causing cross-domain event suppression and (for HVM/PVH victims using `HVMIRQ_callback_vector` on unregistered vCPUs `>= 32`, or Arm64 `>= 2`-vCPU guests) cross-domain vCPU livelock / DoS and a host-persistent 1-bit cross-domain covert channel. Under `AGENTS.md` 5.1 ("If steps 1 to 3 all say yes, or you cannot rule one of them out, treat it as a security issue"), this routes to **`security@xenproject.org`** as a **patchless bug report** with an explicit no-embargo reminder, unifying `V-001C-01` (`event_2l.c`) with coupled `X44-0004-01` (`vcpu_mark_events_pending()`).

### 5. Evidence tier and claim-bar audit (`XL-059`)

Independently verified against `R/XL-059/logs/*` and `R/XL-059/scripts/*`:

- **Primary live runs (stock unmodified release hypervisors, nested `xenlab` on `aws`, KSM off on host `/sys/kernel/mm/ksm/run = 0`, QEMU `mem_merge=off`, nested dom0 `ksm/run = 0`):**
  - `xen44` (`r44`, Xen `4.22.0` + 64 Qubes patches, `build_id=1732212c769a56f201d9028c8c9b09debda9d5bd`): 3/3 clean-boot HVM64->HVM64 runs (`logs/02..04`) + PV64->HVM64 (`logs/05`), PVH64->PVH64 (`logs/07`), PVH32->PVH32 (`logs/08`) + 8/8 Stage-5 normal-use controls (`test-hvm64-xl059-ctrl`, `test-pv64-xl059-ctrl`, `test-hvm64-example`, `test-pv64-example`).
  - `xen43` (`r43`, Xen `4.19.6` + 84 Qubes patches, `build_id=0197736936f768bd466f80b4a49c0c845a8c27c2`): 3/3 clean-boot HVM64->HVM64 runs (`logs/11..13`) + PV64->HVM64 (`logs/14`), PVH64->PVH64 (`logs/15`) + Stage-5 controls.
  - Observed via `xl debug-keys e` and `xl debug-keys q`: word 0 (`evtchn_2l_set_pending`) and word 2 (`evtchn_2l_unmask`, with masked-send negative control) flipped Domain B's unregistered vCPU-32 selector bits `[0/0/0] -> [0/0/1]` and `VCPU32 upcall_pend 00 -> 01`, persisted across domain destruction into fresh Domain B2, and left unpoisoned words 1 and 3 at `[0/0/0]` and registered control domains unaffected.
- **Secondary live confirmation (read-only diagnostic `printk` builds, zero behavior change, `xl059-event2l-ro-trace.patch`, KSM off):**
  - `xen44` (`build_id=7363e774e54f2c52a497a67f86ab04fa554ad35e`, `logs/09-xen44-ro-trace-run.log`) and `xen43` (`build_id=90f92f3f1d90bd1ad588e1f5836d3b4be4e41b3d`, `logs/16-xen43-ro-trace-run.log`): directly logged `is_dummy=1 old_sel=1 call_mark=0` on Domain B's words 0 and 2 (suppression of `vcpu_mark_events_pending(v)`), vs `old_sel=0 call_mark=1` on unpoisoned words 1 and 3 and `is_dummy=0 old_sel=0 call_mark=1` on registered Domain C.
- **Important claim-bar distinctions (must stay explicit in any mail):**
  - `XL-059` did **not** bring up Domain B's vCPU 32 with `HVMIRQ_callback_vector` to observe the guest-visible interrupt storm/livelock without debug keys (that effect is established from straight-line code in `hvm_vcpu_has_pending_irq()` and `vlapic_reg_write()`, not directly run guest-side in `XL-059`).
  - `XL-059` did **not** test on Arm64 hardware or bare-metal Qubes OS 4.3.2 (`perf2bm`/`perf3bm` were read-only version/config cross-checks only; Arm64 `XEN_LEGACY_MAX_VCPUS == 1` is source-verified only).
  - Once `dummy_vcpu_info.evtchn_upcall_pending == 1`, Domain B cannot directly read individual bits of `dummy_vcpu_info.evtchn_pending_sel` without dom0 debug keys `'e'`; do not claim a 64-bit guest-readable covert channel.
- **Lab decision:** `not needed` — `XL-059` already meets the claim bar for the `security@xenproject.org` bug report on both `r44` and `r43`.

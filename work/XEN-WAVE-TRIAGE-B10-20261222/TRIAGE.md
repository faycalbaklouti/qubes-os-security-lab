# XEN-WAVE-TRIAGE-B10-20261222: Triage Reasoning and Duplicate Checks

Read-only skeptical triage and priority review of four live-reproduced Xen leads (`X44-0003-02`, `X44-0153-01`, `X44-0004-01`, `V-001B-03`) from `XL-001N`, `XL-015N`, and `XL-058`. No code was patched, no VMs were started, no subagents were spawned, and nothing was posted, commented, queued, or mailed.

## Scope and sources checked

1. Read finder reports (`XF44-0003`, `XF44-0004`, `XF44-0153`), verifier reports (`XV-001C`, `XV-001B`, `XV-016B`), lab reports (`XL-001N`, `XL-015N`, `XL-058`), and the underlying raw lab logs and harnesses (`XL-001N/scripts/xtf/x44-0003-02/main.c`, `XL-001N/logs/x44-0003-02-xen44-3runs.log`, `XL-001N/logs/x44-0003-02-xen43.log`, `XL-015N/scripts/apply_diag_amd.py`, `XL-015N/logs/baremetal-readonly-check.log`, `XL-015N/logs/x44-0153-01-amd-r44-v2-3x.log`, `XL-058/scripts/x44-0004-01/xl058-0004-01-{victim,sender}/main.c`, `XL-058/logs/x44-0004-01-run{1,2,3}.log`, `XL-058/logs/x44-0003-02-run1.log`, `XL-058/logs/v001b03-run1.log`).
2. Read the exact hypervisor code in local read-only trees `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` `d45d5687f1` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches) and `/srv/lanes/xenwave/trees/r43` (`RELEASE-4.19.6` `54ee7c511a` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches), plus `/srv/lanes/xenwave/meta/{r44,r43}/patches.tsv` and `/srv/lanes/xenwave/xsa-history.tsv`.
3. Created a fresh partial clone of upstream `https://xenbits.xen.org/git-http/xen.git` in this lane's scratch folder (`tmp/xen-upstream`) and checked:
   - `origin/staging`: `779c0514aa` (2026-12-21)
   - `origin/stable-4.22`: `59e7e39179` (2026-12-15)
   - `origin/stable-4.19`: `f671f965a5` (2026-12-15)
   - Tags `RELEASE-4.19.6`, `RELEASE-4.22.0`, `RELEASE-4.22.1`, plus full commit history and `git tag --contains` for every introducing commit.
4. Checked `origin/staging:AGENTS.md` section 5 / 5.1 and `origin/staging:SUPPORT.md`.
5. Checked all prior triage batches (`XEN-WAVE-TRIAGE-B1` through `B9`, including `B4-FIX-ASTRA`, `B4-REV2-20261222`, `B6-20261222`, `B6-REV-20261222`, `B7-20261222`, `B8-20261222`, and `B9-XL059-20261222`), `R/XEN-RECHECK-20261221/`, `R/XEN-RECHECK-20261221-rev/`, `R/JUDGE-QUEUE/{items,claimed,done,held}`, `/srv/qubes-lab/tracker/{advisories,proofs,docs/submissions.md,ops/completion-2026-12-12/ACTIONS.md}`, and wave r43 cross-references (`XF43-0002`, `XF43-0003`, `XV-027`).
6. Audited session transcripts directly on `aws2` for every cited finder, verifier, lab, and triage lane so every `Model record` table is verified and self-contained.

## Rules applied

- **Xen `AGENTS.md` section 5.1 (staging):** (Step 1) least-privileged trigger party (unprivileged guest or passed-through device counts; dom0, boot input, debug/EXPERT options, debug keys, and stub-domain-privileged actions over its target do not); (Step 2) feature security-supported in `SUPPORT.md` and present in a released version; (Step 3) cross-boundary effect (including host crash, hang, resource exhaustion, or cross-domain DoS). Patchless bug reports to `security@xenproject.org` with an explicit no-embargo reminder (per Stefano Stabellini's 15 Dec `xen-devel` policy).
- **User's 21 Dec Qubes rule:** `QubesOS/qubes-issues` tickets are filed ONLY for `sec:*` items under the Qubes OS threat model — never `[bug:*]` and never DoS-only findings. Where the older wave-plan sentence conflicts with this 21 Dec rule, the 21 Dec rule governs (consistent with B4-FIX-ASTRA, B6, B7, B8, and B9).
- **Xen `AGENTS.md` section 5.3 & claim bar:** distinguish re-entry from early return, nested emulation from real silicon, and stock builds from diagnostic builds. Never submit duplicate reports for leads already triaged in an earlier batch.

## Decisions

| Lead | Verdict | Duplicate | Kind:priority (Qubes) | Xen policy | Lab | Route |
|---|---|---|---|---|---|---|
| `X44-0003-02` | `agree` | `none` | `bug:low` | `yes` | `not needed` | `xen-security` (`FACTS-X44-0003-02.md`) |
| `X44-0153-01` | `agree on the re-entry; the early return is unshown` | `none` (AMD twin of B4 `V-016-01`) | `bug:low` for now; `sec:low` if early return shown | `not settled` | `needed` (bare-metal AMD-Vi) | `hold` (no fact sheet) |
| `X44-0004-01` | `agree` | `duplicate V-001C-01` (B9 coupled sibling) | `bug:low` | `yes` | `not needed` | `duplicate` — merge into B9 `V-001C-01` `xen-security` mail (addendum `FACTS-X44-0004-01.md`) |
| `V-001B-03` | `agree` | `duplicate V-001C-03` (B6 exact copy) | `sec:low` | `yes` | `not needed` | `duplicate` — follows B6 `V-001C-03` (`xen-security + qubes-issue`, no fact sheet here) |

---

## 1. `X44-0003-02`: `arch_set_info_guest()` leaks `v->arch.guest_table` page and type references on non-preemption `ctrlreg[1]` failure

**Verdict:** `agree` (agrees with `XV-001C`, `XV-001B`, and `XV-027` for r43 copy `X43-0002-02`).

**Code check.** Checked `xen/arch/x86/domain.c` in `r44` (`1495-1622`), `r43` (`1400-1525`), `origin/staging` (`1515-1642`), `origin/stable-4.22` (`1503-1630`), and `origin/stable-4.19` (`1402-1527`), along with `default_initialise_vcpu()` (`xen/common/domain.c:1991-2013` `r44`, `:1689-1711` `r43`), `common_vcpu_op(VCPUOP_initialise)` (`r44:2159-2168`, `r43:1857-1866`), `vcpu_destroy_pagetables()` (`xen/arch/x86/mm.c:3217-3292` `r44`, `:3218-3293` `r43`), and `put_old_guest_table()` (`r44:3178-3215`).

For an uninitialised 64-bit PV vCPU (`!v->is_initialised` and `!compat`):
1. `arch_set_info_guest()` acquires a general reference (`get_page_from_mfn()` at `r44:1505`) and a `PGT_root_page_table` type reference (`get_page_type_preemptible()` at `r44:1519`) on `c.nat->ctrlreg[3]`, then stores the page into `v->arch.guest_table = pagetable_from_page(cr3_page)` at `r44:1543` (`r43:1447`, `staging:1563`, `stable-4.22:1551`, `stable-4.19:1449`).
2. When `c.nat->ctrlreg[1]` is non-zero (`r44:1544`), the function overwrites the local `cr3_page` with `get_page_from_mfn(ctrlreg[1], d)` (`1547`). If `ctrlreg[1]` fails with any non-preemption error — either `!cr3_page` (`-EINVAL`, `1549-1550`) or `get_page_type_preemptible()` returning an error other than `-EINTR`/`-ERESTART` (`default:`, `1571-1574`) — `v->arch.guest_table` is neither released nor parked into `v->arch.old_guest_table` (only `-EINTR`/`-ERESTART` at `1556-1570` parks it).
3. The error path (`r44:1594-1600`) calls `put_page()` only on the second `cr3_page`, destroys the GDT, and returns `rc` while `v->is_initialised` stays `0` and `v->arch.guest_table` retains the validated L4 page.
4. Because `v->is_initialised` is still `0`, the next `VCPUOP_initialise` call for that vCPU enters `arch_set_info_guest()` again (`default_initialise_vcpu()`, `common/domain.c:2007`). Neither the reuse branch (`1509`) nor `put_old_guest_table(v)` (`1517`) touches `v->arch.guest_table`, so line `1543` overwrites `v->arch.guest_table` and leaks one general reference and one `PGT_l4_page_table` type reference on every overwritten page.
5. On domain destruction, `vcpu_destroy_pagetables(v)` drops only the final `v->arch.guest_table`. `relinquish_memory()` clears `PGC_allocated` and devalidates L4 entries, leaving every overwritten L4 page permanently pinned with `caf=1` and `taf=PGT_l4_page_table | 1`, so `d->tot_pages > 0` forever and `struct domain` remains an indestructible dying zombie (`dying=2`, `refcnt=1`) until host reboot.

**Introducing commits (verified in upstream git history):**
- `99d2b14991` (2013-05-02, XSA-45 / CVE-2013-1918, first in `RELEASE-4.3.0`) removed the pre-existing `ctrlreg[1]` failure rollback on `v->arch.guest_table` when making `arch_set_info_guest()` preemptible.
- `9b167bd2f3` (2013-06-26, XSA-58 / CVE-2013-1432, also first in `RELEASE-4.3.0`) replaced `vcpu_destroy_pagetables(v)` with `put_old_guest_table(v)` at `r44:1517`, eliminating the accidental retry-time cleanup of `v->arch.guest_table` and exposing the permanent refcount leak on every release from `RELEASE-4.3.0` through `RELEASE-4.22.1`, `stable-4.19`, `stable-4.22`, and `staging`.

**Novelty and applies-to.** New externally (`none` in `xsa.json`, `xsa-history.tsv`, `xen-devel` 2026-06..12, `QubesOS/qubes-issues`, tracker, `ACTIONS.md`, `RECHECK.md`, `JUDGE-QUEUE`). Wave r43 copy is `X43-0002-02` (`XF43-0002` / `XV-027`). Affects both `r44` and `r43`; pure `upstream code` (no Qubes patch touches `arch_set_info_guest()`).

**Reachability under Qubes defaults (verified):** Every `is_initialised` write in `r44/xen/` was checked: only `domain_soft_reset()` (`xen/common/domain.c:1833`) resets `v->is_initialised = 0`, after which dom0 re-initialises vCPU 0 before unpausing. Under Qubes OS defaults, AppVMs are PVH, PCI driver qubes are HVM (`qubesvm.py:252-259`), and PV64 Linux stub domains have `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`), so no default Qubes domain has an uninitialised PV64 vCPU. Any user-configured `virt_mode=pv` qube inherits default `vcpus = 2` and reaches the bug deterministically in two hypercalls.

**Security grounds, Qubes grade, and Xen policy.**
- Attacker: an unprivileged `x86_64` PV guest kernel with `max_vcpus >= 2`.
- Boundary: guest to hypervisor host memory and domain lifetime.
- Precondition: multi-vCPU PV64 guest (`CONFIG_PV=y`, deterministic, no race, no preemption; non-default `virt_mode=pv` on Qubes OS).
- Effect: unbounded leak of guest-allocated host RAM pages (bounded only by pages the guest can validate as L4 tables) and indestructible dying zombie domains (`dying=2`, `refcnt=1`) until host reboot.
- Qubes grade: **`bug:low`** (resource-leak DoS only, no memory corruption or cross-domain data read, and non-default `virt_mode=pv` under Qubes). Under the 21 Dec rule, **no `QubesOS/qubes-issues` ticket**.
- Xen security policy (`AGENTS.md` 5.1): **`yes`** (Step 1: unprivileged guest kernel; Step 2: `x86/PV` `x86_64` is `Status, x86_64: Supported` in `SUPPORT.md:143`, present in all released versions since `4.3.0`; Step 3: permanent host RAM and domain-ID exhaustion across domain destruction).

**Evidence (`XL-001N` + `XL-058`).**
- `XL-001N` reproduced live 3/3 on unmodified nested `r44` (`Xen 4.22.0-1` release, `build_id=1732212c...`, KSM off) and 1/1 on unmodified nested `r43` (`Xen 4.19.6-9` release, `build_id=01977369...`, KSM off), testing both `ctrlreg[1]` failure branches (`!cr3_page` at `1550` and `get_page_type_preemptible` `-EINVAL` on a writable page at `1571`). Every run left a permanent `--ps-d` zombie domain (`dying=2, refcnt=1, nr_pages=2`) pinning `l4_first` and `l4_second` with `caf=00000001, taf=8000000000000001`. Pre- and post-run normal-use 2-vCPU PV64 controls (`test-pv64-x44-0003-norm`) ran vCPU 1 and destroyed cleanly.
- `XL-058` independently corroborated 3/3 on unmodified nested `r44` release (KSM off) with two failed calls followed by a succeeding third call (`rc1=-22, rc2=-22, rc3=0`), leaving permanent zombie domains 7, 8, and 9 while normal-use control domain 6 destroyed cleanly.
- Lab: **`not needed`**. Route: **`xen-security`** (`FACTS-X44-0003-02.md`).

---

## 2. `X44-0153-01`: `flush_command_buffer()` shares one per-CPU `poll_slot` across nested hard-IRQ calls (AMD-Vi twin of B4 `V-016-01`)

**Verdict:** `agree on the re-entry; the early return is unshown` (parallels B4-FIX-ASTRA's accepted verdict on Intel VT-d `V-016-01`).

**Code check and comparison with B4 `V-016-01`.** Checked `xen/drivers/passthrough/amd/iommu_cmd.c:26-101` (`r44`, `r43`, `staging`, `stable-4.22`, `stable-4.19`), `xen/drivers/passthrough/amd/iommu_intr.c:455-485`, and `xen/drivers/passthrough/vtd/qinval.c:153-214`.

Like VT-d `queue_invalidate_wait()` (`V-016-01`), AMD-Vi `flush_command_buffer()` (`iommu_cmd.c:57-101`, introduced by `b175fc0c12` + `f95b7b37cf`, Jun 2021, first in `RELEASE-4.16.0`) uses a single `static DEFINE_PER_CPU(uint64_t, poll_slot)` (`line 60`) with binary `CMD_COMPLETION_INIT` (`0`) and `CMD_COMPLETION_DONE` (`1`) while IRQs remain enabled, and can be re-entered in hard-IRQ context on the same pCPU via `do_IRQ -> ack_maskable_msi_irq / ack_nonmaskable_msi_irq -> move_native_irq -> move_masked_irq -> set_msi_affinity -> write_msi_msg -> amd_iommu_msi_msg_update_ire -> update_intremap_entry_from_msi_msg -> amd_iommu_flush_intremap -> flush_command_buffer`.

One notable code-level difference from Intel VT-d `V-016-01`:
- VT-d (`vtd/qinval.c:163-177`) writes `*this_poll_slot = QINVAL_STAT_INIT` and updates the hardware queue tail atomically under `spin_lock_irqsave(&iommu->register_lock, flags)`, so hard-IRQ re-entry can only occur after submission (during the wait loop).
- AMD-Vi (`amd/iommu_cmd.c:75-77`) writes `ACCESS_ONCE(*this_poll_slot) = CMD_COMPLETION_INIT` at line `75` with IRQs enabled, *before* `send_iommu_command()` acquires `spin_lock_irqsave(&iommu->lock)` at line `32`. Thus AMD-Vi has an extra race window (**Window 1**, lines `75..77`) in which an inner IRQ completing its own `COMPLETION_WAIT` leaves `*this_poll_slot == 1` before outer even submits its command — allowing an outer IOTLB flush to exit immediately even on a **single-IOMMU** AMD host with strict FIFO retirement, in addition to Window 2 (inner IRTE wait satisfied early by outer's completion + stray inner completion waking a later wait) and Window 3 (cross-IOMMU completion on hosts with `>= 2` AMD-Vi units).

**Skeptical audit of `XL-015N` evidence (why `hold`, matching B4 `V-016-01`).** Inspecting `XL-015N/scripts/apply_diag_amd.py` and `XL-015N/logs/x44-0153-01-amd-r44-v2-3x.log` directly shows:
1. `XL-015N` ran on **QEMU 8.2.2 TCG emulated AMD EPYC + emulated `amd-iommu`** (`amd-r44-v2`, NOT real AMD silicon) with read-only diagnostic instrumentation on `r44` only (not `r43`), using a PV64 XTF domain and dom0-driven `virtio1-req` affinity toggles.
2. It proved **hard-IRQ re-entry** (`nested=12` across 3x 80,000-iter runs, `depth=2`, `in_irq=1`, sharing `per_cpu__poll_slot` address `0x178e213a8`, with verbatim Xen call traces proving the exact `do_IRQ -> ... -> amd_iommu_msi_msg_update_ire -> flush_command_buffer` chain).
3. **Crucial skeptical catch on `phase1=12` vs `pre_send_done=0`:** In `apply_diag_amd.py`, `this_cpu(xl015n_fc_phase) = 2` executes *after* `send_iommu_command()` returns. Every single one of the 12 `phase1` hits actually preempted outer at `_spin_unlock_irqrestore+0x30/0x35` on exit from `send_iommu_command()` (`flush_command_buffer+0x27f`, the return address of `call send_iommu_command`), with `pre_slot=1` and `sw_tail = outer_tail + 0x20` — proving outer's `COMPLETION_WAIT` had already been submitted and synchronously completed by QEMU! Meanwhile, **`pre_send_done=0`** (Window 1 was never hit), **`async_pend=0`**, **`spin_iters=0`**, and **`sync_done=263754`**.
4. Because QEMU 8.2.2 executes `amdvi_cmdbuf_run()` synchronously inside `writel(TAIL)`, **no early return before `IOMMU_CMD_BUFFER_HEAD_OFFSET` passed the exiting wait's `COMPLETION_WAIT` descriptor was observed**, and no stale IOTLB or IRTE entry was observed. This is the exact same evidentiary limit that led `B4-FIX-ASTRA` (and `B4-REV2-20261222`) to **hold** Intel VT-d `V-016-01` (which similarly observed 56 `depth=2` re-entries with `async_pend=0, premature=0, spin_iters=0`). Xen `AGENTS.md` 5.3 ("That two paths can interleave in principle is one claim; that the window can be hit is another" and "Do not rely on assumed hardware behaviour") and `XV-016B/VERIFY.md`'s own lab criterion ("whether `IOMMU_CMD_BUFFER_HEAD_OFFSET` has passed that call's own `COMPLETION_WAIT` entry") both require asynchronous hardware confirmation before mailing `security@xenproject.org`.

**Hardware limits and follow-up lab criterion.** Read-only inspection of bare-metal `amd1bm` (`XL-015N/logs/baremetal-readonly-check.log`) shows **one** AMD-Vi IOMMU (`0000:00:00.2`, `iommu_devid=0x2`; IVHD types `0x10` and `0x11` describe that same unit). On a single-IOMMU bare-metal AMD-Vi host (`amd1bm` under `/root/e2e/LOCK`, or a disposable AMD-Vi host), an instrumented read-only diagnostic hypervisor can test for either:
- **Window 1:** `pre_send_done > 0` (outer sees `*this_poll_slot == 1` immediately before `send_iommu_command()`) or outer wait-loop exit while `IOMMU_CMD_BUFFER_HEAD_OFFSET` has not yet passed outer's `COMPLETION_WAIT` entry; or
- **Window 2 (FIFO):** inner IRTE wait exiting before `IOMMU_CMD_BUFFER_HEAD_OFFSET` passes inner's `COMPLETION_WAIT` entry, or a subsequent wait exiting early on a stray inner completion.
Cross-IOMMU Window 3 requires at least two AMD-Vi units.

**Route:** **`hold`** for asynchronous bare-metal AMD-Vi evidence (matching B4 `V-016-01`). If early return is observed, route to `xen-security` (and unify with `V-016-01` if VT-d also confirms); if not, keep a `tracker-note`. No fact sheet while held.

---

## 3. `X44-0004-01`: `vcpu_mark_events_pending()` mutates host-global `dummy_vcpu_info.evtchn_upcall_pending` across domains (coupled sibling of B9 `V-001C-01`)

**Verdict:** `agree` (agrees with `XV-001B` and `XV-027` for r43 copy `X43-0003-01`; disagrees with `XV-001C`'s `code-note` rationale on cross-domain impact, which `XL-058` directly disproved live).

**Code check and coupling with B9 `V-001C-01`.** Checked `xen/arch/x86/domain.c:2644-2656` (`r44`; `r43:2578-2590`, `staging:2699-2711`, `stable-4.22:2688-2700`, `stable-4.19:2579-2591`), `xen/common/domain.c:137, 314-322` (`r44`; `r43:82, 126-134`), `xen/arch/x86/hvm/irq.c:511-588` (`r44`; `r43:509-586`), `xen/arch/x86/hvm/vlapic.c:844-846` (`r44`; `r43:852-854`), `xen/common/event_2l.c:19-68`, and `xen/arch/arm/domain.c:1193-1209`.

`X44-0004-01` (`vcpu_mark_events_pending()`) and `V-001C-01` (`evtchn_2l_set_pending()` / `evtchn_2l_unmask()`, triaged in `XEN-WAVE-TRIAGE-B9-XL059-20261222`) are two halves of ONE shared host-global `dummy_vcpu_info` defect (`bde7d0c41a`, `RELEASE-4.0.0`, amplified for HVM/PVH by `03e484a4f6`, `RELEASE-4.19.0`). B9 already routed `V-001C-01` to `xen-security` as one unified report covering both `event_2l.c` and `vcpu_mark_events_pending()`, and `JUDGE-QUEUE` / `ACTIONS.md` confirm no mail has been queued or sent yet.

**What `XL-058` materially adds over B9 (`XL-059`).** In B9, `XL-059` proved `dummy_vcpu_info.evtchn_pending_sel` and `evtchn_upcall_pending` cross-domain mutation and persistence on both `r44` and `r43` via `xl debug-keys e`/`q` (and `old_sel=1` suppression via RO `printk`), but did **not** bring up Domain B's vCPU 32 with `HVMIRQ_callback_vector` — so B9 had to list the guest-visible callback-vector interrupt storm as source-only. `XL-058` ran two independent unprivileged 33-vCPU HVM64 domains on unmodified `r44` release (`Xen 4.22.0-1`, `build_id=1732212c...`, KSM off) across **3/3 fresh Xen boots** (`boot_id`s `5fe6cdd0...`, `8a28877c...`, `c47ae1fc...`):
- Before Domain A ran: Domain B's unregistered vCPU 32 (with `HVM_PARAM_CALLBACK_IRQ` vector `0x55`) showed `VCPU32 upcall_pend=00` and `vec55_hits=0` — directly refuting `XV-001C`'s assumption that an unregistered high vCPU already gets spurious upcalls on its own.
- After unprivileged Domain A bound an IPI to its own unregistered vCPU 32 (`port=37`) and sent 1 event: Domain B's `VCPU32 upcall_pend` flipped to `01` AND Domain B's vCPU 32 immediately received **10 consecutive spurious vector `0x55` deliveries** in a single `sti; nop; nop; nop; cli` window (hitting the ISR's storm cap before reaching `cli`), proving the guest-visible cross-domain interrupt livelock and 1-bit covert signal **without debug keys**.
- Embedded normal-use control (`PHASE2_NORMAL_REGISTERED`): calling `VCPUOP_register_vcpu_info(32)` stopped all spurious deliveries (`reg_idle_hits=0`) and delivered `1` clean self-IPI (`reg_self_ipi_rc=0`, `reg_self_ipi_hits=1`).
- Note scope boundary: `XL-058` ran on `r44` (`4.22.0`) only (not `r43`), whereas `XL-059` ran on both `r44` and `r43`.

**Qubes grade, Xen policy, and route.**
- Qubes OS threat model: remains **`bug:low`** even with the live guest-visible interrupt storm. The cross-domain effects are availability/vCPU-livelock DoS and a 1-bit-per-reboot covert latch (no memory corruption, no cross-domain memory/register disclosure); Qubes defaults `vcpus = 2` (stubdom `1`), guests cannot raise `max_vcpus`, PV64 dom0 rejects `dummy_vcpu_info`, and registered Linux/Qubes guests are unaffected. Under the 21 Dec rule, **no `QubesOS/qubes-issues` ticket**.
- Xen security policy (`AGENTS.md` 5.1): **`yes`** (now reinforced by direct guest-visible cross-domain interrupt livelock without debug keys on supported x86 HVM, plus source-verified Arm64 `XEN_LEGACY_MAX_VCPUS == 1`).
- Route: **`duplicate` (merge into B9's `V-001C-01` `xen-security` report — do NOT send a second mail)**. Provided addendum sheet `FACTS-X44-0004-01.md` so the writer lane preparing the single unified `dummy_vcpu_info` mail to `security@xenproject.org` incorporates `XL-058`'s live guest-visible `HVMIRQ_callback_vector` evidence alongside `R/XEN-WAVE-TRIAGE-B9-XL059-20261222/FACTS-V-001C-01.md`.

---

## 4. `V-001B-03`: `XEN_DOMCTL_iomem_permission(allow=0)` leaves active `p2m_mmio_direct` mappings (exact duplicate of B6 `V-001C-03`)

**Verdict:** `agree` — exact wave duplicate of **`V-001C-03`**, already triaged and merged with its I/O-port sibling `X44-0005-01` in **`XEN-WAVE-TRIAGE-B6-20261222/FACTS-V-001C-03.md`** (currently pending `XEN-WAVE-TRIAGE-B6-REV-20261222` editorial edits).

**Code check and comparison with B6 `V-001C-03` / `XL-044`.**
- Both `XV-001B/VARIANTS.md:31` (`V-001B-03`) and `XV-001C/VARIANTS.md:17` (`V-001C-03`) report the identical defect at `xen/common/domctl.c:421` (`r44`; `r43:413`, `staging:428`, `stable-4.22:421`, `stable-4.19:413`): `XEN_DOMCTL_iomem_permission(allow=0)` calls `iomem_deny_access()` (`xen/include/xen/iocap.h:35-49`), clearing `d->iomem_caps` without unmapping active `p2m_mmio_direct` entries created by `XEN_DOMCTL_memory_mapping(add=1)`.
- `XL-058` corroborated the core `r44` mechanism 3/3 on unmodified nested `r44` release (`build_id=1732212c...`, KSM off, no IOMMU): dom0 mapped Bochs VGA BAR0 (`mfn=0xfd800` -> `gfn=0xf0000`), called `xc_domain_iomem_permission(allow=0)` without `memory_mapping(add=0)`, and observed the HVM64 guest still reading dom0's fresh `0x99aabbcc` and writing `0xcafebabe` back to host BAR0 until explicit `memory_mapping(add=0)` restored `0xffffffff`.
- `XL-044` (used by B6 `V-001C-03`) already provides strictly stronger end-to-end evidence across **both `r44` (3 release + 1 debug fresh boots) and `r43` (1 release fresh boot)** with emulated Intel VT-d, unmodified stock QEMU under `xl pci-detach -f` (Case 3: no stub-domain compromise needed), and cross-domain MMIO read/write after reassigning the PCI device to a second HVM guest.

**Route:** **`duplicate`** — follows canonical `V-001C-03` in `XEN-WAVE-TRIAGE-B6-20261222` (`sec:low`, Xen security policy `yes`, `xen-security + qubes-issue`, pending `B6-REV` editorial revisions). No separate `FACTS-V-001B-03.md` is written, preventing duplicate submission.

---

## Duplicate searches run

| Source | Scope / Queries | Result |
|---|---|---|
| Upstream `xen.git` (`tmp/xen-upstream`) | `git log RELEASE-4.22.0..origin/staging` (`779c0514aa`), `..origin/stable-4.22` (`59e7e39179`), `RELEASE-4.19.6..origin/stable-4.19` (`f671f965a5`) and full function inspection on `xen/arch/x86/domain.c`, `xen/common/domain.c`, `xen/common/event_2l.c`, `xen/common/domctl.c`, `xen/drivers/passthrough/amd/iommu_cmd.c`, `xen/drivers/passthrough/amd/iommu_intr.c`; `git tag --contains` on introducing commits | All four defects unfixed on every branch (`staging`, `stable-4.22`, `stable-4.19`). Introducing commits verified: `X44-0003-02` = `99d2b14991` + `9b167bd2f3` (`RELEASE-4.3.0`); `X44-0153-01` = `b175fc0c12` + `f95b7b37cf` (`RELEASE-4.16.0`); `X44-0004-01` = `bde7d0c41a` (`RELEASE-4.0.0`) + `03e484a4f6` (`RELEASE-4.19.0`). |
| `https://xenbits.xen.org/xsa/xsa.json` | All 550 XSAs through XSA-552; keyword scan across titles + direct inspection of XSA-296 (`0bf9f8d3e399`), XSA-373 (`df242851ddc9`, `e4fee66043`), and XSA-476 (`421432b82218`) | 0 matching XSAs (XSA-296 is `hypercall_create_continuation` format bug; XSA-373 dropped fixed AMD-Vi timeout and sized cmd ring; XSA-476 is `libxl_pci.c` 64-bit BAR truncation). |
| `/srv/lanes/xenwave/xsa-history.tsv` | All rows for `x86/domain.c`, `common/domain.c`, `event_2l.c`, `event_channel.c`, `common/domctl.c`, `iocap.h`, `amd/iommu_cmd.c`, `amd/iommu_intr.c`, `vtd/qinval.c` | No XSA covers any of the four leads. |
| `lists.xenproject.org/archives/html/xen-devel/` | Monthly subject indexes `2026-06` through `2026-12` (12,270 unique messages) scanned for function/symbol names across all four leads | 0 matches for `X44-0003-02`, `X44-0153-01`, `X44-0004-01`; the only 8 matches for `memory_mapping` are the June 2026 patch restricting `add=0` permission checks (already in 4.22.0, unrelated to `iomem_permission(allow=0)` unmapping). |
| `QubesOS/qubes-issues` (GitHub search API) | 8 queries (`arch_set_info_guest`, `guest_table VCPUOP_initialise`, `flush_command_buffer`, `poll_slot iommu`, `dummy_vcpu_info`, `vcpu_mark_events_pending`, `iomem_permission`, `iomem_deny_access`) | `total_count=0` on all 8 queries. |
| Our records (`aws`) | `/srv/qubes-lab/tracker/{advisories,proofs,docs/submissions.md,ops/completion-2026-12-12/ACTIONS.md}`, `R/JUDGE-QUEUE/{items,claimed,done,held}`, `R/XEN-RECHECK-20261221/`, `R/XEN-RECHECK-20261221-rev/` | 0 prior posts, mails, advisories, `RECHECK` entries, or `JUDGE-QUEUE` items for any of the four leads. |
| Prior wave triage batches (`B1..B9`) and r43 verifiers | All `R/XEN-WAVE-TRIAGE*/TRIAGE.tsv` and `R/XF43-*/` / `R/XV-*/` | Found exact duplicate `V-001B-03` = B6 `V-001C-03`, coupled sibling `X44-0004-01` = B9 `V-001C-01`, AMD/Intel twin `X44-0153-01` <-> B4 `V-016-01` / `X44-0167-01`, and r43 copies `X43-0002-02` (`X44-0003-02`) and `X43-0003-01` (`X44-0004-01`). |

## Disagreements with earlier lanes

- **`X44-0153-01` (`XL-015N`):** `XL-015N` labeled `X44-0153-01` `reproduced` and logged `phase1=12`, but inspecting `apply_diag_amd.py` and the stack traces shows `xl015n_fc_phase = 2` is set *after* `send_iommu_command()` returns, so all 12 hits occurred at `_spin_unlock_irqrestore` after QEMU synchronously retired outer's `COMPLETION_WAIT` (`pre_send_done=0`, `pre_slot=1`, `async_pend=0`, `spin_iters=0`). Only hard-IRQ re-entry is proven, not an early return — hence `hold`, consistent with B4's `V-016-01`.
- **`X44-0004-01` (`XV-001C`):** `XV-001C` rated `X44-0004-01` `code-note` on the assumption that an unregistered vCPU `>= 32` already gets spurious upcalls from its own events. `XL-058` disproved that live (`PHASE0_BEFORE_A vec55_hits=0` -> Domain A sends 1 IPI -> `PHASE1_AFTER_A vec55_hits=10`), confirming real cross-domain interference on Xen's supported x86 HVM path (`AGENTS.md` 5.1 `yes`), while still remaining `bug:low` under the Qubes OS threat model.

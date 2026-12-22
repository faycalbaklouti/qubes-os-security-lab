VERDICT: accept

Independent second-family re-review of `XEN-WAVE-TRIAGE-B4-FIX-ASTRA` against every blocking and optional item in `R/XEN-WAVE-TRIAGE-B4-REV-20261221/REVIEW.md`, performed on `ai-gateway/gemini/gemini-4-neon` (`xhigh`), with final delivery verification and closeout on retry-fallback `ai-gateway/gemini/gemini-4-carbon`.

All four blocking items (`V-016-02`, `X44-0343-01`, `V-016-01`, `X44-0155-01`) and both optional polish items (`X44-0134-01`, `X44-0343-02`) are resolved accurately. Zero regressions were introduced in `X44-0134-01`, `X44-0122-04`, or `X44-0343-02`, and every `Model record` table across all six `FACTS-*.md` sheets and `SUMMARY.md` is self-contained with zero `"see SUMMARY.md"` or `"listed in ...SUMMARY.md"` deferrals. The updated deliverables in `R/XEN-WAVE-TRIAGE-B4-FIX-ASTRA/` are ready for downstream writer lanes and the `V-016-01` follow-up lab gate.

## 1. Second-family provenance check

Verified directly from transcripts on `aws2` and delivery parity with `aws`:

- **`XEN-WAVE-TRIAGE-B4-FIX-ASTRA`** (`/srv/lanes/XEN-WAVE-TRIAGE-B4-FIX-ASTRA/out.jsonl`, `lane.conf`: `openai/gpt-6.3-astra high`, `exit.code = 0`): **65 of 65** assistant `message_end` entries ran on `openai/gpt-6.3-astra` (`63` `toolUse`, `1` `stop`, and `1` `error` at line 6903 due to an OpenAI cybersecurity classifier flag that retried on `openai/gpt-6.3-astra`). Zero turns fell back to Gemini or Anthropic (`retry_fallback_applied = 0`).
- **Delivery parity:** `diff -ru /srv/lanes/XEN-WAVE-TRIAGE-B4-FIX-ASTRA/deliver` against `R/XEN-WAVE-TRIAGE-B4-FIX-ASTRA/` on `aws` returned exit code `0` (byte-identical across all 11 files).
- **Original triage (`XEN-WAVE-TRIAGE-B4-20261221`):** `102/102` assistant `message_end` entries on `anthropic/claude-opus-5-5` (`85` `toolUse`, `15` `error`, `2` `stop`).
- **Prior review (`XEN-WAVE-TRIAGE-B4-REV-20261221`):** `32/32` assistant `message_end` entries on `ai-gateway/gemini/gemini-4-neon` (`31` `toolUse`, `1` `stop`).
- **This re-review (`XEN-WAVE-TRIAGE-B4-REV2-20261222`):** All audit, source/lab verification, and `REVIEW.md` drafting ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh`), with retry fallback to `ai-gateway/gemini/gemini-4-carbon` only after upload during final delivery verification and closeout (both Google Gemini family), confirming true second-family independence from both `openai/gpt-6.3-astra` (OpenAI family) and `anthropic/claude-opus-5-5` (Anthropic family).

## 2. Independent sources checked

- Local read-only Xen trees: `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43`, plus `/srv/lanes/xenwave/meta/{r44,r43}/patches.tsv`.
- Upstream `xen.git` snapshot (`/srv/lanes/XEN-WAVE-TRIAGE-B4-20261221/tmp/xen.git`): commits `28bd01fa26` (`staging`), `59e7e39179` (`stable-4.22`), `f671f965a5` (`stable-4.19`), `79a7206451`, `f463f6d13f`, and `d7ddb10382`.
- Lab summaries, logs, and verifier records on `aws`: `R/XL-014/SUMMARY.md`, `R/XL-016/{SUMMARY.md,LAB.md,scripts/apply_diag_r44.py}`, `R/XL-017/SUMMARY.md`, `R/XL-042/{SUMMARY.md,LAB.md}`, and `R/XV-018/VERIFY.md`.
- Lane transcripts on `aws2` for every lane cited in `Model record` tables: `XF44-0134` (attempt-1 + main), `XF44-0137` (attempt-1 + main), `XF44-0147`, `XF44-0155`, `XF44-0122` (attempt-1 + main), `XF44-0343`, `XV-014`, `XV-016`, `XV-016B`, `XV-013`, `XV-044`, `XV-018`, `XL-014`, `XL-016` (attempt-1 + main), `XL-017`, and `XL-042` (attempt-1 + main).
- Bare-metal read-only ACPI `RMAD` table and `xl dmesg` check on `perf3bm` (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`) and `perf2bm` (`boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`) (no `/root/e2e/LOCK` taken, zero state modified).
- Full unified diff (`difflib`) of `TRIAGE.tsv`, `TRIAGE.md`, and all six `FACTS-*.md` files between `R/XEN-WAVE-TRIAGE-B4-20261221/` and `R/XEN-WAVE-TRIAGE-B4-FIX-ASTRA/`.

## 3. Summary verdict by lead

| Lead | Prior review (`B4-REV`) | Re-review (`B4-REV2`) | Result |
|---|---|---|---|
| `V-016-02` | Blocking (5 items) | Pass | All 5 errors fixed and verified against `r44`, `r43`, `79a7206451`, `XL-016`, and transcripts. |
| `X44-0343-01` | Blocking (2 items) | Pass | Part 1 vs Part 2 separated across `Security grounds`, `Evidence tier`, `TRIAGE.tsv`, and `TRIAGE.md`; `kvm_pass_bhi_ctrl.c` shim disclosed. |
| `V-016-01` | Blocking (3 items) | Pass | False 2-DRHD claim removed, single- vs multi-DRHD criterion fixed and verified against live `RMAD` on `perf3bm`/`perf2bm`, wave cross-refs `X44-0167-01` and `X44-0153-01` added. |
| `X44-0155-01` | Blocking (2 items) | Pass | `Model record` names `Gemini 4 Carbon` and `Claude Opus 5.5` directly; upstream line ranges fixed and verified. |
| `X44-0134-01` | Agree (+ optional polish) | Pass | Optional polish applied cleanly (`r43` XSA-515/-523 list, `XF44-0134` vs `XF44-0137` model split); zero regressions. |
| `X44-0122-04` | Agree | Pass | `FACTS-X44-0122-04.md` copied byte-for-byte from `B4-20261221`; zero regressions; `Model record` self-contained. |
| `X44-0343-02` | Agree (+ optional polish) | Pass | Optional line-number polish applied across `FACTS-X44-0343-02.md`, `TRIAGE.tsv`, and `TRIAGE.md`; zero regressions. |

## 4. Detailed audit of blocking items (1-4)

### Item 1: `V-016-02` (`FACTS-V-016-02.md`) — PASS

All five errors flagged in `B4-REV/REVIEW.md` are fixed:

1. **Removed broken `desc->lock` fix alternative:** `## What a fix has to do, in words` dropped `(or unmap_domain_pirq() takes the descriptor lock before it disables MSI-X)` and now states: serialize updates to `host_maskall` and the MSI-X control register with a lock shared by all vectors of the device, do not expose a temporary mask as the state to restore, and explicitly notes that each vector has its own IRQ descriptor so its lock cannot protect this device-wide state.
2. **Corrected lock names:** `## What is wrong` bullet 1 now states `physdev_unmap_pirq()` takes `pcidevs_lock()` and the write lock on `d->event_lock` around `unmap_domain_pirq()` (`xen/arch/x86/physdev.c`, `r44:159-163`, `r43:155-159`), and `unmap_domain_pirq()` disables MSI-X (`r44:irq.c:2458`, `r43:2438`) before taking `desc->lock` (`r44:2473`, `r43:2453`). Verified directly line-for-line in `r44` and `r43`.
3. **Corrected interleaving direction:** `## What is wrong` bullet 3 now matches `XL-016`'s diagnostic attribution (`XL-016/LAB.md:290`: `XL016-V01602: __pci_disable_msix wrote leaked host_maskall=1 on 0000:00:04.0 irq=35 ctrl=0x4004`, verified in `XL-016/scripts/apply_diag_r44.py`, which instrumented `msi_set_mask_bit()` and `__pci_disable_msix()` separately): `__pci_disable_msix()` saved the temporary `1` set by `msi_set_mask_bit()` (`msi.c:344`) and wrote it back (`msi.c:1148`) after `msi_set_mask_bit()` restored `0` (`msi.c:373`). `CHANGES.md` also accurately notes that the log identifies the final writer rather than every intermediate operation.
4. **Corrected `79a7206451` history:** `## The code` now accurately states that `79a7206451` removed 11 lines from the enable and initialization helpers and shifted `__pci_disable_msix()` from `1120-1154` to `1109-1143`, with all 35 lines identical to `r44` and `stable-4.22`. Verified via `git show --stat 79a7206451` (`xen/arch/x86/msi.c | 11 -----------`, `__pci_enable_msi{,x}()` and `msi_capability_init()`) and exact Python list equality of the 35-line function body across `r44`, `28bd01fa26`, and `59e7e39179`.
5. **Self-contained `Model record`:** Replaced `"listed in XL-016/SUMMARY.md"` with `Gemini 4 Neon, with retry turns on Gemini 4 Carbon and Claude Opus 5.5` (verified against `XL-016/SUMMARY.md` and `/srv/lanes/XL-016/out.jsonl`), added a dedicated `Original finding (X44-0147-04, XF44-0147)` row naming `Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5` (verified against `XF44-0147/out.jsonl`), kept `XV-016` and `XV-016B`, and added `B4 review / record corrections` (`Gemini 4 Neon / GPT-6.3 Astra`).

### Item 2: `X44-0343-01` (`FACTS-X44-0343-01.md`, `TRIAGE.tsv`, `TRIAGE.md`) — PASS

Both blocking items are fixed consistently across all three files:

1. **Separated Part 1 and Part 2 in `## Security grounds` and `## Evidence tier`:** `## Security grounds` now splits the proof into two explicit bullets: Part 1 (unmodified stock `4.22.0` and `4.19.6`, QMP memory reads of `cpu_info->xen_spec_ctrl`: `0x3` on CPU 0 vs `0x403` on CPUs 1-3, explicitly stating `"These were not register reads"`) and Part 2 (instrumented `4.22.0` only, read-only `rdmsrl(MSR_SPEC_CTRL)` probe in `xen/common/kernel.c` after HVM, PVH, and PV entries: `0x3` vs `0x403`, explicitly stating `"No stock build or 4.19.6 build ran this probe"`). `## Evidence tier` matches this split in both the table and scope summary (`For 4.19.6 that register value is an inference from the code and memory reads`). `TRIAGE.tsv` (`lab` column) and `TRIAGE.md` (`**Evidence.**`) were updated in sync. Verified against `XL-042/SUMMARY.md` and `XL-042/LAB.md:38-87`.
2. **Disclosed the QEMU 8.2.2 `KVM_SET_CPUID2` preload shim:** `## Evidence tier` now explicitly explains that QEMU 8.2.2 stripped `BHI_CTRL` even with `-cpu host`, and that `kvm_pass_bhi_ctrl.c` checked `KVM_GET_SUPPORTED_CPUID` and preserved the host KVM's existing `BHI_CTRL` bit in `KVM_SET_CPUID2` without fabricating a feature the host lacked. Also reflected in `TRIAGE.tsv` and `TRIAGE.md`. Verified against `XL-042/LAB.md:34`.
3. **Self-contained `Model record`:** Verified (`XF44-0343`, `XV-044`, `XL-042`, original triage, B4 review / record corrections; zero deferrals).

### Item 3: `V-016-01` (`TRIAGE.tsv`, `TRIAGE.md`) — PASS

All three blocking points are fixed in both `TRIAGE.tsv` and `TRIAGE.md`:

1. **Removed false 2-DRHD claim about `perf3bm` and `perf2bm`:** Both files now state that `perf3bm` and `perf2bm` each have only one DRHD unit (`iommu 0`). Independently verified read-only on both hosts:
   - `perf3bm` (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`): `xl dmesg` lists only `Intel VT-d iommu 0` (`ACPI: DMAR 9C4C0000, 0050`), and `/sys/firmware/acpi/tables/RMAD` is 80 bytes with valid checksum (`sum_mod256 = 0`) and one 32-byte subtable of type `0` (`ACPI_DMAR_TYPE_HARDWARE_UNIT`, `xen/include/acpi/actbl2.h:344`).
   - `perf2bm` (`boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`): `/sys/firmware/acpi/tables/RMAD` is identical (80 bytes, valid checksum, one 32-byte type-0 subtable).
   - Verified `xen/drivers/passthrough/vtd/dmar.c:1135` in both `r44` and `r43` rewrites `"DMAR"` to `"RMAD"` (`0x44414d52`).
2. **Corrected single-DRHD vs multi-DRHD premature-return criterion:** Both `TRIAGE.tsv` and `TRIAGE.md` define early return as exiting before `DMAR_IQH_REG` has passed the exiting wait's own descriptor (matching `XL-016/scripts/apply_diag_r44.py`), explicitly distinguishing single-DRHD FIFO behavior on `perf3bm`/`perf2bm` (possible early inner IEC wait, or a later wait woken by the outstanding inner completion) from the cross-DRHD outer IOTLB early-return case (which requires at least two DRHD units). `hold`, `bug:low` for now, `not settled` Xen policy, no fact sheet, and `/root/e2e/LOCK` constraint are preserved.
3. **Recorded wave cross-references:** Both `TRIAGE.tsv` (`duplicate` column) and `TRIAGE.md` (`**Novelty.**`) now record wave duplicate `X44-0167-01` (`XV-018`) and AMD twin `X44-0153-01` (`amd/iommu_cmd.c:60`). Verified directly against `R/XV-018/VERIFY.md:5,54-60` and `r44`/`r43` `xen/drivers/passthrough/amd/iommu_cmd.c:60` (`static DEFINE_PER_CPU(uint64_t, poll_slot);`).

### Item 4: `X44-0155-01` (`FACTS-X44-0155-01.md`) — PASS

Both required changes are complete and verified:

1. **Self-contained `Model record`:** Replaced `"with retry turns listed in XL-016/SUMMARY.md"` with `Gemini 4 Neon, with retry turns on Gemini 4 Carbon and Claude Opus 5.5` (verified against `XL-016/SUMMARY.md` and `/srv/lanes/XL-016/out.jsonl`), and added `B4 review / record corrections` (`Gemini 4 Neon / GPT-6.3 Astra`).
2. **Fixed upstream line ranges in `## The code`:**
   - `amd_iommu_suspend()` (`xen/drivers/passthrough/amd/iommu_init.c`): `r44` `1580-1585`, `r43` `1602-1607`, `staging`/`stable-4.22` `1603-1608` (closing brace included), `stable-4.19` `1602-1607` (closing brace included).
   - `disable_iommu()` translation write: `r44` `920-947, write at 941`, `r43` `937-964, write at 958`, `staging`/`stable-4.22` `921-948, write at 942`, `stable-4.19` `937-964, write at 958`.
   - Every line verified directly against `r44`, `r43`, `28bd01fa26`, `59e7e39179`, and `f671f965a5`.

## 5. Regression and optional-polish audit (`X44-0134-01`, `X44-0122-04`, `X44-0343-02`)

Full unified diff against `R/XEN-WAVE-TRIAGE-B4-20261221/` confirmed zero regressions across all three previously accepted leads:

- **`X44-0134-01` (`FACTS-X44-0134-01.md`):** Only two hunks changed, both matching `B4-REV`'s optional polish:
  1. Qubes-patch note now accurately states both queues carry XSA-515 and XSA-523 (`0500-0502`), and `r43` also carries XSA-535, XSA-537, XSA-538, XSA-543, and XSA-552. Verified directly in `/srv/lanes/xenwave/meta/{r44,r43}/patches.tsv` and upstream commits `f463f6d13f` / `d7ddb10382`.
  2. `Model record` split `XF44-0134` (`Gemini 4 Neon and Gemini 4 Carbon, with Claude Opus 5.5 retry turns only in attempt 1`) and `XF44-0137` (`Gemini 4 Neon and Gemini 4 Carbon`) and added `B4 review / record corrections` (`Gemini 4 Neon / GPT-6.3 Astra`). Verified directly against `/srv/lanes/XF44-0134/{attempt-1/,}out.jsonl` (9 errored Opus retry turns in `attempt-1` only) and `/srv/lanes/XF44-0137/{attempt-1/,}out.jsonl` (zero Opus turns).
  3. All cited `r44`/`r43` code lines (`memory.c`, `page_alloc.c`, `asm/mm.h`, `xen/mm.h`) and `XL-014` counts verified intact; `TRIAGE.tsv` and `TRIAGE.md` rows unchanged.
- **`X44-0122-04` (`FACTS-X44-0122-04.md`):** Byte-for-byte identical to `R/XEN-WAVE-TRIAGE-B4-20261221/FACTS-X44-0122-04.md`; `TRIAGE.tsv` and `TRIAGE.md` rows unchanged. All cited `r44`/`r43` code lines (`p2m-pod.c`, `p2m.c`) and `XL-017` numbers verified intact. `Model record` is self-contained with zero deferrals.
- **`X44-0343-02` (`FACTS-X44-0343-02.md`, `TRIAGE.tsv`, `TRIAGE.md`):** Only the optional line-number fixes and the `Model record` review row changed:
  1. `r43` `SC_VERW_IDLE` block corrected `2447-2450` -> `2446-2449`, `staging`/`stable-4.22` updated to `2347-2350` and TAA check to `2413-2419`, `stable-4.19` updated to `2446-2449` and `2511-2517`, and `cpu-policy.c` RTM/`RTM_ALWAYS_ABORT` block updated to `579-583` (`r44`) / `580-584` (`r43`). Every single line verified directly in `r44`, `r43`, `28bd01fa26`, `59e7e39179`, and `f671f965a5`.
  2. `TRIAGE.tsv` (`trees` column) and `TRIAGE.md` (`**Code check.**`) updated consistently.
  3. `Model record` added `B4 review / record corrections` (`Gemini 4 Neon / GPT-6.3 Astra`), zero deferrals.

## 6. `Model record` self-containment check and minor non-blocking notes

A full scan of all 11 files in `R/XEN-WAVE-TRIAGE-B4-FIX-ASTRA/` confirmed zero `"see SUMMARY.md"` or `"listed in ...SUMMARY.md"` deferrals inside any `Model record` table (`FACTS-V-016-02.md`, `FACTS-X44-0122-04.md`, `FACTS-X44-0134-01.md`, `FACTS-X44-0155-01.md`, `FACTS-X44-0343-01.md`, `FACTS-X44-0343-02.md`, and `SUMMARY.md`). `TRIAGE.tsv` has valid 11-column TSV structure on all 8 rows (header + 7 leads).

Three minor non-blocking observations (no changes required):

1. Because `FACTS-X44-0122-04.md` was copied byte-for-byte from `B4-20261221` (matching its brief), its `Model record` table has no `B4 review` row for `Gemini 4 Neon`. It is still fully self-contained for all steps that touched the sheet; a writer lane that wants to list the read-only B4 review in its proof-page step table can include `Gemini 4 Neon` from `SUMMARY.md` or `REVIEW.md`.
2. `TRIAGE.md` line 162 (`## Models`, an internal summary paragraph, not a `Model record` table and not read by writer lanes) names all three B4 models (`Claude Opus 5.5`, `Gemini 4 Neon`, `GPT-6.3 Astra`) and refers to `SUMMARY.md` only for the per-step lane breakdown.
3. `TRIAGE.tsv` row `V-016-02` (`reason` column, untouched from `B4-20261221`) still says `under d->event_lock only` as shorthand; `FACTS-V-016-02.md` (which writer lanes use) accurately names both `pcidevs_lock()` and `write_lock(&d->event_lock)`.

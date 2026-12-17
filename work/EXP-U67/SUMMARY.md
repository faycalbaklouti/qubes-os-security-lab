# EXP-U67 SUMMARY: Xen vCPU Guest-Registered Areas, Remote Updates, and `grant_table.c` Line-by-Line Audit (`4.19.6-9` and `4.22`)

Audited Qubes OS R4.3 `xen-hypervisor-4.19.6-9` (`RELEASE-4.19.6` `54ee7c511a` + all 84 `qubes-vmm-xen` `release4.3` `60777e8` patches), upstream `stable-4.19` (`f671f965a5`), `stable-4.20` (`fd2ecf4e2b`), `RELEASE-4.22.0` (`d45d5687f1`), `stable-4.22` (`59e7e39179`), and `staging` (`bc0508cfb9`).

Every post-XSA-552 guest-registered area path (`vcpu_info`, `runstate`, `time`, `event_fifo`, `XENMAPSPACE_shared_info`, viridian) held up cleanly on `4.19.6-9`, `stable-4.22`, and `staging`. Line-by-line review of `xen/common/grant_table.c` (4,442 lines in `4.19.6-9`), `xen/common/compat/grant_table.c`, `xen/arch/x86/hvm/grant_table.c`, and domain teardown identified **two new candidate findings** (`EXP-U67-01` and `EXP-U67-02`), zero duplicates across Xen XSA 1..552 or our tracker/queue, confirmed `11327-02` is identical to published `XSA-552` (QSB-131), confirmed every grant v2 path is unreachable under Qubes Patch 1015 (`max_grant_version=1`), and documented the grant-to-IOMMU call order for `EXP-U68`.

---

## Ranked Findings

| ID | Kind / Severity (Xen / Qubes) | Component | Boundary Crossed | Config / Precondition | Evidence Tier | Verification Result | Routing |
|---|---|---|---|---|---|---|---|
| `EXP-U67-01` | `sec:mid` (Xen host crash) / `bug:low-mid` (Qubes DoS-only) | `xen/common/grant_table.c:3639-3647` (`_cache_flush`) + `xen/arch/x86/include/asm/flushtlb.h:188-199` + `xen/arch/x86/flushtlb.c:238-297` | Unprivileged PV guest (or compromised PV stubdomain) -> Xen Ring 0 virtual address space | Xen 4.18-4.20 (including Qubes R4.3 `4.19.6-9`, `stable-4.19`, `stable-4.20`); release build requires MFN at unmapped directmap boundary (non-2MiB-aligned E820 RAM end, present on real UEFI hosts); debug build hits unmapped adjacent mapcache slot. Not affected: 4.21+/4.22/staging (`5642a6055c`). | Source analysis + live benign nested-KVM reachability (`aws`, `ksm=0`) + read-only `perf2bm` E820 check (no crash payload executed) | Live benign PV64 `GNTTABOP_cache_flush` returned `rc=0` on `4.19.6-9` release/debug vs `rc=-38` (`-ENOSYS`) on `stable-4.22` & `staging` | Hold for `EXP-U67-ver` (Opus 5.5); then Claude writer drafts patchless bug report to `security@xenproject.org` alone (no embargo, public repo) |
| `EXP-U67-02` | `sec:low` candidate (Xen & Qubes) | `xen/common/domain.c:459-462,1027-1035` (`domain_kill` -> `gnttab_release_mappings`) vs `xen/arch/x86/domain.c:2417-2425` (`pci_release_devices`, `iommu_free_pgtables`) + `tools/libs/light/libxl_pci.c:2328-2352` | Dying PCI-passthrough domain -> granting domain / Xen heap (DMA UAF window across preemptible teardown) | All Xen versions (`4.19.6-9`, `4.22.0`, `stable-4.22`, `staging`, x86 & Arm). Requires `domain_kill()` while a PCI device is still assigned (direct `xc_domain_destroy()`, non-libxl toolstack, or `libxl` after failed `xc_deassign_device()`, whose error `libxl_pci.c:2352` overwrites with `rc=0`). Normal Qubes/libxl shutdown deassigns first. | Source analysis + git history (`b1ee10be5625` / XSA-380 vs `db74dfce1649`) + nested VT-d config check (no DMA UAF exploit executed) | Confirmed identical teardown ordering across all 4 trees and `iommu_hap_pt_share` active on nested `4.19.6-9` | Hold for `EXP-U67-ver` (Opus 5.5); if confirmed security, Claude writer drafts patchless report to `security@xenproject.org` alone (no embargo, public repo); else tracker note |

### Non-Security & Duplicate Dispositions
- `EXP-U67-N01` (tracker note only): Qubes R4.4 `qubes-vmm-xen` `main` (`4.22.0-1`, `9b0525d`) does not yet apply XSA-552 (`stable-4.22` `59e7e39179` has it); aligns with `EXP-U56-N02`.
- `EXP-U67-D01` (duplicate): `11327-02` (`vcpu-time-area-race`) is confirmed identical to published `XSA-552` (QSB-131, 2026-12-15 19:21 UTC). Already marked superseded/withdrawn in `JUDGE-QUEUE/held/XKe2e2-xen-02-vcpu-time-remote-update.md` and must not be mailed.
- `EXP-U67-D02` (duplicate): `XSA-520` refcount leak in `_cache_flush()` (`grant_table.c:3619`) is absent from R4.3 `4.19.6-9` (fixed on `stable-4.19` `3fce8895d9`), already rated `No` by Qubes (`qubes-xsa-tracker-verdicts.txt`) and recorded in `EXP-U24-03`. Backporting `5642a6055c` for `EXP-U67-01` would eliminate it as well.
- `EXP-U67-D03` (duplicate): `get_paged_frame()` debug-only `ASSERT_UNREACHABLE()` on `p2m_mmio_direct` (`11327-09`; release returns `GNTST_bad_page`).
- `EXP-U67-D04` (duplicate): PV `GNTTABOP_transfer` M2P race (`h10-02` / Advisory 22; blocked for HVM/PVH callers).

---

## QSB-131 / XSA-552 Verification & Clean Surfaces Summary

- **Byte-for-byte patch match:** `qubes-vmm-xen` `release4.3` `0513-xsa552-4.19-1.patch` (SHA-256 `5f913fa2ab3f810f6da42c75988c8360c5bc6c36b3067567d919b296a32a800a`) and `0514-xsa552-4.19-2.patch` (SHA-256 `0b5fec45236ed7e848be5dddf4462c5f48a31a903651aea05fc4d99f243d9a17`) match `xenbits.xen.org/xsa/xsa552/xsa552-4.19-{1,2}.patch` byte-for-byte and are functionally identical to `stable-4.19` (`b9ac2a990a`, `f671f965a5`), `stable-4.22` (`a00279bc19`, `59e7e39179`), and `staging` (`0f55dac2b9`, `63ff34b475`).
- **Guest areas & remote writers:** Every function in Scope 2 (`map_guest_area`, `unmap_guest_area`, `vcpu_info`, `runstate`, `time`, `compat_vcpu_op`, `event_fifo.c`, `XENMAPSPACE_shared_info`, `viridian`) audited with per-function verdicts in `covered-clean.md` section 2.
- **Grant tables & compat paths:** All `GNTTABOP_*` handlers in `xen/common/grant_table.c`, `xen/common/compat/grant_table.c`, `xen/arch/x86/hvm/grant_table.c`, and `hvm_grant_table_op` audited line-by-line in `covered-clean.md` section 3.1.
- **Grant v2 unreachability:** Confirmed all 7 v2-only paths are unreachable under Qubes Patch 1015 (`max_grant_version=1`) in `covered-clean.md` section 3.2 and verified live (`set_version(2)` -> `-38/-ENOSYS`, `add_to_physmap(status)` -> `-22/-EINVAL`, `get_status_frames(1)` -> `status=-1`).
- **EXP-U68 IOMMU handoff:** Full PV and HVM/PVH grant map/unmap/teardown IOMMU call order documented in `covered-clean.md` section 3.3 (including an extra note for `EXP-U68`: on PV `unmap_common` line 1577/1579, an `iommu_legacy_unmap()` error sets `GNTST_general_error` while leaving `op->done` non-zero, so `unmap_common_complete()` still drops `put_page_type`/`put_page`).

---

## Live Benign Nested Xen Verification (`aws`, `boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, `ksm=0`)

| Xen Build | Build ID | Mode | XSA-552 Remote (`vcpu=1`) | Grant v2 | `GNTTABOP_cache_flush` (aligned) | Log |
|---|---|---|---|---|---|---|
| R4.3 `4.19.6-9` release (`debug=n`) | `975d0bc1a5cf6fcf154a5e4967a019885444b1f6` | PV dom0 (`boot_id=3dea96fc...`) + `hvm64`/`hvm32`/`pv64` + direct PV64 | `-18` (`-EXDEV`) | blocked (`-38`/`-22`/`-1`) | **`rc=0`** (reachable) | `nested/run-4.19.6-9-release/serial.log` |
| R4.3 `4.19.6-9` debug (`debug=y`) | `0170220af689a388f8f5a3fc6ccf0414268597dd` | PV dom0 (`boot_id=66a2e1a9...`) + `hvm64`/`hvm32`/`pv64` | `-18` (`-EXDEV`) | blocked (`-38`/`-22`/`-1`) | **`rc=0`** (reachable) | `nested/run-4.19.6-9-debug/serial.log` |
| `stable-4.22` (`59e7e39179`, `debug=n`) | `890ef68729800276824aa0cb203a67a0c35b1cdd` | Direct PV64 | `-18` (`-EXDEV`) | upstream default (`v2`) | **`rc=-38`** (`-ENOSYS`) | `nested/run-stable-4.22-release-directpv64/serial.log` |
| `staging` (`bc0508cfb9`, `debug=n`) | `19242c398c6482f316e147334e8ea3f01ee7ff01` | Direct PV64 | `-18` (`-EXDEV`) | upstream default (`v2`) | **`rc=-38`** (`-ENOSYS`) | `nested/run-staging-release-directpv64/serial.log` |

Bare-metal hosts `perf2bm` (`boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`, `ksm=0`) and `perf3bm` (`boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `ksm=0`) were checked read-only and still run `xen-hypervisor-4.19.6-7.fc41.x86_64` while `LAB-HOST-UPDATE-20261217` waits for a quiet window. No bare-metal locks were taken and no state was modified; all `4.19.6-9` and `4.22` live invariant runs ran cleanly on nested KVM on `aws` (`ksm=0`).

---

## Duplicate Checks, Skills, Style-Check & Verifier Handoff

- **Duplicates:** Checked live `https://xenbits.xen.org/xsa/` (550 advisories through `XSA-552`, 2026-12-17), `/srv/qubes-lab/tracker/docs/submissions.md`, `advisories/`, `verification/xen-recheck-2026-12-12/`, `JUDGE-QUEUE/{items,claimed,done,held}`, and `GITHUB-SNAPSHOT/INDEX.json`. Zero duplicates for `EXP-U67-01` or `EXP-U67-02`.
- **Skills & guides loaded:** `qubes-code-quality`, `qubes-description-quality`, `clear-human-communication`, `qubes-vmm-xen`, `xen` (initial 01:58Z, reloaded post-compaction 03:09Z; recorded in `NOTES.md`).
- **Gemini writer restriction (14 & 16 Dec):** No submitted patches, no user-facing `proof-for-publish/` README, no upstream mail prose, and no `JUDGE-QUEUE` items were written in this lane. Internal specs (`PATCH-SPEC.md`, `PROSE-SPEC.md`, `UPSTREAM-REPORT-SPEC.md`) are prepared for the independent Claude Opus 5.5 verifier (`EXP-U67-ver`) and a subsequent Claude writer lane.
- **`style-check` note:** Checked internal lane reports with `~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue`; results recorded in `NOTES.md` (any internal-lane flags are required `EXP-RULES.md` provenance fields such as lane IDs, hostnames, KSM state, and model records; public text will be authored by a Claude writer lane and style-checked clean before queueing).
- **For `EXP-U67-ver` (Claude Opus 5.5, 100% independent):**
  - Prebuilt Xen binaries (`builds/xen-{4.19.6-9,stable-4.22,staging}-{release,debug}/xen.gz`), source worktrees (`src/wt-*`), dom0 kernel/toolstack (`dom0-bundle/`), XTF (`src/xtf/`), and nested run logs (`nested/run-*/serial.log`) are preserved in `/srv/qubes-lab/runs/completion-20261212/EXP-U67/` on `aws` so every check can be re-run directly.
  - Key questions for independent verification: (1) confirm `EXP-U67-01` release/debug behavior and whether to route to `security@xenproject.org` (Xen 4.19/4.20 still supported); (2) adjudicate `EXP-U67-02` reachability and security classification under Xen's threat model (`domain_kill` with assigned PCI device + `libxl_pci.c:2352` swallowed error).

## Models Used (measured from session transcript)
- Source audit, Xen/XTF builds, benign nested-KVM runs, duplicate/XSA checks, and internal reports/specs: `ai-gateway/gemini/gemini-4-neon` (primary; 60+ completed assistant turns, 1 errored) and `ai-gateway/gemini/gemini-4-carbon` (18 completed assistant turns, 1 errored during transient retry fallback). One retry attempt on `ai-gateway-anthropic/claude-opus-5-5` failed immediately with HTTP 404 (`NOT_FOUND`, 0 tokens generated).
- Submitted patches / user-facing proof README / upstream mail prose: none authored in this lane (handed off to Claude Opus 5.5 verifier + Claude writer lane).

## Cleanup
- All temporary QEMU processes verified exited (`0` running) and all temporary `boot.iso` / `iso/` staging directories deleted on `aws` (`nested/`).
- No GitHub issues/PRs/comments posted, no mails sent, no tracker commits made, no Matrix posts, no `JUDGE-QUEUE` items created, no bare-metal hosts modified.

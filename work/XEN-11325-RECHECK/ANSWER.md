**Verdict (as of 2026-12-15 12:43 UTC):** **Neither bug is fixed by Xen.**
- **`QubesOS/qubes-issues#11325`** (legacy ioreq GFN P2M re-insertion after `XENMEM_decrease_reservation`): **NOT FIXED** by any of the 8 advisories unembargoed today (XSA-533, XSA-534, XSA-536–XSA-541), any prior XSA (XSA-1..551), or any commit in `xen.git` (`staging` `217b999d4264`, `master` `3ddf525d3708`, `staging-4.22` `1d52afd7cac4`, `staging-4.21` `2e40b1f2c8e3`, `staging-4.20`/`stable-4.20` `363053a414b0`, `staging-4.19`/`stable-4.19` `43da705865dd`).
- **Separate `ioreq_server_alloc_pages()` `-EPERM` bug (`EXP-U19-01`)**: **NOT FIXED** by any published XSA or any commit in `xen.git` across all checked branches.
- **Still-embargoed XSAs:** None listed on `https://xenbits.xen.org/xsa/` or `xsa.json` as of `2026-12-15 12:41 UTC`.
- **Qubes OS packaging:** None of today's 8 XSA patches has landed in `QubesOS/qubes-vmm-xen` (`release4.3` `9a0e6ec386ae`, `main` `9b0525df4bcc`) or R4.3 `current-testing` / `security-testing` (`xen-hypervisor-4.19.6-7.fc41.x86_64.rpm`).

---

## 1. Prior check, issue state, and internal records

Checked on `aws` (`/srv/qubes-lab/runs/completion-20261212/`) and live via GitHub API on `2026-12-15 12:42 UTC`:

- **Prior check (`XEN-11325-CHECK/ANSWER.md`, `2026-12-14 18:13 UTC`):** Concluded `#11325` was not fixed upstream as of `xen.git` `staging`/`master` `8deb1ca947a0` and XSA-1..551, while flagging that XSA-533, XSA-534, and XSA-536–XSA-541 were embargoed until `2026-12-15 12:00 UTC`.
- **`QubesOS/qubes-issues#11325`** (snapshot `GITHUB-SNAPSHOT/QubesOS__qubes-issues__11325.json` + live REST read `2026-12-15`):
  - State: `open`, 0 comments, created `2026-12-02T13:53:37Z`, last updated `2026-12-14T04:37:12Z`.
  - Title: `xen-hypervisor: ioreq legacy GFN P2M re-insertion after XENMEM_decrease_reservation leaves freed host page mapped R/W [sec:high]`.
  - Labels: `C: Xen`, `P: default`, `needs diagnosis`, `affects-4.3`.
- **`QubesOS/qubes-vmm-xen#227` and `#228`** (live REST reads `2026-12-15`):
  - `#227`: `closed` (not merged), created `2026-12-10T11:12:51Z`, closed `2026-12-10T11:29:00Z`, 1 comment (`@marmarek`: *"For stuff like this, we will apply the official patch when available."*). Unchanged.
  - `#228`: `closed` (not merged), created `2026-12-11T21:33:18Z`, closed `2026-12-12T07:08:33Z`, 1 comment (`@faycalbaklouti` closed it as an accidental duplicate of `#227`). Unchanged.
- **`XEN-11325-RFC`** (`XEN-11325-RFC/XEN-11325-RFC.json`, `SUMMARY.md`, `mail.txt`, `send-command.txt`, `JUDGE-QUEUE/items/XEN-11325-RFC.json`, updated `2026-12-15T10:28:51Z`, council round 3 clean):
  - Queued (`not_before: 2026-12-15T13:00:00Z`) to send a three-sentence, patchless reply to `security@xenproject.org` (threaded under our `2026-12-10 03:21:11 UTC` mail) stating that the ioreq P2M bug is public (`QubesOS/qubes-issues#11325` and `xen-devel` `msg00877`) and no embargo is requested.
  - `send-command.txt` step 0 gates on checking the `2026-12-15 12:00 UTC` XSA release; steps 1–3 gate on reading our 2 Dec and 10 Dec Sent mails and Inbox (holding as duplicate if either already stated the bug is public); step 4 gates on checking `msg00877.html` for follow-ups.
- **`EXP-U19-ver` (`EXP-U19-01`, `ioreq_server_alloc_pages()` `-EPERM` bug)** (`EXP-U19-ver/SUMMARY.md`, `patches/01-xen-ioreq-alloc-pages-free-gfn.patch`, `JUDGE-QUEUE/items/EXP-U19-ver-01-ioreq-alloc-pages-rfc.json`, `JUDGE-QUEUE/held/EXP-U19-ver-01-ioreq-alloc-pages-rfc.md`):
  - Root cause: after `XEN_DMOP_get_ioreq_server_info` maps a legacy guest GFN onto `s->ioreq`, calling `XENMEM_acquire_resource` invokes `ioreq_server_alloc_pages()`, where `ioreq_server_alloc_mfn(s, false)` returns `-EPERM` (`!gfn_eq(iorp->gfn, INVALID_GFN)`), and `ioreq_server_alloc_pages()` unconditionally executes `if ( rc ) ioreq_server_free_mfn(s, false);`, calling `put_page_alloc_ref()` + `put_page_and_type()` on the guest RAM page while its GFN remains mapped R/W in the target HVM's P2M and IOMMU.
  - Live-verified pre/post fix on nested Xen `staging` (`fd1959f8f6f5`) on `2026-12-13`; proof published at tracker commit `c40f8c49fbfd2232868d1df33b7c44aa9994b73e` (`proofs/xenproject__xen__ioreq-alloc-pages-free-gfn/README.md`).
  - Held on `2026-12-14 14:17 UTC` by `JQ-MAIL-REPLIES-20261214` (not sent; claim directory still in `JUDGE-QUEUE/claimed/EXP-U19-ver-01-ioreq-alloc-pages-rfc`) because Xen's `AGENTS.md` §5.1 / `SUPPORT.md` classifies stubdom-privileged triggers over a target domain as non-security public bugs (though `[sec:high]` under Qubes OS's stubdomain isolation threat model), and because the patch and kit text were Gemini-authored.

---

## 2. Newly published XSAs (2026-12-15 12:00 UTC) and embargo check

Fetched `https://xenbits.xen.org/xsa/` and `https://xenbits.xen.org/xsa/xsa.json` on `2026-12-15 12:38–12:41 UTC` (HTTP `Date: Tue, 15 Dec 2026 12:41:04 GMT`).

- **Total published advisories in `xsa.json`:** 549 entries; highest number is `XSA-551` (`2026-12-11 20:41 UTC`).
- **Still-embargoed advisories:** **None listed.** All 8 previously embargoed advisories (`XSA-533`, `XSA-534`, `XSA-536`–`XSA-541`) published at `2026-12-15 12:00 UTC`. The only missing integers in `1..551` are historical unassigned/skipped numbers `257` and `381`. No `XSA-552+` entries or future embargo dates appear on the page.

Every advisory and all 12 attached patch files published on `2026-12-15` were read directly:

| XSA | CVE | Public / Updated (UTC) | Title | Affected Xen versions | Files touched by XSA patch(es) | `xen.git` `staging` SHA | Fixes `#11325` or `-EPERM`? |
|---|---|---|---|---|---|---|---|
| **XSA-533** | CVE-2026-119785 | 12:00 / 12:03 (v2) | Xenstore-stubdom: UB in xen-9pfsd can break live update | Xen >= 4.21 (C xenstore stubdom) | `tools/9pfsd/io.c` | `7676fb0` | **No** (`memcpy` overlap in 9pfsd). |
| **XSA-534** | CVE-2026-142561 | 12:00 / 12:03 (v2) | x86: XPTI protection incomplete | All Xen (Intel, RAM > 3.5/5 TiB, 64-bit PV) | `xen/arch/x86/domain.c`, `asm/domain.h`, `asm/processor.h`, `pv/domain.c`, `smpboot.c` | `49aba11` | **No** (XPTI per-CPU root L3 / GDT-LDT map-cache hiding). |
| **XSA-536** | CVE-2026-119784 | 12:00 / 12:03 (v2) | init-dom0less: Xenstore entries written with wrong permissions | Xen >= 4.17 (Arm dom0less only) | `tools/helpers/init-dom0less.c` | `6bf3f89` | **No** (Arm dom0less Xenstore owner permissions). |
| **XSA-537** | CVE-2026-119786 | 12:00 / 12:03 (v2) | x86: Incorrect IOMMU flushing in `XENMEM_add_to_physmap` and `XEN_DMOP_relocate_memory` | Xen >= 4.12 (x86 HVM/PVH with PCI passthrough) | `xen/common/memory.c` | `1de334a` | **No** (forces `iommu_iotlb_flush_all()` in `xenmem_add_to_physmap()`; does not touch `guest_remove_page()` or `ioreq`). |
| **XSA-538** | CVE-2026-119787 | 12:00 / 12:03 (v2) | x86/NPT: use-after-free due to GFN truncation | All Xen (x86 AMD/Hygon HVM/PVH) | `xen/arch/x86/mm/p2m-pt.c` | `366ad19` | **No** (3-line GFN upper-bits bounds check in `p2m_pt_set_entry()`; unrelated to ioreq). |
| **XSA-539** | CVE-2026-119788 | 12:00 / 12:03 (v2) | libxl: OoB write in `libxl__ms_vm_genid_set()` | Xen >= 4.5 (x86 HVM with `ms_vm_genid="generate"`) | `tools/libs/light/libxl_genid.c` | `1c8c7a3` | **No** (libxl VM Generation ID page-boundary map). |
| **XSA-540** | CVE-2026-142560 | 12:00 / 12:03 (v2) | x86: use-after-free of grant table v2 status frames | Xen >= 4.11 (or >= 4.6 w/ XSA-255; x86 gnttab v2) | `xen/arch/arm/mm.c`, `xen/arch/x86/mm/p2m.c`, `xen/common/grant_table.c`, `xen/include/xen/grant_table.h` | `d2cb35d` | **No** (keeps grant v2 status frames for domain lifetime; touches `p2m.c` only for `gnttab_map_frame_begin` cleanup). |
| **XSA-541** | CVE-2026-142562 | 12:00 / 12:22 (v3) | Arm: incorrect unmap of grants | Xen >= 4.3 (Arm only) | `xen/arch/arm/mm.c` | `217b999` | **No** (Arm `replace_grant_host_mapping()` GFN validation). |

---

## 3. Upstream `xen.git` branches, direct source verification, and `xen-devel`

### 3.1 `xen.git` branch heads (fetched live from `https://xenbits.xenproject.org/git-http/xen.git` at `2026-12-15 12:43 UTC`)

| Branch | Tip SHA | Commit timestamp | Today's XSA commits present? |
|---|---|---|---|
| `staging` | `217b999d4264f412794ad3712332cd0b6a567434` | `2026-12-15T12:16:41+00:00` | Yes (all 8: `7676fb0`..`217b999`) |
| `master` | `3ddf525d37082e26148f4413f1445a0eab0b18a0` | `2026-12-15T09:06:52+01:00` | Not yet (pre-XSA `x86emul` tip) |
| `staging-4.22` | `1d52afd7cac4b767954fe547aeab928dfdd469bc` | `2026-12-15T12:24:37+00:00` | Yes (all 8: `c932ee6`..`1d52afd`) |
| `stable-4.22` | `0de4c39a865c09a6d3abaefcd7424434cd238065` | `2026-12-11T20:47:01+00:00` | Not yet |
| `staging-4.21` | `2e40b1f2c8e3b3fa27423b3ba7bd40f7efe7cecf` | `2026-12-15T12:35:22+00:00` | Yes (all 8: `0a198e2`..`2e40b1f`) |
| `stable-4.21` | `ae2d744193112cd84ad8ebb35b26ca48f707788b` | `2026-12-11T20:47:28+00:00` | Not yet |
| `staging-4.20` / `stable-4.20` | `363053a414b0ef32d4ea1eb689f824c94b6fb061` | `2026-12-11T20:47:47+00:00` | Not yet |
| `staging-4.19` / `stable-4.19` | `43da705865dda30f7edc7ed76710388f5d729e11` | `2026-12-11T20:47:57+00:00` | Not yet |

### 3.2 Commits since `2026-12-14` and since `2026-11-25` touching `ioreq` / `memory.c` / `p2m*`

- **All commits since `2026-12-14 00:00 UTC` on `staging` (`94873e1`..`217b999`, 22 commits):**
  - 8 XSA commits on `2026-12-15 12:16:41 UTC` (`7676fb0`, `49aba11`, `6bf3f89`, `1de334a`, `366ad19`, `1c8c7a3`, `d2cb35d`, `217b999`) — none touches `ioreq`.
  - 14 non-XSA commits (`94873e1`..`3ddf525`): XSM domain hooks, Jan's email update, RISC-V Smaia, x86 E820, x86emul (MOVNTI/RDTSCP/ARPL/PREFETCH/0F 18/VPSH*/VPACK*), Arm vPMU, imx-lpuart, and `_xrealloc()` alignment (`4be2a06`). None touches `ioreq`, `guest_remove_page()`, or legacy ioreq P2M handling.
- **All commits since `2026-11-25` touching `xen/common/ioreq.c`, `xen/arch/x86/hvm/ioreq.c`, `xen/common/memory.c`, or `xen/arch/x86/mm/p2m*.c`:**
  - Today's three XSA commits on `staging` (`1de334a` XSA-537, `366ad19` XSA-538, `d2cb35d` XSA-540) — none fixes either bug (table above).
  - Prior commits already analyzed in `XEN-11325-CHECK/ANSWER.md` (`1c07278` special-page check in `guest_remove_page()`, `fefe968` `ioreq: avoid insufficiently set up servers`, `4565af2` special p2m entries, `6019959`/`a644c78`/`768deeb` XSA-535) — none fixes `#11325` or `EXP-U19-01`.

### 3.3 Direct source inspection on `staging` (`217b999d4264`) and `stable-4.19` (`43da705865dd`)

Blob hashes confirm zero changes to either ioreq source file across all branches:
- `xen/common/ioreq.c`: `727187c12f44536bf33ea046bd23d94775a5fde5` (`staging`, `master`, `4.22`, `4.21`, `4.20`), `f5fd30ce12424333da4f33cf5f737cf68bc83a60` (`4.19`).
- `xen/arch/x86/hvm/ioreq.c`: `a5fa97e149ba350d237484d9ee8b84f0af5d38ff` (`staging`, `master`, `4.22`, `4.21`), `c1c9da819d1334db6fb346d9c93de3fe3483e02c` (`4.20`), `549e652657f9133e17345023395b63169d2de17d` (`4.19`).

Verified verbatim on `staging` HEAD (`217b999d4264`) and `stable-4.19` HEAD (`43da705865dd`):
1. **`#11325` still present:**
   - `ioreq_server_get_info()` (`xen/common/ioreq.c:745-789`, `stable-4.19:744-788`) still does not reject `arch_ioreq_server_map_pages(s)` when `s->enabled` is already `true`.
   - `ioreq_server_enable()` (`xen/common/ioreq.c:539-559`) still enables servers with `iorp->gfn == INVALID_GFN`, where `hvm_remove_ioreq_gfn()` (`xen/arch/x86/hvm/ioreq.c:174-185`, `stable-4.19:171-182`) returns immediately without removing any P2M entry.
   - `hvm_add_ioreq_gfn()` (`xen/arch/x86/hvm/ioreq.c:187-203`, `stable-4.19:184-200`) still unconditionally calls `p2m_add_page(d, iorp->gfn, page_to_mfn(iorp->page), 0, p2m_ram_rw)` without checking whether `hvm_remove_ioreq_gfn()` actually removed the entry or whether `PGC_allocated` is still set.
2. **`ioreq_server_alloc_pages()` `-EPERM` bug (`EXP-U19-01`) still present:**
   - `ioreq_server_alloc_mfn()` (`xen/common/ioreq.c:261-277`) returns `-EPERM` when `iorp->page` is set and `!gfn_eq(iorp->gfn, INVALID_GFN)`.
   - `ioreq_server_alloc_pages()` (`xen/common/ioreq.c:467-480`, identical line numbers on `staging` and `stable-4.19`) still runs:
     ```c
     rc = ioreq_server_alloc_mfn(s, false);

     if ( !rc && (s->bufioreq_handling != HVM_IOREQSRV_BUFIOREQ_OFF) )
         rc = ioreq_server_alloc_mfn(s, true);

     if ( rc )
         ioreq_server_free_mfn(s, false);
     ```
   - `ioreq_server_free_mfn()` (`xen/common/ioreq.c:309-324`) still clears `iorp->page`/`iorp->va` and calls `put_page_alloc_ref(page); put_page_and_type(page);` without checking `gfn_eq(iorp->gfn, INVALID_GFN)`.

### 3.4 `xen-devel` mailing list and `lore.kernel.org` (`2026-12-15 12:41 UTC`)

- `https://lists.xenproject.org/archives/html/xen-devel/2026-12/` (1,161 archived messages through `msg01160.html` — `Xen Security Advisory 541 v3`) and `https://lore.kernel.org/xen-devel/?q=d:20261215` (73 posts today through `12:34 UTC`):
  - Today's posts are the 8 XSA v2/v3 announcements (`msg01148`–`msg01155`, `msg01160`) plus unrelated upstream threads (Arm physmap batching v7, RISC-V `udelay()`, Arm `VCPUOP_register_runstate_phys_area`, x86emul, imx-lpuart, ECLAIR, Arm vSMMUv3/vITS).
  - Our 11 Dec `[RFC PATCH] x86/ioreq: prevent mapping freed page into guest P2M` (`msg00877.html`) still has **zero follow-ups** (verified on both `msg00877.html` and `threads.html`).
  - Searching `lore.kernel.org/xen-devel/` for `ioreq` since `2026-11-25` and for `ioreq_server_alloc_pages` (all time) shows zero new posts or patches for either bug (only our `msg00877` on 11 Dec and Jan Beulich's unrelated `fefe968` patch on 9 Dec; `ioreq_server_alloc_pages` last appeared in 2021).

---

## 4. Qubes OS packaging and testing builds (`2026-12-15 12:42 UTC`)

No patch from today's 8 newly published XSAs (nor any ioreq fix) has landed in Qubes OS repositories or testing builds yet:

- **`QubesOS/qubes-vmm-xen` branches:**
  - `release4.3`: `9a0e6ec386ae5e0960a63c665147bf8c67abe0b7` (`2026-12-04T04:38:32Z`, `version 4.19.6-7`; latest XSA applied is `XSA-543` in `99881cb91371`).
  - `main`: `9b0525df4bcc56954bce94730ff4021fa9b9393a` (`2026-12-08T03:32:10Z`, `archlinux: adjust build deps: iasl->acpica`; Xen `4.22.0-1` base, latest XSA applied is `XSA-523`).
  - `release4.2`: `e23db720c83a525785e1af02e4983f11f20ee2bc` (no new commits).
  - Open PRs on `QubesOS/qubes-vmm-xen`: `#226`, `#224`, `#223` only; no PRs for today's XSAs or `#11325`.
- **Qubes R4.3 `dom0/fc41` RPM repositories (`yum.qubes-os.org`, `2026-12-15 12:42:58 GMT`):**
  - `r4.3/current`: latest `xen-hypervisor-4.19.6-5.fc41.x86_64.rpm` (`17-Nov-2026`).
  - `r4.3/current-testing`: latest `xen-hypervisor-4.19.6-7.fc41.x86_64.rpm` (`04-Dec-2026 04:47`).
  - `r4.3/security-testing`: latest `xen-hypervisor-4.19.6-7.fc41.x86_64.rpm` (`04-Dec-2026 04:47`).
- **`QubesOS/updates-status` and `QubesOS/qubes-secpack`:**
  - Latest `vmm-xen` update-status issue is `#7076` (`vmm-xen v4.19.6-7 (r4.3)`, updated `2026-12-10T14:30:18Z`); no `4.19.6-8` build is listed yet.
  - Latest `qubes-secpack` commit is `808dbca88743` (`2026-12-11T18:24:58Z`, `QSB-129: sign`); no QSB yet for today's XSAs (`XSA-537`, `XSA-538`, `XSA-540`, and conditionally `XSA-534`/`XSA-539` affect Xen 4.19 x86_64, so a Qubes Xen update will likely follow once Qubes packages those official patches).

---

## 5. Implications and recommended follow-up

1. **`QubesOS/qubes-issues#11325`:** Keep open as-is. It remains unfixed upstream in Xen and in Qubes `4.19.6-7`, and none of today's XSAs supersedes it. No comment or edit is needed on `#11325` right now.
2. **`QubesOS/qubes-vmm-xen#227` and `#228`:** Leave closed; do not open another `qubes-vmm-xen` PR (per `@marmarek` on `#227`: Qubes will package the official upstream Xen fix once available).
3. **Queued `XEN-11325-RFC` (`JUDGE-QUEUE/items/XEN-11325-RFC.json`, `not_before: 2026-12-15T13:00:00Z`):**
   - `send-command.txt` **step 0 is cleared**: all 8 previously embargoed XSAs are public and none covers `#11325` or touches ioreq/legacy-GFN teardown; no embargoed XSAs remain listed.
   - `send-command.txt` **step 4 is clear as of `12:41 UTC`** (`msg00877.html` still has zero follow-ups; re-verify once at execution time).
   - After `2026-12-15T13:00:00Z`, the mail judge can run `send-command.txt` steps 1–6 against the mailbox: if our `2026-12-02` or `2026-12-10` Sent mail to `security@xenproject.org` already states the bug is public (expected per the 9 Dec draft), hold cleanly under step 3 with the exact quote; otherwise send the prepared patchless 3-sentence reply (`mail.txt`), which already complies with Stefano Stabellini's 15 Dec no-patch rule for Xen lists.
4. **Separate `ioreq_server_alloc_pages()` `-EPERM` bug (`EXP-U19-01`, `JUDGE-QUEUE/held/EXP-U19-ver-01-ioreq-alloc-pages-rfc.md`):**
   - Still unfixed upstream and still unreported on `xen-devel` and `QubesOS/qubes-issues`.
   - Do **not** release the existing held `EXP-U19-ver-01` `[RFC PATCH]` kit as-is: besides the prior hold reasons (Gemini-authored patch/text and Xen's `SUPPORT.md` classifying stubdom-privileged triggers over a target domain as non-security bugs), Stefano Stabellini confirmed on `2026-12-15` that Xen lists cannot accept anonymous patches without a real-name DCO `Signed-off-by:` and asked for patchless bug reports instead.
   - If the orchestrator wants this verified Qubes-threat-model `[sec:high]` bug reported upstream (independent of `#11325`), queue a fresh non-Gemini writer lane + submission council for:
     - a **patchless bug report** to `xen-devel` (description, reproducer, `xen/common/ioreq.c:ioreq_server_alloc_pages()`, what the fix must do in words, and proof permalink `c40f8c49fbfd`), and/or
     - a `QubesOS/qubes-issues` security bug report (stating Qubes stubdomain security grounds `[sec:high]`, with no `qubes-vmm-xen` PR per `#227`).

---

## 6. Model provenance

- Initial lane startup/prefetches began on `openai/gpt-6.3-astra` (`high`), which encountered a provider refusal mid-turn.
- Full verification of all 8 newly published XSAs (advisories + all 12 patches), embargo completeness check, `xen.git` branch/commit/source verification across all branches, `xen-devel`/`lore` archive checks, Qubes packaging and RPM repo verification, verdict analysis, and this internal lane report (`ANSWER.md` and `STATUS`) were performed by `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`, via refusal fallback). Nothing was posted, commented, pushed, or mailed.

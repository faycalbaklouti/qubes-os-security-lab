Not fixed upstream as of 2026-12-14 18:13 UTC (checked `xen.git` `staging`/`master` `8deb1ca947a0`, `stable-4.17`..`stable-4.22`, published XSA-1..551, and `xen-devel` through 2026-12-14 17:32 UTC; eight advisories — XSA-533, XSA-534, and XSA-536..541 — remain embargoed until 2026-12-15 12:00 UTC and their contents are not public).

## 1. Issue #11325, tracker proof, and related Qubes PRs

- **Issue `QubesOS/qubes-issues#11325`** (snapshot `/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/QubesOS__qubes-issues__11325.json`, refreshed `2026-12-14T18:11:55Z`):
  - State: `OPEN`, 0 comments, created `2026-12-02T13:53:37Z`, last updated `2026-12-14T04:37:12Z` (in-place edit adding security grounds).
  - Labels: `C: Xen`, `P: default`, `needs diagnosis`, `affects-4.3`.
  - Root cause (confirmed against tracker advisory `advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md`, live pre-fix `traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt`, live post-fix `traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt`, and `patches/verified/xen-upstream-staging/staging-01-ioreq-p2m-uaf.diff`):
    1. A device-model stubdomain (`XSM_DM_PRIV`, e.g. `sys-usb-dm` / `sys-net-dm`) calls `XEN_DMOP_create_ioreq_server`.
    2. It enables the server via `XEN_DMOP_set_ioreq_server_state(enabled=1)` while `iorp->gfn == INVALID_GFN`, so `hvm_remove_ioreq_gfn()` returns immediately without removing any P2M entry and `s->enabled` becomes `true`.
    3. It calls `XEN_DMOP_get_ioreq_server_info`, which calls `arch_ioreq_server_map_pages()` -> `hvm_map_ioreq_gfn()` -> `prepare_ring_for_helper()`, mapping a legacy ioreq GFN (`0xfeff0`, ordinary guest RAM) onto the already-enabled server (`count_info = PGC_allocated | 2`) while leaving `0xfeff0` mapped `p2m_ram_rw` in the guest P2M.
    4. `XENMEM_decrease_reservation(0xfeff0)` calls `guest_remove_page()`, which removes `0xfeff0` from P2M and calls `put_page_alloc_ref()`, clearing `PGC_allocated` and dropping `count_info` `2 -> 1`.
    5. `XEN_DMOP_destroy_ioreq_server` calls `ioreq_server_disable()` -> `hvm_add_ioreq_gfn()`, which unconditionally calls `p2m_add_page(d, iorp->gfn, page_to_mfn(iorp->page), 0, p2m_ram_rw)` despite `PGC_allocated == 0` and despite `hvm_remove_ioreq_gfn()` never having removed the entry. `ioreq_server_deinit()` -> `hvm_unmap_ioreq_gfn()` -> `destroy_ring_for_helper()` then calls `put_page_and_type()`, dropping `count_info` `1 -> 0` and returning the page to Xen's domheap (`free_domheap_page()`) while `0xfeff0` remains mapped read/write in the target HVM's EPT/NPT and IOMMU tables.
  - Note: a separate ioreq bug documented in `proofs/xenproject__xen__ioreq-alloc-pages-free-gfn/` (`ioreq_server_alloc_pages()` freeing a legacy GFN page on `-EPERM` when `XENMEM_acquire_resource` follows `get_info`) is an independent code path, not `#11325`.

- **PR `QubesOS/qubes-vmm-xen#227`** (checked via GitHub API and `.patch` on 2026-12-14):
  - Title: `Add fix for a freed legacy ioreq page left in the p2m` (commit `ab339a376054`, against `QubesOS:main`).
  - Changes: adds `0520-x86-hvm-ioreq-do-not-re-insert-a-freed-legacy-ioreq-page.patch` and wires `Patch0520` into `xen.spec.in` (rejects late legacy GFN mapping in `ioreq_server_get_info()` when `s->enabled`, verifies `p2m_is_ram` + MFN match + `PGC_allocated` under `get_gfn_query()` in `hvm_remove_ioreq_gfn()`, tracks `iorp->p2m_removed`, and gates `p2m_add_page()` in `hvm_add_ioreq_gfn()` on `iorp->p2m_removed` and `PGC_allocated`).
  - State: **CLOSED (not merged)**, created `2026-12-10T11:12:51Z`, closed `2026-12-10T11:29:00Z`.
  - Comments (1 total, 0 reviews): `@marmarek` (`2026-12-10T11:29:00Z`): *"For stuff like this, we will apply the official patch when available."*

- **PR `QubesOS/qubes-vmm-xen#228`** (checked via GitHub API and `.patch` on 2026-12-14):
  - Title: `x86/ioreq: prevent mapping freed page into guest P2M` (commit `6aaaae808e7a`, against `QubesOS:main`).
  - Changes: identical Xen patch renumbered as `0631-x86-ioreq-prevent-mapping-freed-page-into-guest-P2M.patch` in `xen.spec.in`.
  - State: **CLOSED (not merged)**, created `2026-12-11T21:33:18Z`, closed `2026-12-12T07:08:33Z`.
  - Comments (1 total, 0 reviews): `@faycalbaklouti` (`2026-12-12T07:08:32Z`) closed it as an accidental duplicate of `#227` with an apology, citing `@marmarek`'s decision on `#227`.

## 2. Upstream Xen (`xen.git`) check since 2026-11-25

Cloned `https://xenbits.xenproject.org/git-http/xen.git` on `2026-12-14`:

| Branch | Tip commit | Commit date |
|---|---|---|
| `staging` / `master` | `8deb1ca947a01c1c2117a6a5736efb4e29046ac7` | `2026-12-14 09:25:51 +0100` |
| `staging-4.22` / `stable-4.22` | `0de4c39a865c09a6d3abaefcd7424434cd238065` | `2026-12-11 20:47:01 +0000` |
| `staging-4.21` / `stable-4.21` | `ae2d744193112cd84ad8ebb35b26ca48f707788b` | `2026-12-11 20:47:28 +0000` |
| `staging-4.20` / `stable-4.20` | `363053a414b0ef32d4ea1eb689f824c94b6fb061` | `2026-12-11 20:47:47 +0000` |
| `staging-4.19` / `stable-4.19` | `43da705865dda30f7edc7ed76710388f5d729e11` | `2026-12-11 20:47:57 +0000` |
| `stable-4.18` | `f1e71090c5a9350ad3e487893e484991eaa6cc73` | `2026-12-11 20:48:23 +0000` |
| `stable-4.17` | `bc331423efe6f9dcce751d882ce9ee54d51d9ec5` | `2026-12-11 20:48:33 +0000` |

Direct source inspection confirms that the vulnerable lifecycle functions (`xen/arch/x86/hvm/ioreq.c:124-236`: `hvm_unmap_ioreq_gfn`, `hvm_map_ioreq_gfn`, `hvm_remove_ioreq_gfn`, `hvm_add_ioreq_gfn`; `xen/common/ioreq.c:539-790`: `ioreq_server_enable`, `ioreq_server_disable`, `ioreq_server_destroy`, `ioreq_server_get_info`; `xen/arch/x86/mm/p2m.c:624-760`: `p2m_add_page`) are unchanged across `staging`, `master`, and `stable-4.17` through `stable-4.22`.

Every commit since `2026-11-25` touching `ioreq`, `guest_remove_page()`, or `p2m.c` was checked against the `#11325` root cause:

1. **`fefe9682f9` (`2026-12-10`, `"ioreq: avoid insufficiently set up servers"`; `stable-4.22` `00e7dfe520`, `stable-4.21` `9a60993d7d`, `stable-4.20` `d9d98fbcbc`, not in `stable-4.19`) — does NOT fix `#11325`.**
   - Only adds `|| !s->enabled` in `hvmemul_do_io()` (`xen/arch/x86/hvm/emulate.c:362`) and `if ( !s->ioreq.va ) return IOREQ_STATUS_UNHANDLED;` in `ioreq_send()` (`xen/common/ioreq.c:1269`). That fixes a different bug (NULL `s->ioreq.va` dereference, `OSS-Scanner-ID: ANT-2026-TPWQV706`, our tracker `11327-07`). It does not touch `ioreq_server_enable()`, `ioreq_server_get_info()`, `hvm_remove_ioreq_gfn()`, or `hvm_add_ioreq_gfn()`, and explicitly continues to allow enabling a server before its pages are mapped.
2. **`1c07278d90` (`2026-12-11`, `"xen/mm: refuse to deal with special pages in guest_remove_page()"`; `staging`/`master` only) — does NOT fix `#11325`.**
   - Rejects `is_special_page(page)` with `-EPERM` in `guest_remove_page()` (`xen/common/memory.c:506-510`) as a follow-up to XSA-548 (`shared_info` / grant table frames).
   - `is_special_page(page)` (`xen/include/xen/mm.h:255-258`) checks `is_xen_heap_page(page) || (page->count_info & PGC_extra)`.
   - Legacy ioreq server GFNs (`ioreq_server_pfn(0..7)` = `0xfeff0..0xfeff7`, and `SPECIALPAGE_IOREQ` / `SPECIALPAGE_BUFIOREQ`) are allocated as ordinary guest RAM pages via `xc_domain_populate_physmap_exact()` in `tools/libs/guest/xg_dom_x86.c:637-642, 691-695` and mapped by `prepare_ring_for_helper()` (`xen/common/memory.c:2117-2147`). Neither sets `PGC_xen_heap` nor `PGC_extra`, so `is_special_page(page)` is false. `XENMEM_decrease_reservation(0xfeff0)` still succeeds, clears `PGC_allocated`, and `hvm_add_ioreq_gfn()` still re-inserts the unallocated MFN into the P2M as `p2m_ram_rw`.
3. **`6019959aec` / `a644c78e97` / `768deeb73e` (`2026-11-26`, XSA-535; all `stable-4.17..4.22` and `staging`) — does NOT fix `#11325`.**
   - Reorders `put_page()` after `put_gfn()` in `guest_remove_page()`, `xenmem_add_to_physmap_one()`, and `p2m_add_foreign()` so P2M TLBs flush before freeing. `#11325` was reproduced live on Qubes `xen-hypervisor-4.19.6-6`, which already carries XSA-535 (`0507-xsa535-1.patch`..`0509-xsa535-3.patch`), because `hvm_add_ioreq_gfn()` freshly re-inserts the P2M entry *after* `guest_remove_page()` returns, and `destroy_ring_for_helper()` then frees the page without removing that P2M entry.
4. **`4565af2182` (`2026-11-26`, `"x86/mm: prevent replacing special p2m entries"`; `staging`, `stable-4.20..4.22`, not in `stable-4.19`) — does NOT fix `#11325`.**
   - Rejects overwriting `p2m_is_special()` entries (`p2m_map_foreign`, `p2m_grant_map_*`, `p2m_mmio_direct`) in `p2m_add_foreign()` and `xenmem_add_to_physmap_one()`. Legacy ioreq GFNs are ordinary `p2m_ram_rw` entries removed via `guest_remove_page()` and re-inserted via `p2m_add_page()`.

## 3. Published XSA list and embargoed advisories

Checked `https://xenbits.xen.org/xsa/` and `https://xenbits.xen.org/xsa/xsa.json` on `2026-12-14`:

- **Published XSAs since `2026-11-25` (latest is XSA-551):**
  - `XSA-535` (`2026-11-26 16:14 UTC`): x86 incorrect ordering of page-freeing and p2m flush
  - `XSA-542` (`2026-12-03 21:20 UTC`): x86 `VCVTPS2PH` missing `get_fpu()`
  - `XSA-543` (`2026-12-03 21:20 UTC`): x86 insufficient grant unmapping checks for HVM domains
  - `XSA-544`..`XSA-547` (`2026-12-09 19:32 UTC`, updated `2026-12-10 16:39 UTC`): Linux Xen drivers (`blkback`/`netback`/`pciback`)
  - `XSA-548` (`2026-12-09 19:42 UTC`): x86 `shared_info` page reference underflow on soft reset
  - `XSA-549` (`2026-12-11 20:40 UTC`): x86 HVM emulated MMIO access may crash Xen
  - `XSA-550` (`2026-12-11 20:41 UTC`): x86 compat `XENMEM_increase_reservation` can hit `BUG()`
  - `XSA-551` (`2026-12-11 20:41 UTC`): x86/pv NULL `cpu_policy` pointer dereference during emulation
  - None of the published advisories covers `#11325`.

- **Embargoed XSAs (numbers and dates only; contents are not public):**
  - `XSA-533`, `XSA-534`, `XSA-536`, `XSA-537`, `XSA-538`, `XSA-539`, `XSA-540`, `XSA-541` — all listed as `assigned, but embargoed (Preleased, but embargoed)` with scheduled public release `2026-12-15 12:00` (UTC). No higher embargoed XSA numbers are listed.

## 4. `xen-devel`, `xen-announce`, and security-team mail

- **`xen-devel` archive** (`https://lists.xenproject.org/archives/html/xen-devel/2026-12/`, checked up to latest archived message `msg01042.html`, `Mon, 14 Dec 2026 17:32:01 +0000`):
  - Our anonymous RFC patch `[RFC PATCH] x86/ioreq: prevent mapping freed page into guest P2M` is archived at `https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00877.html` (Message-ID `<179702194587.2145632.16535361742872397876@proton.me>`, sent `2026-12-11 20:45:57 UTC`, delivered `2026-12-12 04:56:42 UTC`).
  - It has **zero replies / follow-ups** on `xen-devel` as of `2026-12-14 17:32 UTC`.
  - No other November/December 2026 `xen-devel` thread addresses this bug (`msg00620.html` is `fefe9682f9`; `msg00686.html`/`msg00687.html` is `1c07278d90`; `msg00316.html`/`msg00321.html` is Julian Vetter's multi-page ioreq series).
- **`xen-announce` archive** (`https://lists.xenproject.org/archives/html/xen-announce/2026-12/`): lists only XSA-542 through XSA-551.
- **Private reports to `security@xenproject.org`** (`/srv/qubes-lab/runs/completion-20261212/F-mail-ledger/mail-ledger.json`): reported on `2026-12-02` and `2026-12-10`; no reply recorded from the Xen Security Team.

## 5. Affected Xen versions and Qubes OS packages

Because no upstream fix exists, every current upstream Xen branch (`staging`/`master`, `stable-4.17` through `stable-4.22`) and every shipped Qubes OS Xen package remains affected:

| Target | Branch / Repo | Current tip / latest package (checked `2026-12-14`) | Contains fix? |
|---|---|---|---|
| Upstream `xen.git` | `staging`, `master`, `stable-4.17..4.22` | `8deb1ca947a0` (`staging`), `43da705865dd` (`stable-4.19`), `0de4c39a865c` (`stable-4.22`) | No |
| `QubesOS/qubes-vmm-xen` | `release4.3` | `9a0e6ec386ae` (`4.19.6-7`, `2026-12-04`; latest XSA patch: `0510-xsa543.patch` / QSB-126) | No |
| `QubesOS/qubes-vmm-xen` | `main` | `9b0525df4bcc` (`4.22.0-1`, `2026-12-08`; patches up to `0502` / XSA-523) | No |
| `QubesOS/qubes-vmm-xen` | `release4.2` | `e23db720c83a` (`4.17.6-6`, `2026-06-09`) | No |
| Qubes R4.3 dom0 yum | `current` (`fc41`) | `xen-hypervisor-4.19.6-5.fc41.x86_64.rpm` | No |
| Qubes R4.3 dom0 yum | `current-testing` (`fc41`) | `xen-hypervisor-4.19.6-7.fc41.x86_64.rpm` | No |
| Qubes R4.3 dom0 yum | `security-testing` (`fc41`) | `xen-hypervisor-4.19.6-7.fc41.x86_64.rpm` | No |
| Qubes R4.2 dom0 yum | `current` / `current-testing` / `security-testing` (`fc37`) | `xen-hypervisor-4.17.6-6.fc37.x86_64.rpm` | No |
| `QubesOS/qubes-secpack` | `main` | `808dbca88743` (`QSB-129`, Linux kernel XSA-544..547; no Xen QSB since `QSB-126` / XSA-543) | No |

## 6. Evidence tier

The conclusion that upstream Xen (`staging` `8deb1ca947a0`, `stable-4.17..4.22`) does not fix `#11325` rests on reading the upstream code, git history, XSA index, and mailing-list archives. No new nested lab run was executed because there is no upstream candidate fix to boot against our reproducer (XSA-535 was already applied in the live pre-fix `4.19.6-6` reproduction in `traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt`; our proposed fix was live-verified on booted `4.19.6` in `traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt`).

## 7. What this means for #11325 and `qubes-vmm-xen#227` / `#228`

- **`QubesOS/qubes-issues#11325`**: **Keep open.** Do not close it; no upstream Xen fix or Qubes update exists yet. Re-check after `2026-12-15 12:00 UTC` when embargoed advisories XSA-533, XSA-534, and XSA-536..541 publish, and monitor `xen-devel` (`msg00877.html`) and our mailbox for any response from Xen maintainers or the Xen Security Team. No comment or edit on `#11325` is needed now.
- **`QubesOS/qubes-vmm-xen#227` and `#228`**: **Leave both closed; do not reopen or submit another `qubes-vmm-xen` PR.** `@marmarek` closed `#227` on `2026-12-10` saying Qubes will apply the official upstream patch when available, and `#228` was an accidental duplicate closed on `2026-12-12`. Qubes packaging waits on upstream Xen.

## 8. Model record

- Analysis, upstream verification, and this internal lane report: `ai-gateway/gemini/gemini-4-neon` (thinking xhigh, via refusal fallback after `anthropic/claude-opus-5-5` declined the initial attempt). Nothing was posted, commented, pushed, or mailed.

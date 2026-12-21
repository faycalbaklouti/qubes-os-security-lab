# XEN-QI-PLAN-20261221 — Summary

Read-only planning and fact-gathering lane preparing Qubes OS issue tracking (`QubesOS/qubes-issues`) for all verified, still-unpatched `sec:*` Xen problems from the 21 December 2026 Xen recheck (`RECHECK.tsv` / `RECHECK.md`) after applying the independent review corrections (`REVIEW.md`).

Nothing was posted, edited, commented, mailed, pushed, or added to `JUDGE-QUEUE` by this lane. No lab VMs were booted and no bare-metal locks were taken.

- `skills loaded: qubes-description-quality 2026-12-21T02:41Z`

## Outcome

Applying `REVIEW.md`'s split of Item 5 into its 8 individual `EXP-U39` findings (`5-01`, `5-03`, `5-04`, `5-05`, `5-06`, `5-07`, `5-10`, `5-11`) expands the 61 recheck items into **68 rows** in `PLAN.tsv`:

- **`19` `new` items** (`FACTS-<n>.md` + `SOURCES-<n>.md` prepared for each):
  - `sec:high` (1): `2` (`ioreq_server_alloc_pages` failed `XENMEM_acquire_resource` rollback freeing a mapped guest page).
  - `sec:mid` (7): `4` (`pt_irq_create_bind` unchecked PCI device/INTx out-of-bounds bit clear), `5-01` (`EXP-U39-01` Intel VT-d `alloc_remap_entry` multi-MSI IRTE overwrite), `5-03` (`EXP-U39-03` `MAP_PIRQ_TYPE_MULTI_MSI` explicit `pirq` zero-vector `#GP` crash), `5-05` (`EXP-U39-05` `msixtbl_pt_register` NULL `pdev->msix` crash on MSI-only device), `8` (`vpic_ioport_read` poll-bit lock race `BUG_ON`), `9` (`stime2tsc` single-shot timer overflow physical-CPU scheduling hang), `11` (`msixtbl_addr_to_desc` vs `msi_free_irq` descriptor-list UAF crash from default `sys-net`/`sys-usb`).
  - `sec:low` (11): `3` (C `xenstored` `do_release` / `domain_conn_reset` soft-reset `talloc` reference corruption), `12` (`__pci_enable_msi` breaking MSI-X for the next device owner), `14` (R4.3 Xen 4.19 `GNTTABOP_cache_flush` page-offset overrun host crash), `15` (R4.4 Xen 4.22 FRED `handle_eretu_event` cross-domain PV fault-address leak), `23` (C `xenstored` `send_event` ~30 s quadratic watch-event stall), `24` (C `xenstored` `access_node` missing-path `ACC_MEM` quota bypass), `41` (Linux `xen-netback` `xenvif_ctrl_action` unbounded control-ring loop stalling net-qube `SCHED_FIFO` thread), `44` (Linux `xen-netfront` `xennet_fill_frags` double-read accepting out-of-page fragments), `45` (Linux `xen-blkfront` two backend-triggered client kernel `BUG` paths), `56` (Windows `xenvif` release ring-response and GSO header validation), `57` (Windows `xencrsh` blkif completion pointer/ring bounds and `__ReadPage` VPD double-free).
- **`4` `update <issue>` items** (`FACTS-<n>.md` + `SOURCES-<n>.md` prepared for each):
  - `1` -> `update QubesOS/qubes-issues#11325` (`sec:high`, in-place body + title update of our open issue: update affected packages from `4.19.6-6` to R4.3 `current` `4.19.6-9` and R4.4 `main` `4.22.0-1`, replace floating `blob/main` patch link with fixed commit permalinks including Advisory `00a`, add 21 Dec upstream/XSA/PR `#227` status, remove `xen-hypervisor:` title prefix, and update the disclosure trailer).
  - `32` -> `update QubesOS/qubes-issues#11369` (`sec:low`, follow-up comment on our open `[feat:low]` issue labelled `security`: supply the 17 Dec bare-metal AMD Ryzen 7 9700X Zen 5 default lazy-FPU cross-qube reproduction on `4.19.6-9` and the bare-metal AMD Zen 5 `spec-ctrl=eager-fpu=1` workload cost measurements that the issue body and 16 Dec comment state were unmeasured).
  - `38` -> `update QubesOS/qubes-issues#6829` (`sec:mid`, factual diagnosis/proof comment on `@icequbes1`'s open issue labelled `security` and `needs diagnosis`: summarize the `libxl` + Linux stubdomain root cause, link the bare-metal Qubes OS 4.3.2 verification proof permalink, and cross-reference open PRs `qubes-vmm-xen#231`, `qubes-vmm-xen-stubdom-linux#78`, `qubes-core-admin#1029`, and draft `qubes-core-admin#1044`).
  - `55` -> `update QubesOS/qubes-issues#11420` (`sec:mid`, in-place body update of our open issue: note R4.3 `current` `qubes-windows-tools 4.2.2-1` and R4.4 `main` `xenvbd` pin `db1af4de` alongside `current-testing` `4.3.0-1`, add the Advisory 67 permalink, and note the 21 Dec upstream `xenvbd` status check).
- **`45` `skip <reason>` rows**:
  - `16` `sec:*` skips: fixed in R4.3 (`18` QSB-131, `19` QSB-126, `33` QSB-130, `39` QSB-129, `40` QSB-129), R4.4-only gap for upstream-fixed XSAs pulled via Xen point release (`34`), upstream-fixed XSAs rated `No` on `qubes-os.org/security/xsa/` (`17` XSA-549, `20` XSA-542/548/550/551), unreleased `qubes-dev` branch patch already tracked in `#11422` and being dropped (`6`), unreachable under Qubes OS defaults/tools or without an artificial 300 ms kernel delay (`5-04`, `5-07`, `5-11`, `10`, `13`, `43`), and maintainer-declined log cap (`28` `qubes-vmm-xen#230`).
  - `2` non-bug skips: `16` (`intended` per Xen security team on 17 Dec) and `61` (`not-a-bug`, retracted 2 Dec claims `00b`/`00e`).
  - `27` `bug:*` rows (`5-06`, `5-10`, `7`, `21`, `22`, `25`, `26`, `27`, `29`, `30`, `31`, `35`, `36`, `37`, `42`, `46`, `47`, `48`, `49`, `50`, `51`, `52`, `53`, `54`, `58`, `59`, `60`), each marked `skip bug-graded (tracker note)` with `REVIEW.md` status corrections recorded on `26`, `47`, `48`, `54`, and `60`.

## Verification Performed

- **Tracker permalink verification:** All 75 unique `faycalbaklouti/qubes-os-security-lab` permalinks across `FACTS-*.md` and `SOURCES-*.md` are pinned to verified `origin/main` commit `583df300cd011b8445a5e78475debf73ca7a2725` and passed `git cat-file -e` on `aws` (`75 / 75`).
- **Title style check:** All 23 proposed `qubes-issues` titles were checked against `~/.omo/agent/skills/qubes-description-quality/tools/style_check.py --kind issue --repo QubesOS/qubes-issues` (no component prefixes, 57–73 characters before `[<kind>:<priority>]`, 0 title warnings or errors; note `spaCy` is not installed in the `aws2` Python environment for body D0 detector runs, which downstream Claude writer lanes run via `style_check_remote.sh` when drafting actual bodies).
- **Rate-limit record (per GITHUB DATA rule):** 18 public GitHub Search API queries and 9 direct REST API lookups succeeded across `aws2` and `aws`; 5 secondary-keyword Search API queries hit anonymous HTTP 403 rate limits after multi-`OR` queries consumed the 10/min anonymous quota and were supplemented via `web_search` on `github.com/QubesOS/qubes-issues` plus full scans of `GITHUB-SNAPSHOT`, `docs/submissions.md`, `JUDGE-QUEUE`, and `ops/completion-2026-12-12/ACTIONS.md`.

## Deliverables in `/srv/qubes-lab/runs/completion-20261212/XEN-QI-PLAN-20261221/` on `aws`

- `PLAN.tsv` (header + 68 rows covering all 61 recheck items with Item 5 split into 8 sub-items)
- `PLAN.md` (full decision summary, `REVIEW.md` corrections, duplicate-search query log and findings, `new`/`update` tables, and `skip` rationales)
- `FACTS-<n>.md` and `SOURCES-<n>.md` for all 23 actionable items (`1, 2, 3, 4, 5-01, 5-03, 5-05, 8, 9, 11, 12, 14, 15, 23, 24, 32, 38, 41, 44, 45, 55, 56, 57`)
- `SUMMARY.md` (this file)
- `STATUS` (`done: 19 new, 4 update, 45 skip`)

## Models Used (from session transcript)

| Step | Model | Notes |
|---|---|---|
| Attempt 1 (pre-resume, ended on RPC delivery error before writing deliverables): initialtracker/advisory caching (`tmp/docs/batch1.txt`, `batch2.txt`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`, 35 turns) and `ai-gateway/gemini/gemini-4-carbon` (10 turns) | Cached 40 read-only tracker files; wrote nothing to remote lane dir. |
| Resumed run — survey of `RECHECK.tsv`, `RECHECK.md`, `REVIEW.md`, `GITHUB-SNAPSHOT`, `submissions.md`, `ACTIONS.md`, `JUDGE-QUEUE`, duplicate searches (GitHub REST/Search API + `web_search`), classification, and proof/workaround extraction | `ai-gateway/gemini/gemini-4-neon` (`xhigh`, 12 turns in `./out.jsonl`) | Read-only analysis and duplicate verification. |
| Resumed run — title checks with `style_check.py`, generation and permalink verification of `FACTS-*.md`, `SOURCES-*.md`, `PLAN.tsv`, `PLAN.md`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-carbon` (retry-engine fallback after `gemini-4-neon` provider failure) | Internal planning deliverables only; downstream submitted issue/comment prose must be written from `FACTS-*.md` by a Claude writer lane (`Claude Fable 5.1` or `Claude Opus 5.5`). |

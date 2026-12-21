# XEN-WAVE-TRIAGE-B2-20261221: summary

All three live-reproduced leads from `XL-003` (`X44-0011-02`, `X44-0020-01`, and `V-002-01`) verify cleanly in both `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main`) and `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3`), and all three sit in pure upstream Xen code. `X44-0020-01` and `V-002-01` share one root cause and are merged into a single `xen-security` report and `qubes-issue` (`sec:mid`). `X44-0011-02` is fixed on upstream `xen.git` `staging` (`3b5ad9efd286`, 10 Dec 2026) without a `Fixes:`/`Backport:` tag or XSA, remains unpatched in `stable-4.22`, `stable-4.19`, `r44`, and `r43`, and routes to `qubes-issue` (`bug:mid`). Nothing was posted, mailed, queued, or pushed.

## Counts

Per route, counting merged items (a merged item with two routes counts in both):

| Route | Items | Leads |
|---|---:|---|
| xen-security | 1 | `X44-0020-01` + `V-002-01` (merged; mail to `security@xenproject.org`, no patch, no-embargo reminder) |
| qubes-issue | 2 | `X44-0011-02` (`[bug:mid]`); `X44-0020-01` + `V-002-01` (`[sec:mid]`, merged) |
| qubes-patch | 0 | all three leads are in pure upstream Xen code |
| tracker-note | 0 | both merged findings route to issues/mail (with proof folders from `R/XL-003/`) |
| hold | 0 | |
| duplicate | 0 | `V-002-01` merges into `X44-0020-01`; `X44-0011-02` is unfixed on `stable-4.22`, `stable-4.19`, `r44`, and `r43` with no existing Qubes issue or XSA |

Per `kind:priority` under the Qubes OS threat model:

| `kind:priority` | Leads | Merged items |
|---|---:|---:|
| `sec:mid` | 2 (`X44-0020-01`, `V-002-01`) | 1 |
| `bug:mid` | 1 (`X44-0011-02`) | 1 |

## Per lead

| Lead | Verdict | Duplicate / upstream | Trees | Origin | Qubes `kind:priority` | Xen security policy | Lab | Route |
|---|---|---|---|---|---|---|---|---|
| `X44-0011-02` | `agree` | none (fixed on `staging` `3b5ad9efd286` without backport; unfixed on `stable-4.22`, `stable-4.19`, `r44`, `r43`) | `r44`, `r43` | upstream code | `bug:mid` | `no` (proven stubdom path) | `not needed` (`XL-003` live) | `qubes-issue` |
| `X44-0020-01` | `agree` | none (merged with `V-002-01`; unfixed everywhere) | `r44`, `r43` | upstream code | `sec:mid` | `yes` | `not needed` (`XL-003` live) | `xen-security + qubes-issue` |
| `V-002-01` | `agree` | none (merged into `X44-0020-01`; unfixed everywhere) | `r44`, `r43` | upstream code | `sec:mid` | `yes` | `not needed` (`XL-003` live) | `xen-security + qubes-issue` (merged) |

## Notes for the orchestrator and writer lanes

- **Claude writer lanes only:** every public mail, Qubes issue, and proof README produced from `FACTS-X44-0011-02.md` and `FACTS-X44-0020-01.md` must be written by a Claude writer lane (Fable 5.1 or Opus 5.5) and pass `qubes-submission-council` and `style-check`. Sanitize internal lane/host/VM names (`XL-003`, `aws`, `aws2`, `p855`) when packaging `R/XL-003/` proofs into `proof-for-publish/`.
- **`X44-0020-01` + `V-002-01` claim scope:** `XL-003` proved live on shipped release `xen-hypervisor-4.22.0-1.18.fc41` (3/3 boots, KSM off) that an unprivileged 32-bit PAE PVH guest makes Xen read 8 bytes past `top_mfn` (`+0x1000` via `SCHEDOP_poll`, `+0x1078` via `XENMEM_exchange`) and change its return code (`-EFAULT` vs `-EINVAL`) based on those 8 bytes. `XL-003` used an order-1 pair of self-owned frames on purpose, so the mail and issue must **not** claim a demonstrated foreign-domain data read or host `#PF` crash — state clearly that `hap_p2m_ga_to_gfn_3_levels()` performs no ownership or direct-map check on `top_mfn + 1`, so cross-domain disclosure or a ring-0 `#PF` cannot be ruled out. Keep the Xen mail to a plain-code bug report (no attached or inline patch, per Xen's 15 Dec DCO rule), with an explicit no-embargo reminder.
- **`X44-0011-02` upstream backport gap and optional QEMU check:** Upstream committed `3b5ad9efd286` (`x86/irq: Return -EEXIST from map_domain_pirq()`) to `staging` on 10 Dec 2026 without a `Fixes:` or `Backport:` tag because the authors believed nothing in tree was broken (`xen-devel` May 2026 `msg00889`/`msg00980`). The Qubes `[bug:mid]` issue can be filed now with `XL-003`'s live proof to request backporting `3b5ad9efd286` to `qubes-vmm-xen` `release4.3` and `main`. Separately (not blocking the Qubes issue), `XV-002B` identified a source-level path where uncompromised QEMU 11.1.3 (`hw/xen/xen_pt_msi.c:109-140`, `xen_is_pirq_msi()`) forwards a guest-chosen `pirq` from MSI/MSI-X vector 0 into `xc_physdev_map_pirq_msi(..., -1, &pirq, ...)`; if a follow-up lab confirms an unprivileged HVM guest (`sys-usb`/`sys-net`) can exhaust host IRQs through uncompromised QEMU, escalate `X44-0011-02` to `security@xenproject.org` for upstream `stable-4.19`/`stable-4.22` backports.
- **Wave deduplication:** `X44-0146-02` (`XV-016`) is already deduplicated to `X44-0011-02`; `X44-0066-01` (`XV-007`), `X44-0095-02` (`XV-011`), and `V-002B-04` (`XV-002B`) are already deduplicated to `X44-0020-01`. `FACTS-X44-0020-01.md` notes the sibling callers (`compat_grant_table_op`, `compat_vcpu_op`, `hvmemul_linear_to_phys`) as source-checked only so the upstream fix covers the `guest_l3_table_offset()` root cause cleanly.

## How it was checked

- Verified all cited code and callers in `r44` and `r43` on `aws2`, diffed every cited file against upstream `RELEASE-4.22.0` and `RELEASE-4.19.6`, and compared against `origin/staging` (`4d908c5ec815`), `origin/stable-4.22` (`59e7e3917930`, `RELEASE-4.22.1`), and `origin/stable-4.19` (`f671f965a517`) from a fresh clone of `https://xenbits.xen.org/git-http/xen.git` (deleted after verification).
- Read `XV-002`, `XV-002B` (Claude Opus 5.5 independent second-family review, completed 21 Dec 09:24Z), `XL-003/LAB.md`, `XL-003`'s XTF test sources (`xl003-pae-l3/main.c`, `xl003-msileak/main.c`, `set_target.py`), and all raw `run1`/`run2`/`run3` boot, console, and `sys-net` logs.
- Checked `origin/staging:AGENTS.md` (section 5.1) and `SUPPORT.md`, upstream QEMU `hw/xen/xen_pt_msi.c` and `hw/i386/xen/xen-hvm.c`, and `xen-devel` archives (`2026-05/msg00889`, `msg00980`; `2026-12/msg00643`, `msg00660`).
- Checked duplicates across `xsa-history.tsv`, `earlier-reviews.tsv`, `/srv/qubes-lab/tracker` (`5c9e04bb8117`), `ACTIONS.md`, `submissions.md`, `JUDGE-QUEUE/{done,items,claimed,held}`, `XEN-RECHECK-20261221/RECHECK.md` and `REVIEW.md`, `xen-devel`/Patchwork web searches, and 11 `QubesOS/qubes-issues` GitHub Search API queries (open and closed).

## Models used (from `/srv/lanes/XEN-WAVE-TRIAGE-B2-20261221/out.jsonl`)

| Step | Model |
|---|---|
| Setup, copying lane inputs from `aws` (assistant messages 1–12; 1 provider error on message 13) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, max) |
| Loading writing skills (`qubes-code-quality`, `qubes-description-quality`, `clear-human-communication`) and reading `XF44-0011`, `XF44-0020`, `XV-002`, and `XL-003/LAB.md` (assistant messages 15–24; provider/refusal errors on messages 14 and 25–28) | Claude Opus 5.5 (`ai-gateway-anthropic/claude-opus-5-5`, max) |
| Code verification in `r44`/`r43`, upstream `xen.git` clone and history checks, `XV-002B` and raw `XL-003` log checks, QEMU and `xen-devel` archive checks, duplicate searches, priority/routing judgment, and writing internal deliverables (`TRIAGE.tsv`, `TRIAGE.md`, `FACTS-*.md`, `NOTES.md`, `SUMMARY.md`, `STATUS`) (assistant messages 29–end) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh, refusal fallback) |

Upstream lane provenance (from their own transcripts/summaries): finders `XF44-0011` and `XF44-0020` ran on Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh); `XV-002B` ran 100% on Claude Opus 5.5 (`anthropic/claude-opus-5-5`, max); `XL-003` ran its XTF tests, all 3 lab boots, and `LAB.md` on Claude Opus 5.5 (`anthropic/claude-opus-5-5`, with earlier brief/source-read turns on Gemini 4 Neon/Carbon fallbacks).

## Lane rules and style check

- `skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-21T08:48:37Z` (also in `NOTES.md`).
- Style check on proposed Qubes issue titles (`style-check --kind issue --repo QubesOS/qubes-issues`):
  - `Compromised stub domain can exhaust host MSI IRQs until reboot [bug:mid]`: 0 failures, 0 warnings (`INFO title: 62 characters before the tag`).
  - `A 32-bit PAE qube can make Xen read past the end of its CR3 page [sec:mid]`: 0 title failures/warnings (`INFO title: 64 characters before the tag`; the 1 body failure on the placeholder stub was the expected `security-grounds` check for `[sec:mid]`).
- Style check on internal lane files (`TRIAGE.md`, `FACTS-X44-0011-02.md`, `FACTS-X44-0020-01.md`): all FAILs are public-post-only rules (missing disclosure sentence, internal lane/host/model names, bold-label bullets used in fact sheets); all WARNs (`W11` identifier density, `S6` long sentences/semicolons, `S11` parentheticals, `W12` possessive) come from dense file:line references required in internal fact sheets and triage notes. Downstream Claude writer lanes must run `style-check` on the final public mail and issue texts and fix every FAIL/WARN before queueing.
- Read-only apart from `R/XEN-WAVE-TRIAGE-B2-20261221/` on `aws` and local scratch on `aws2` (scratch upstream clone deleted). No subagents started, no Matrix posts, no `JUDGE-QUEUE` items.

## Deliverables in `R/XEN-WAVE-TRIAGE-B2-20261221/`

- `TRIAGE.tsv`: 3 rows (one per lead) + header, 11 columns.
- `TRIAGE.md`: tree comparison table, per-lead grounds and reasoning, and full duplicate search log.
- `FACTS-X44-0011-02.md`: fact sheet for the `X44-0011-02` Qubes issue (`[bug:mid]`).
- `FACTS-X44-0020-01.md`: fact sheet for the merged `X44-0020-01` + `V-002-01` Xen security report and Qubes issue (`[sec:mid]`).
- `NOTES.md`, `SUMMARY.md`, and `STATUS` (written last).

# Summary — XF43-0014 (Chunk `X43-0014`: `xen/arch/x86/hvm/emulate.c:1-1466`, tree `r43`)

## Function Counts (`LEDGER.tsv`)
- **Total functions in chunk:** 32
- **clean:** 21
- **lead:** 9 (covering 7 distinct leads in `FINDINGS.md`)
- **unreachable:** 2 (`set_context_data` — dom0-only `vm_event`; `hwdom_fixup_p2m` — PVH dom0-only `opt_dom0_pf_fixup`)
- **not-built:** 0
- **Gate check:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0014 LEDGER.tsv` -> `OK X43-0014 rows=32`

## Scope Note Verification
- `scope.tsv` labels `xen/arch/x86/hvm/emulate.c` as class `G` ("reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"). That is accurate for 30 of the 32 functions in lines 1-1466; the 2 exceptions (`set_context_data`, `hwdom_fixup_p2m`) are unreachable by untrusted domains under Qubes OS 4.3 defaults.
- Qubes release4.3 patch `0301-x86-mm-add-API-for-marking-only-part-of-a-MMIO-page-.patch` touches only line 2886 of `emulate.c`, outside chunk X43-0014 (lines 1-1466).

## Leads by Confidence / Impact
1. **High defect / Medium Qubes trigger (release-build host crash — unpatched XSA-510):**
   - `X43-0014-01` (`xen/arch/x86/hvm/emulate.c:293`, `hvmemul_do_io`): `switch ( rc )` after `hvm_io_intercept(&p)` omits `case X86EMUL_RETRY:` and hits `default: BUG()` (`emulate.c:429`). Because `r43` includes XSA-491 (`g2m_portio_read/write` returning `X86EMUL_RETRY` at `io.c:194,228`) but lacks XSA-510 (`62aff073266b`), a race between guest PIO and stubdom `XEN_DOMCTL_ioport_mapping` on a passed-through `PCI_BAR_IO` crashes the host in release builds. Same gap exists in `r44`. Already recorded in tracker (`work/ENTRY-XEN-20261217/reviews.md` R17, `work/XV-004/VERIFY.md` `X44-0031-01`).
2. **High defect / High Qubes trigger (guest-local in release builds):**
   - `X43-0014-02` (`xen/arch/x86/hvm/emulate.c:529`, `hvmemul_do_io_addr`): `df == 1` page-count calculation wraps modulo `PAGE_SIZE`, producing `count == 0` in all 15 straddling/`page_off==0` cases and acquiring `ram_gmfn - 1` instead of `ram_gmfn + 1`. Unfixed in `r43`, `r44`, and upstream `dev-qubes`. Duplicate of `X44-0031-02`.
3. **High defect / Medium Qubes trigger (AMD-only, debug `ASSERT`, guest-local in release):**
   - `X43-0014-03` (`xen/arch/x86/hvm/emulate.c:971`, `hvmemul_virtual_to_linear`): applies `EFLAGS.DF` backward-string arithmetic to `CLZERO` (`ops->rep_stos` with `reps == 8`), hitting `ASSERT(offset >= (reps - 1) * bytes_per_rep)` when `base < 56` and zeroing `[base - 56, base + 8)` in release builds on AMD hosts. Unfixed in `r43`, `r44`, and upstream `dev-qubes`. Duplicate of `X44-0031-04`.
4. **Medium defect / High Qubes trigger (debug `ASSERT`s, guest-local in release):**
   - `X43-0014-04` (`xen/arch/x86/hvm/emulate.c:1055`, `hvmemul_phys_mmio_access`): MMIO cache keyed only by `(gla, dir)` trips `ASSERT`s in debug builds and returns zero-padded/wrong cached bytes (bounded within zeroed `cache->buffer`) in release builds on same-GLA multi-size accesses or concurrent PTE changes. Unfixed in `r43`, `r44`, and upstream `dev-qubes`. Duplicate of `X44-0031-05`.
   - `X43-0014-05` (`xen/arch/x86/hvm/emulate.c:1290`, `linear_read` & `linear_write`): unsigned 64-bit address sums in MMIO-cache guard wrap at `2^64` across `0xffffffffffffffff -> 0`. Unfixed in `r43`, `r44`, and upstream `dev-qubes`. Duplicate of `X44-0031-06`.
   - `X43-0014-06` (`xen/arch/x86/hvm/emulate.c:888`, `hvmemul_linear_to_phys`, `hvmemul_linear_mmio_access`, `linear_read`, `linear_write`): missing `uint32_t` truncation after page steps in 32-bit compatibility mode. `hvmemul_linear_mmio_access` loop removed in `r44` (`86e14fe17f2d`); the other three remain unfixed in `r44` and upstream `dev-qubes`. Duplicate of `X44-0031-07`.
5. **Medium defect / Low Qubes trigger (debug-only `ASSERT_UNREACHABLE`):**
   - `X43-0014-07` (`xen/arch/x86/hvm/emulate.c:483`, `hvmemul_acquire_page`): `-EPERM` from `check_get_page_from_gfn()` on `p2m_mmio_direct` hits `ASSERT_UNREACHABLE()` in debug builds; release builds (`CONFIG_DEBUG=n`) fall through cleanly to `X86EMUL_UNHANDLEABLE`. Duplicate of `V-PILOT-01` / `X44-0031-03` / `XK-e2e2/kits/03-gnttab-eperm`.

## Model Record (from session transcript)
- **All steps (source audit, incremental ledger, 12-class checklist, upstream/r44/tracker duplicate verification, xenidx variant analysis, findings and summary):** `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`; no refusal fallbacks occurred).
- **Code/prose submission compliance:** Source review only; no patches, PRs, issues, or mails were written or queued (all findings are either already tracked or guest-local/debug-only, and no fix code was authored).

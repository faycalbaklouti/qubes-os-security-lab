# XEN-WAVE-TRIAGE-B6-20261222 summary

Skeptical triage and priority judgement of 9 findings from the Xen per-file review (`X44-0005-01`, `X44-0005-04`, `X44-0005-05`, `V-001C-03`, `X44-0030-02`, `X44-0034-01`, `X44-0137-02`, `X44-0144-04`, `X44-0146-02`), applying Xen's `AGENTS.md` 5.1 / `SUPPORT.md` and the user's settled 21 Dec Qubes and Xen routing rules. All findings are in upstream Xen code (`0` in Qubes's own Xen patches).

## Counts per route

| Route | Unique reports | Leads covered |
|---|---:|---|
| `xen-security` | 4 | 5 (`V-001C-03` + merged `X44-0005-01`, `X44-0005-04`, `X44-0030-02`, `X44-0034-01`) |
| `qubes-issue` (subset of `xen-security`, strictly `sec:*` only) | 2 | 3 (`V-001C-03` + merged `X44-0005-01`, `X44-0030-02`) |
| `qubes-patch` | 0 | 0 |
| `tracker-note` | 2 | 2 (`X44-0005-05`, `X44-0144-04`) |
| `hold` | 0 | 0 (see `X44-0137-02` under `duplicate`, which follows B4's lab-gated `X44-0134-01`) |
| `duplicate` (already triaged in earlier batches) | 2 | 2 (`X44-0137-02` -> B4 `X44-0134-01`; `X44-0146-02` -> B2-CL `X44-0011-02`) |

Note on `STATUS` line: `done: 4 xen-security, 2 qubes-issue, 0 qubes-patch, 2 tracker-note, 0 hold, 2 duplicate` counts unique outgoing reports (4 `xen-security` mails covering 5 leads via merging `X44-0005-01` into `V-001C-03`, of which 2 also get `qubes-issue` tickets; plus 2 `tracker-note` leads and 2 wave `duplicate` leads already triaged in earlier batches).

## Counts per Qubes `kind:priority` (all 9 leads)

| `kind:priority` | Count | Leads |
|---|---:|---|
| `sec:mid` | 1 | `X44-0030-02` (`xen-security + qubes-issue`, Bug report template) |
| `sec:low` | 2 (1 merged item) | `V-001C-03` + merged `X44-0005-01` (`xen-security + qubes-issue`, Minor bug report template) |
| `bug:mid` | 1 | `X44-0034-01` (`xen-security` only; DoS-only host deadlock, no `qubes-issue`) |
| `bug:low` | 4 | `X44-0005-04` (`xen-security` only), `X44-0005-05` (`tracker-note`), `X44-0144-04` (`tracker-note`), `X44-0146-02` (`duplicate` of B2-CL `X44-0011-02`) |
| `sec:mid` if gated lab succeeds, else `bug:low` | 1 | `X44-0137-02` (`duplicate` of B4 `X44-0134-01`) |

## Key triage highlights and corrections

1. **`X44-0030-02` (`sec:mid`, `xen-security + qubes-issue`, `FACTS-X44-0030-02.md`):** Direct default-config bypass of XSA-220 (QSB-031) via `VCPUOP_initialise` (`arch_set_info_hvm_guest()`), reproduced 3/3 in `XL-005` on unmodified `r44` release (KSM off; `r43` code identical). Fix note: `arch_set_info_hvm_guest()` runs on `v != current`, so it must update `v->arch.xcr0_accum` directly (with `X86_XCR0_FP`/`XSTATE_FP_SSE` + `X86_XCR0_PKRU`) rather than calling `handle_xsetbv()`.
2. **`V-001C-03` + merged `X44-0005-01` (`sec:low`, `xen-security + qubes-issue`, `FACTS-V-001C-03.md`):** Merged the symmetric MMIO (`iomem_permission(allow=0)` / `p2m_mmio_direct`) and PIO (`ioport_permission(allow=0)` / `g2m_portio_*`) PCI-detach revocation gaps. `XL-044` Case 3 proved an unprivileged HVM guest with unmodified stock QEMU retains cross-domain MMIO read/write after `xl pci-detach -f` and reassignment (no stub-domain compromise needed, making Xen policy `yes`), while read-only inspection of `perf3bm` confirmed Qubes `qvm-pci detach` uses `libvirt` -> `libxl_device_pci_remove(..., force=false)` (so Qubes normal detach additionally requires a compromised stub domain, supporting `sec:low`). Upstream `staging` `3845d3854d` + `fa61af950b` + `d86a8d8276` fixed only the `X44-0005-01` overlap and implicit re-grant sub-defects, leaving the core revocation gap unfixed on `staging`.
3. **`X44-0034-01` (`bug:mid`, `xen-security`, `FACTS-X44-0034-01.md`):** Permanent AB-BA pCPU deadlock (`vhpet.lock <-> irq_lock`), reproduced across 3 fresh boots in `XL-005` (`r43` identical). Also documents the source-verified vRTC sibling (`X44-0050-02`, `vrtc.lock <-> irq_lock`) fixed by the same `vioapic_write_redirent()` unlock-before-call move. No `qubes-issue` per the 21 Dec DoS-only rule.
4. **`X44-0005-04` (`bug:low`, `xen-security`, `FACTS-X44-0005-04.md`):** XSA-492 regression in Xen 4.22+ (`r43`/4.19 unaffected). Reproduced in `XL-052` (KSM off): IO-APIC topology oracle on single-IO-APIC default boot, and 170 un-rate-limited `KERN_ERR` lines (`0` suppressed, wrapping 16 KB console ring) on gapped-MADT boot under release-default log levels. No `qubes-issue` (`bug:low`).
5. **`X44-0144-04` (`bug:low`, `tracker-note`):** Real state-invariant bug since 2009 (`irq_ratelimit_timer_fn()` unmasks `IRQ_DISABLED` descriptors), but default-config DoS is unproven and mitigated: bare-metal Intel (`perf3bm`) and AMD Zen 5 (`amd1bm`) enable Directed EOI (`ioapic_ack_old`), where `end_level_ioapic_irq_old()` immediately re-masks `IRQ_DISABLED` pins; maskable MSI keeps `guest_masked = 1` from `shutdown_msi_irq()`; and default `irq_ratelimit=10000`/10 ms was never reached (`XL-021B` required `ioapic_ack=new irq_ratelimit=500`).
6. **`X44-0005-05` (`bug:low`, `tracker-note`):** Metadata-only pre-XSM return-code oracle; corrected `XV-001C`'s `r43` statement (`r43` `common/domctl.c:556-561` already dispatches 4 arch sub-ops before `xsm_domctl()` at `:568`). Consolidate with B1 `X44-0159-01` and wave siblings.
7. **`X44-0137-02` (`duplicate` of B4 `X44-0134-01`):** `XL-057` repeated counter instrumentation without executing B4's stale-TLB cross-domain read/write lab gate (`pre_init_pending=0`), so B4's lab gate still governs.
8. **`X44-0146-02` (`duplicate` of B2-CL `X44-0011-02`):** Already fixed on `staging` (`3b5ad9efd286`); `XL-053` confirmed the mapped-pirq leak and refuted `XF44-0146`'s no-passthrough `pirq = 2` claim (`irq_to_vector(2) == -1` is truthy), confirming B2-CL's `bug:low` / `tracker-note` ruling.

## Deliverables in `R/XEN-WAVE-TRIAGE-B6-20261222/`

- `TRIAGE.tsv` (9 lead rows, 11 tab-separated columns)
- `TRIAGE.md` (grounds, reasoning, and duplicate searches)
- `FACTS-V-001C-03.md` (canonical merged `V-001C-03` + `X44-0005-01`)
- `FACTS-X44-0005-04.md`
- `FACTS-X44-0030-02.md`
- `FACTS-X44-0034-01.md`
- `SUMMARY.md`
- `STATUS`

## Model record (from session transcript `PI_SESSION_FILE`)

Every assistant message in `XEN-WAVE-TRIAGE-B6-20261222` ran on **`ai-gateway/gemini/gemini-4-neon`** (`xhigh` reasoning; 100% of turns, zero refusal fallbacks). Because the finder and lab lanes also ran primarily on Gemini models (while the source verifiers `XV-001C`, `XV-004`, `XV-015S`, and `XV-016B` ran 100% on `anthropic/claude-opus-5-5`), the orchestrator should run a second-family (Claude or GPT) review of this triage before dispatching writer lanes on the four approved fact sheets. No fix code, public prose, pushes, posts, mails, or Matrix messages were produced.

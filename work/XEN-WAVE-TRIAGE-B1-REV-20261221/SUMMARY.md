# XEN-WAVE-TRIAGE-B1-REV-20261221: summary

**Verdict:** `VERDICT: changes` (`8 agree`, `2 changes`).

This lane is the independent second-family review (`ai-gateway/gemini/gemini-4-neon`, `xhigh` reasoning) of `XEN-WAVE-TRIAGE-B1-20261221` (which ran 82/82 assistant turns on `anthropic/claude-opus-5-5`). All ten leads, the one fact sheet (`FACTS-X44-0053-01.md`), all seven Xen trees (`r44`, `r43`, upstream `RELEASE-4.22.0`, `stable-4.22`, `staging`, `RELEASE-4.19.6`, `stable-4.19`), `libvirt` v12.8.0 soft-reset handling, and independent duplicate sources were checked.

## Counts

| Review outcome | Count | Leads |
|---|---:|---|
| agree | 8 | `X44-0021-02`, `X44-0202-01`, `X44-0159-01`, `X44-0159-02`, `X44-0212-05`, `X44-0133-01`, `X44-0130-02`, `V-003-01` |
| changes | 2 | `X44-0053-01`, `X44-0216-03` |
| missed duplicates (blocking) | 0 | none |

## Required changes

1. **`X44-0053-01` (blocking for `FACTS-X44-0053-01.md` and the lab lane):** `TRIAGE.tsv`, `TRIAGE.md`, `SUMMARY.md`, and `FACTS-X44-0053-01.md` claim that booting Intel Xen with `apicv=0` disables APIC-access virtualisation (`p2m_mmio_direct`) and reproduces Trigger B on nested Intel Xen. In `xen/arch/x86/hvm/vmx/vmcs.c:326` (`r44`; `:329` in `r43`), `SECONDARY_EXEC_VIRTUALIZE_APIC_ACCESSES` is enabled unconditionally whenever hardware supports it, independent of `opt_apicv_enabled` (`vmcs.c:353-357` in `r44`, `:356-360` in `r43`). `vmx_alloc_vlapic_mapping()` (`vmx.c:3551`) and `domain_creation_finished()` (`vmx.c:605-620`) still map GFN `0xfee00` as `p2m_mmio_direct` (`p2m.c:1192`), so `hvmemul_rep_stos()` (`emulate.c:2231-2232`) still refuses to batch under `apicv=0`. Fix the reach wording and change the lab gate to `amd1bm` (shipped package) or nested Xen on Intel with `SECONDARY_EXEC_VIRTUALIZE_APIC_ACCESSES` masked out by QEMU (`-cpu host,-vmx-apicv-xapic`).
2. **`X44-0216-03` (factual correction in `TRIAGE.tsv`, `TRIAGE.md`, `SUMMARY.md`):** The triage claims the `do_domain_soft_reset()` config leak requires a compromised stub domain and cites `AGENTS.md` 5.1's stub-domain rule. In fact, early exit #6 (`libxl__domain_suspend_init()` at `libxl_create.c:2357-2359` in `r44`, `:2379-2381` in `r43`) reads `/local/domain/<domid>/device/suspend/event-channel` (`libxl_dom_suspend.c:48-63`, `xs.c:1447-1473`, `xg_suspend.c:169`), which `libxl__domain_make()` creates as guest-writable (`rwperm`, `libxl_create.c:864-865, 897-900`). Any unprivileged PVH or HVM guest can fail exit #6 and trigger the leak with no stub-domain compromise. Keep `bug:low`, `xen_security_policy: no`, `lab: not needed`, and `tracker-note`, but update the attacker/precondition and ground the Xen policy answer in Step 3 (`libvirt` destroys the VM on failed soft reset at `libxl_domain.c:582-588`, bounding the leak to a few KiB per admin-initiated VM start).

Non-blocking notes (detailed in `REVIEW.md`): prefer the primary title in `FACTS-X44-0053-01.md` over the `"fill ... hypervisor.log"` alternative; record `XV-006`'s dual-provider Claude Opus 5.5 route if desired; note `console_lock_recursive_irqsave()` during `WARN()` if the lab observes cross-pCPU stalls; fold wave duplicates (`XV-002B`, `XV-017/VERIFY.md:231`, `X43-0012-02`/`XV-028` for `X44-0159-01`; `X44-0130-04`, `X43-0046-03`/`XV-031`, `XV-032` for `X44-0133-01`/`X44-0159-02`) into their tracker notes; note `XV-001B`'s mixed Opus/Gemini transcript vs `XV-017`'s pure Opus transcript.

## Sources and hosts checked

- Local `aws2` (`qubes-lab-aws2`, boot ID `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): `/srv/lanes/xenwave/trees/{r44,r43}`, `xsa-history.tsv`, `meta/{r44,r43}/patches.tsv`, session transcripts for `XEN-WAVE-TRIAGE-B1-20261221` and finder/verifier lanes, and a fresh blobless clone of upstream Xen (`staging` `4d908c5ec8`, `stable-4.22` `59e7e39179`, `stable-4.19` `f671f965a5`, `RELEASE-4.22.0` `d45d5687f1`, `RELEASE-4.19.6` `54ee7c511a`, heads verified against `xenbits.xen.org`).
- Lab host `aws` (boot ID `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): `R/XEN-WAVE-TRIAGE-B1-20261221/`, linked `XF44-*` and `XV-*` lanes, `R/XEN-RECHECK-20261221/`, `R/XEN-RECHECK-20261221-rev/`, `R/XEN-QI-PRIO-20261221/`, `R/JUDGE-QUEUE/{items,claimed,done,held}`, `/srv/qubes-lab/tracker` (`5d6126390bf4`), and `/srv/qubes-lab/repos/{qubes-vmm-xen,qubes-anaconda,qubes-core-admin}`.
- External read-only checks: `lists.xenproject.org/archives/html/xen-devel/` (web search across all 10 leads, full subject scan of `2026-10..2026-12`, direct reads of `2026-09/msg01699.html` and `2026-12/msg01294.html`), `xenbits.xen.org/xsa/xsa.json` (550 XSAs through XSA-552), Patchwork API (`xen-devel`), `QubesOS/qubes-issues` search and `#7751` API fetch, and `libvirt` `v12.8.0` `src/libxl/libxl_domain.c`.

## Models used

| Step | Model |
|---|---|
| Reading triage outputs, linked finder/verifier lanes, tracker/recheck records, and session transcripts | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`) |
| Source verification across `r44`, `r43`, upstream Xen (`staging`, `stable-4.22`, `stable-4.19`, `4.22.0`, `4.19.6`), `qubes-vmm-xen`, and `libvirt` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`) |
| Independent duplicate searches (`lists.xenproject.org`, `xsa.json`, `git log`, Patchwork, `qubes-issues`, `JUDGE-QUEUE`, wave-wide `XV-*`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`) |
| Kind/priority/Xen-policy/lab audit, `FACTS-X44-0053-01.md` audit, and writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`) |

Verified from `$PI_SESSION_FILE`: 100% of assistant messages ran on `ai-gateway/gemini/gemini-4-neon` (no refusal fallback, no subagents). Cross-family independence holds: `XEN-WAVE-TRIAGE-B1-20261221` ran 82/82 assistant turns on `anthropic/claude-opus-5-5`.

## Constraints and cleanup

Read-only review; nothing was posted, commented, queued, or mailed, no subagents were spawned, no Matrix posts were sent, and no VMs were started. Scratch upstream clone (`xen-upstream`, 55 MiB) removed after verification.

## Deliverables in `R/XEN-WAVE-TRIAGE-B1-REV-20261221/` on `aws`

- `REVIEW.md`
- `SUMMARY.md`
- `STATUS`

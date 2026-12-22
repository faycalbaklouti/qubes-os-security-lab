# XEN-WAVE-TRIAGE-B4-REV-20261221: summary

Independent second-family review of `XEN-WAVE-TRIAGE-B4-20261221` (Claude Opus 5.5, 7 reproduced Xen per-file review leads and 6 fact sheets). Read only on all repositories, bare-metal hosts, and lab records; nothing was posted, commented, mailed, or queued, and no VMs were started.

## Verdict

`VERDICT: changes`

- **Accepted (`agree`, 3/7):** `X44-0134-01`, `X44-0122-04`, `X44-0343-02` (optional minor polish noted for line numbers / r43 XSA list).
- **Changes required (`changes`, 4/7):**
  - `V-016-02` (`FACTS-V-016-02.md`): remove the broken `unmap_domain_pirq()` `desc->lock` fix alternative (does not serialize across distinct MSI-X vectors of one device); correct the lock held by `physdev_unmap_pirq()` (`pcidevs_lock()`, not `d->pci_lock`); fix the interleaving direction to match `XL-016`'s diagnostic attribution (`__pci_disable_msix` wrote leaked `host_maskall=1`); fix the false claim that `79a7206451` shortened `__pci_disable_msix()` by 11 lines (it only shifted it up 11 lines); list `XL-016`'s fallback models (`Gemini 4 Carbon`, `Claude Opus 5.5`) directly in the `Model record` table.
  - `X44-0343-01` (`FACTS-X44-0343-01.md`): fix the Part 1 / Part 2 conflation in `## Security grounds` (do not claim `rdmsr(MSR_SPEC_CTRL)` ran on unmodified stock `4.22.0` or on `4.19.6`); disclose the QEMU 8.2.2 `KVM_SET_CPUID2` preload shim in `## Evidence tier`.
  - `V-016-01` (`TRIAGE.tsv`, `TRIAGE.md`): remove the false claim that `perf3bm` and `perf2bm` have two or more DRHD units (`perf3bm` has one VT-d IOMMU, `iommu 0`), fix the single-DRHD vs multi-DRHD premature-return criterion for the follow-up lab lane, and record wave duplicate `X44-0167-01` (`XV-018`) and AMD twin `X44-0153-01`.
  - `X44-0155-01` (`FACTS-X44-0155-01.md`): list `XL-016`'s fallback models (`Gemini 4 Carbon`, `Claude Opus 5.5`) directly in the `Model record` table instead of deferring to `XL-016/SUMMARY.md`, and fix minor closing-brace line ranges (`1603-1608` / `1602-1607`).
- **Missed external duplicates:** none across all 7 leads.

## Model record (from this lane's transcript)

Transcript: `/root/.omo/agent/sessions/--srv-lanes-XEN-WAVE-TRIAGE-B4-REV-20261221--/2026-12-21T18-20-03-867Z_01a299d5-039b-7e9f-b4de-b1c4abca4d99.jsonl`. All assistant messages up to deliverable write ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning; counts observed before final write: `{('ai-gateway', 'gemini/gemini-4-neon'): 30}`), with zero refusal fallbacks. This confirms a true second-family check against `XEN-WAVE-TRIAGE-B4-20261221`, whose transcript (`/srv/lanes/XEN-WAVE-TRIAGE-B4-20261221/out.jsonl`) recorded `306/306` assistant messages on `anthropic/claude-opus-5-5`.

| Step | Model |
|---|---|
| Reading `TRIAGE.tsv`, `TRIAGE.md`, `SUMMARY.md`, all 6 `FACTS-*.md`, finder/verifier/lab inputs (`XF44-*`, `XV-*`, `XL-014/016/017/042`), `RECHECK.md`, `ACTIONS.md`, `submissions.md`, `JUDGE-QUEUE`, and lane transcripts | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Independent code verification on `r44`, `r43`, own upstream `xen.git` clone (`staging`, `stable-4.22`, `stable-4.19`, `staging-4.22`, `staging-4.19`), `qubes-vmm-xen` `config`/`xen.spec.in`, `SUPPORT.md`, and read-only `perf2bm`/`perf3bm` checks | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Independent duplicate searches (`xen-devel` Jan-Jul 2026 + full 2026 broader scan, `xen.git` history/branches, `qubes-vmm-xen`/`qubes-issues` API searches, web searches, Qubes XSA page, wave cross-references) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Drafting `REVIEW.md`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |

## Files written

In `/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-TRIAGE-B4-REV-20261221/` on `aws`:
- `REVIEW.md`
- `SUMMARY.md`
- `STATUS`

Scratch on `aws2`: `/srv/lanes/XEN-WAVE-TRIAGE-B4-REV-20261221/scratch/` (own `xen.git` clone and read-only copies of inputs). No VM started, no repo edited, no bare-metal lock taken.

# XEN-WAVE-TRIAGE-B9-XL059-20261222: Summary

Read-only skeptical triage and priority review of finding `V-001C-01` (tested under its earlier `XV-001B` id `V-001B-04` in `XL-059`, `xen/common/event_2l.c:37,64`, coupled with `X44-0004-01` `vcpu_mark_events_pending()`). No code was patched, no VMs were started, no subagents were spawned, and nothing was posted, commented, queued, or mailed.

## Counts

### By route

| Route | Count | Leads |
|---|---:|---|
| `xen-security` | 1 | `V-001C-01` (unified patchless report to `security@xenproject.org` covering `event_2l.c` and coupled `dummy_vcpu_info` writers/readers including `X44-0004-01`, with explicit no-embargo reminder) |
| `qubes-issue` | 0 | none (graded `bug:low` under the Qubes OS threat model; under the 21 Dec rule, `QubesOS/qubes-issues` tickets are strictly for `sec:*` items) |
| `qubes-patch` | 0 | none (`xen/common/event_2l.c` and `dummy_vcpu_info` are unmodified upstream Xen code in both `r44` and `r43`) |
| `tracker-note` | 0 | none |
| `hold` | 0 | none |
| `duplicate` | 0 | none externally (wave siblings `V-001B-04`, `X44-0101-01`, `X43-0019-03` and coupled `dummy_vcpu_info` siblings `X44-0004-01`, `X43-0003-01`, `X43-0058-01`, `V-011-02`, `V-001C-02` are cross-referenced) |

### By Qubes threat-model `kind:priority`

| `kind:priority` | Count | Leads |
|---|---:|---|
| `bug:low` | 1 | `V-001C-01` |
| `sec:*` | 0 | none |

### By verdict

- `agree`: 1/1 (`refuted`: 0, `needs-lab`: 0).

## Key routing notes for downstream writer lanes

- Route `V-001C-01` to `security@xenproject.org` as a single **patchless bug report** (per Stefano Stabellini's 15 Dec `xen-devel` policy), reminding the team in the opening lines that the report is **public from the start with no embargo**.
- Keep the report unified around the shared host-global `dummy_vcpu_info` root cause: cover `evtchn_2l_set_pending()` / `evtchn_2l_unmask()` (`xen/common/event_2l.c:37,64`) together with `vcpu_mark_events_pending()` (`xen/arch/x86/domain.c:2644-2656` and `xen/arch/arm/domain.c:1193-1202`), the coupled interrupt readers (`hvm_vcpu_has_pending_irq()`, `vlapic_reg_write()`, Arm `vcpu_update_evtchn_irq()`), and the sibling `__update_vcpu_system_time()` writer (`xen/arch/x86/time.c:1757-1786`), noting Arm64 (`XEN_LEGACY_MAX_VCPUS == 1`, `max_vcpus >= 2`) explicitly as source-verified only.
- Preserve the strict evidence-tier boundaries in `FACTS-V-001C-01.md`: stock unmodified `xen44`/`xen43` runs proved cross-domain `evtchn_pending_sel` and `evtchn_upcall_pending` mutation and persistence via `xl debug-keys e`/`q`; secondary RO `printk` builds proved `old_sel=1` branch suppression; HVM callback-vector interrupt livelock, FIFO kick loss, and Arm64 `>= 2`-vCPU reachability are straight-line source consequences not directly run guest-side in `XL-059`.
- **Provenance note for the orchestrator:** This triage lane ran 100% on `ai-gateway/gemini/gemini-4-neon` (`xhigh`), which is the same model family as the finder (`XF44-0004`, `XF44-0101`) and lab (`XL-059`) lanes; `XV-001C` ran 100% on `anthropic/claude-opus-5-5` (distinct model family). Any downstream triage review or upstream mail writer must run on a non-Gemini model family (Claude or GPT) per cross-family and writer rules.

## Model record (from this lane's transcript)

Verified from `PI_SESSION_FILE` (`/root/.omo/agent/sessions/--srv-lanes-XEN-WAVE-TRIAGE-B9-XL059-20261222--/2026-12-22T12-43-42-417Z_01a29dc7-6dd1-764a-9b71-a481ab1b47a6.jsonl`) and `/srv/lanes/XEN-WAVE-TRIAGE-B9-XL059-20261222/out.jsonl`: 100% of assistant messages ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning), with zero refusal fallbacks and zero subagents.

| Step | Model |
|---|---|
| Reading verifier (`XV-001C`, `XV-001B`, `XV-011`, `XV-011B`, `XV-027`, `XV-033`), finder (`XF44-0004`, `XF44-0101`), lab (`XL-059`, `XL-001`), `RECHECK.md`, `ACTIONS.md`, `submissions.md`, `JUDGE-QUEUE`, and prior triage batches (`B1..B8`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Independent code verification across `r44`, `r43`, partial clone of upstream `xen.git` (`staging` `779c0514aa`, `stable-4.22` `59e7e39179`, `stable-4.19` `f671f965a5`), `AGENTS.md` 5.1, `SUPPORT.md`, and read-only Qubes OS 4.3.2 `qubesvm.py`/`libvirt` checks on `perf3bm` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Duplicate searches (`xenbits` `xsa.json` 550 XSAs through XSA-552, `xsa-history.tsv`, `xen-devel` 2026-06..12 archives + 2024-03 thread, `QubesOS/qubes-issues` API + web search, tracker, `JUDGE-QUEUE`, wave siblings) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Transcript verification and writing `TRIAGE.tsv`, `TRIAGE.md`, `FACTS-V-001C-01.md`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |

## Deliverables in `R/XEN-WAVE-TRIAGE-B9-XL059-20261222/` on `aws`

- `TRIAGE.tsv`
- `TRIAGE.md`
- `FACTS-V-001C-01.md`
- `SUMMARY.md`
- `STATUS`

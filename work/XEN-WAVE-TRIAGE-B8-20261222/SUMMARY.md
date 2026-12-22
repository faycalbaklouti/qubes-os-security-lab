# XEN-WAVE-TRIAGE-B8-20261222: Summary

Read-only skeptical triage and priority review of the eight tools-side findings (`libxl`, `vchan`, `xenstored`) reproduced in `XL-029B`, `XL-033B`, and `XL-045`. No code was patched, no VMs were started, no subagents were spawned, and nothing was posted, commented, queued, or mailed.

## Counts

### By route

| Route | Count | Leads |
|---|---:|---|
| `xen-security` | 6 | `X44-0226-02`, `X44-0226-04`, `X44-0229-01`, `X44-0249-02`, `X44-0253-04`, `X44-0249R-06` |
| `qubes-issue` | 0 | none (under the 21 Dec rule, `QubesOS/qubes-issues` is strictly for `sec:*` items under the Qubes OS threat model; none of these 8 availability/resource-leak tools bugs is `sec:*`) |
| `qubes-patch` | 0 | none (all 8 defects are in upstream Xen code; Qubes patches `0610`/`0612` and `0607`/`0609` only extend adjacent code) |
| `tracker-note` | 2 | `X44-0231-01`, `X44-0247-01` (both require compromised device-model stub-domain privileges per Xen `AGENTS.md` 5.1 step 1, so neither is a Xen security issue; non-security submissions are stopped) |
| `hold` | 0 | none |
| `duplicate` | 0 | none (wave siblings `X44-0229-02`, `X44-0213-01`, `X44-0249R-04`, `X44-0249R-05`, `X43-0082-01` and variants `V-024-01`, `V-024-02`, `V-026S-01`, `V-R03-01` are cross-referenced) |

### By Qubes threat-model `kind:priority`

| `kind:priority` | Count | Leads |
|---|---:|---|
| `bug:mid` | 2 | `X44-0226-02`, `X44-0229-01` |
| `bug:low` | 6 | `X44-0226-04`, `X44-0231-01`, `X44-0247-01`, `X44-0249-02`, `X44-0253-04`, `X44-0249R-06` |
| `sec:*` | 0 | none |

### By verdict

- `agree`: 8/8 (`refuted`: 0, `needs-lab`: 0).

## Key routing notes for downstream writer lanes

- All six `xen-security` items go to `security@xenproject.org` as **patchless bug reports** (per Stefano Stabellini's 15 Dec `xen-devel` rule), reminding the team in the opening lines that the reports are **public from the start with no embargo**.
- `X44-0253-04` and `X44-0249R-06` form one end-to-end chain (and `FACTS-X44-0249R-06.md` carries the mandatory `V-R03-01` fix caution so a naive `db_delete(NULL, key, NULL)` fix does not introduce re-entrant `hashtable_iterate` corruption). Writer lanes may combine them into one report or send them back-to-back with cross-references.
- `X44-0249-02` is a separate single-guest `rm_node()` trigger (`ENOENT` and `ENOSPC`) and includes fix guidance for the symmetric single-guest `delete_child()` variant (`V-026S-01`).
- `X44-0229-01` includes fixing `libxl__ptr_add()` (`X44-0231-01`) to O(1) as part of its fix description, because `X44-0229-01` hits `libxl__ptr_add()` directly from an unprivileged guest without needing stub-domain compromise.
- **Provenance note for the orchestrator:** This triage lane ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh`), which is the same model family as the finder (`XF44-*`) and lab (`XL-*`) lanes; the source verification lanes (`XV-024`, `XV-026S`, `XV-R03`, `XV-022`) ran on `anthropic/claude-opus-5-5` (distinct model family). Any subsequent triage review or writer pass should use a non-Gemini model family (Claude/GPT) per cross-family rules.

## Model record (from this lane's transcript)

Verified from `PI_SESSION_FILE` (`/root/.omo/agent/sessions/--srv-lanes-XEN-WAVE-TRIAGE-B8-20261222--/2026-12-22T12-00-24-499Z_01a29d9f-c9b3-71f2-aafe-0715c055e86f.jsonl`): 100% of assistant messages ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning), with zero refusal fallbacks and zero subagents.

| Step | Model |
|---|---|
| Reading finder (`XF44-0226/0229/0231/0247/0249/0253/0249-R`), verifier (`XV-024/026S/R03/022/035`), lab (`XL-029B/033B/045/030`), `RECHECK.md`, `REVIEW.md`, `ACTIONS.md`, `submissions.md`, `JUDGE-QUEUE`, and prior triage batches | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Independent code verification across `r44`, `r43`, and partial clone of upstream `xen.git` (`staging` `779c0514aa`, `stable-4.22` `59e7e39179`, `stable-4.19` `f671f965a5`), `AGENTS.md` 5.1, `SUPPORT.md`, and `qubes-vmm-xen` patch manifests | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Duplicate searches (`xenbits` `xsa.json` through XSA-552, `xsa-history.tsv`, `xen-devel` 2026-06..12 archives + web search, `QubesOS/qubes-issues` web searches, tracker, `JUDGE-QUEUE`, wave siblings) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Writing `TRIAGE.tsv`, `TRIAGE.md`, 6 `FACTS-*.md` sheets, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |

## Deliverables in `R/XEN-WAVE-TRIAGE-B8-20261222/` on `aws`

- `TRIAGE.tsv`
- `TRIAGE.md`
- `FACTS-X44-0226-02.md`
- `FACTS-X44-0226-04.md`
- `FACTS-X44-0229-01.md`
- `FACTS-X44-0249-02.md`
- `FACTS-X44-0253-04.md`
- `FACTS-X44-0249R-06.md`
- `SUMMARY.md`
- `STATUS`

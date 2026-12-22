# XEN-WAVE-TRIAGE-B5-NEON Summary

Independent skeptical triage of ten reproduced Xen per-file audit wave leads (`X44-0179-01`, `X44-0180-01`, `X44-0180-02`, `X44-0190-02`, `V-020-01`, `V-022-01`, `V-023-01`, `V-024-01`, `X44-0243-02`, `V-026-01`) from lab lanes `XL-024`, `XL-025`, `XL-026`, `XL-028`, `XL-030`, `XL-032`, and `XL-034`, applying Xen `AGENTS.md` section 5.1 / `SUPPORT.md` and the settled 21 Dec 2026 Qubes and Xen routing rules.

## Counts per route

10 leads triaged (9 distinct root causes after merging `V-024-01` into `X44-0243-02`; 3 leads carry two routes `xen-security + qubes-issue`; `V-023-01` is both a duplicate of tracker advisory `08-LOW` item 5 and updated as a `tracker-note`):

| Route | Count | Leads |
|---|---:|---|
| `xen-security` | 6 | `X44-0179-01`, `X44-0180-01`, `X44-0180-02`, `X44-0190-02`, `V-020-01`, `V-026-01` |
| `qubes-issue` | 3 | `X44-0179-01`, `X44-0180-02`, `X44-0190-02` (all `[sec:low]`, Minor bug report template) |
| `xen-devel` | 1 | `X44-0243-02` (merged with `V-024-01`; stubdom-privileged QMP peer per Xen `AGENTS.md` 5.1) |
| `qubes-patch` | 0 | - |
| `tracker-note` | 2 | `V-022-01` (new hardening note), `V-023-01` (update existing advisory `08-LOW` item 5 with `XL-028` live/scope results) |
| `hold` | 0 | - |
| `duplicate` | 2 | `V-024-01` (merged into `X44-0243-02`), `V-023-01` (duplicate of tracker advisory `08-LOW` item 5 / `k7-gemini.md`) |

## Counts per `kind:priority` (Qubes OS threat model)

| `kind:priority` | Lead count (10 rows) | Distinct root causes (9) | Leads |
|---|---:|---:|---|
| `sec:high` | 0 | 0 | - |
| `sec:mid` | 0 | 0 | - |
| `sec:low` | 3 | 3 | `X44-0179-01`, `X44-0180-02`, `X44-0190-02` |
| `bug:mid` | 2 | 1 | `X44-0243-02`, `V-024-01` (merged) |
| `bug:low` | 5 | 5 | `X44-0180-01`, `V-020-01`, `V-022-01`, `V-023-01`, `V-026-01` |

## Approved fact sheets

All seven fact sheets are in this lane directory (`FACTS-<lead>.md`):
- `FACTS-X44-0179-01.md` (`xen-security + qubes-issue`, `[sec:low]`; also covers wave sibling `X44-0137-01`)
- `FACTS-X44-0180-01.md` (`xen-security`, Qubes `bug:low`)
- `FACTS-X44-0180-02.md` (`xen-security + qubes-issue`, `[sec:low]`)
- `FACTS-X44-0190-02.md` (`xen-security + qubes-issue`, `[sec:low]`; notes Roger Pau Monne's unmerged 21 Dec `xen-devel` `xen/rcu` v4 series `msg01594`-`msg01644`)
- `FACTS-V-020-01.md` (`xen-security`, Qubes `bug:low`, `r44` / Xen 4.22+ only)
- `FACTS-X44-0243-02.md` (`xen-devel`, merged with `V-024-01`, Qubes `bug:mid`)
- `FACTS-V-026-01.md` (`xen-security`, Qubes `bug:low`; notes sibling `X44-0249-02` at `core.c:1744`)

## Model disclosure (from session transcript)

Verified from `PI_SESSION_FILE` (`2026-12-22T12-01-12-477Z_01a29da0-851d-7956-ab4e-019b62c3e04e.jsonl`), zero refusal fallbacks:

| Model | Turns observed in transcript |
|---|---|
| `ai-gateway/gemini/gemini-4-neon` | 24 assistant turns |

| Step | Model |
|---|---|
| Lead, verifier, lab, and `RECHECK.md` review | `ai-gateway/gemini/gemini-4-neon` |
| Direct source verification across `r44`, `r43`, and upstream Xen (`staging`, `stable-4.22`, `stable-4.19`) | `ai-gateway/gemini/gemini-4-neon` |
| Duplicate searches (`xsa-history.tsv`, `xenbits`, `xen-devel` 2026 archives, `QubesOS/qubes-issues`, tracker, `JUDGE-QUEUE`, B1-B4) | `ai-gateway/gemini/gemini-4-neon` |
| Security grounds, Qubes priority, Xen policy judgment, and internal triage deliverables (`TRIAGE.tsv`, `TRIAGE.md`, `FACTS-*.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` |

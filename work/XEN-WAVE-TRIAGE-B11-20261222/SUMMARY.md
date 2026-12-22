# XEN-WAVE-TRIAGE-B11-20261222: Summary

`skills loaded: clear-human-communication, qubes-description-quality 2026-12-22T17:16Z`

Read-only skeptical triage and priority review of Xen per-file wave finding `X44-0254-01` (`tools/xenstored/hashtable.c:89`, `tools/xenstored/core.c:2312`) reproduced 3/3 in `XL-034N` on stock unmodified `xen44` release (`Xen 4.22.0`, `KSM=0`, default Qubes quotas). No code was edited, no VMs were started, no subagents were spawned, and nothing was pushed, posted, commented, queued, or mailed.

## Counts

| Route | Count | Leads |
|---|---:|---|
| `xen-security` | 0 | none (`X44-0254-01` meets `AGENTS.md` 5.1 Steps 1-2, but fails Step 3 DoS threshold under default `ACC_NODES=1000` / `ACC_MEM=2.5 MiB` quotas; defense-in-depth hardening per 5.5) |
| `xen-devel` | 0 | none dispatched now (non-security submissions remain paused per 14/15 Dec rules and `REPORTS.md`; eligible as a low-priority `AGENTS.md` 5.5 defense-in-depth candidate only if public reporting resumes) |
| `tracker-note` | 1 | `X44-0254-01` (`bug:low` under Qubes threat model; no `QubesOS/qubes-issues` ticket per 21 Dec rule; `FACTS-X44-0254-01.md`) |
| `duplicate` | 0 | none (verified novel across upstream `staging` `5f0b358185` and `stable-4.17..4.22`, all 550 XSAs through XSA-552, `xsa-history.tsv`, `xen-devel` 2023-06..09 and 2024-01..2026-12, `ACTIONS.md`, `JUDGE-QUEUE`, `submissions.md`, `REPORTS.md`, `QubesOS/qubes-issues`, and `B1..B10`) |

## Key triage conclusions

1. Novel upstream code defect (`duplicate=none`): upstream `xen.git` `staging` (`5f0b358185`) still uses unkeyed 32-bit DJB2 (`hash_from_key_fn()`, `core.c:2312`) and deterministic Java 1.4 mixing (`hashtable.c:89`) with no SipHash or startup seed. Commit `8bf435cdf2` (`RELEASE-4.18.0`, "tools/xenstore: drop use of tdb") moved the entire `nodes` store onto `hashtable.c` (`186f0e02a1c6`/`c84e1f2ac5` in `RELEASE-4.0.0` introduced it for `check_store()`). OCaml `oxenstored` uses a balanced `Map.Make(String)` trie and is unaffected.
2. Below Xen `AGENTS.md` 5.1 Step 3 DoS threshold under default quotas: default `ACC_NODES=1000` and `ACC_MEM=2.5 MiB` (charging `size + name_len` in `db_write()`) cap a single unprivileged guest's colliding key volume at `<= 2.5 MiB`. `XL-034N` measured `+3.08 to +6.67 us/read` (`+14.7%-31.1%`) on targeted cross-domain `domB` reads (`-1.31 to +3.91 us/read` CPU on dom0 `xs_read`), `1.89x-2.29x` CPU (`+52.11 to +69.66 us/read`) on same-prefix `self_read` (where baseline already saturated `77.3%-96.4%` of `xenstored` CPU), `20.37-39.10 ms` (`2.03x-4.49x`) on recursive `XS_RM`, and `66.36-89.33 ms` (`6.91x-11.54x`) on dom0-only `check_store()`. No crash, hang, leak, unbounded loop, or multi-second stall occurs, and an unprivileged guest cannot invoke `check_store()` directly without separate `B8` `corrupt()` bugs (`X44-0249-02`, `X44-0253-04`, already routed to `xen-security`).
3. Qubes OS classification and route (`bug:low`, `tracker-note`, no `qubes-issue`): pure availability and hardening issue under default Qubes quotas -> `bug:low`, excluded from `QubesOS/qubes-issues` under the 21 Dec rule, and kept as `tracker-note` while non-security `xen-devel` submissions remain paused (matching the `B8` routing of non-security tools bugs).
4. Cross-family and writer-model note: `XF44-0254`, `XL-034N`, and this triage lane ran on Gemini 4 Neon (`xhigh`), while `XV-026S` ran 100% on Claude Opus 5.5. Any second-family triage check or user-facing tracker note must run on a non-Gemini model (Claude or GPT writer, never Gemini).

## Style check and hygiene

Ran `~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo QubesOS/qubes-issues` and a secret/IP/AWS-ID regex scan across `TRIAGE.tsv`, `TRIAGE.md`, `FACTS-X44-0254-01.md`, `SUMMARY.md`, and `STATUS`. Zero secrets, IP addresses, AWS instance IDs, non-ASCII characters, em-dashes, en-dashes, bold-label list items, prose semicolons, or `W5`/`W6` warnings remain. The remaining `style-check` findings on these internal triage notes are expected public-post rules (`disclosure` trailer, `model-name` in the required model record, `internal` lane/host/KSM identifiers, `template` headings, and `W11`/`S11`/`S6`/`W12` code-reference density that downstream prose writers rewrite).

## Model record (from this lane's transcript)

Verified from `PI_SESSION_FILE` (`/root/.omo/agent/sessions/--srv-lanes-XEN-WAVE-TRIAGE-B11-20261222--/2026-12-22T17-07-01-091Z_01a29eb8-7f63-7b42-8610-b6b4738ccb14.jsonl`): 100% of assistant turns ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh`), with zero refusal fallbacks and zero subagents.

| Step | Model |
|---|---|
| Reading `XL-034N` (`LAB.md`, `SUMMARY.md`, raw run logs, harness scripts), `XV-026S`, `XF44-0254`, `REPORTS.md`, `xen-AGENTS.md`, and `B7`/`B8`/`B9`/`B10` triage records | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Upstream `xen.git` clone (`staging` `5f0b358185`, `stable-4.17..4.22`), `r44`/`r43` source inspection, introducing-commit history, `MAINTAINERS`, `SUPPORT.md`, and `oxenstored` check | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Duplicate searches (`xsa.json` 550 XSAs through XSA-552, `xsa-history.tsv`, `xen-devel` 2023-06..09 and 2024-01..2026-12, `ACTIONS.md`, `JUDGE-QUEUE`, `submissions.md`, `QubesOS/qubes-issues`, `B1..B10`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Transcript audit, DoS-threshold arithmetic verification, writing `TRIAGE.tsv`, `TRIAGE.md`, `FACTS-X44-0254-01.md`, `SUMMARY.md`, and `STATUS`, and syncing to `aws` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |

## Deliverables in `R/XEN-WAVE-TRIAGE-B11-20261222/` on `aws`

- `TRIAGE.tsv`
- `TRIAGE.md`
- `FACTS-X44-0254-01.md`
- `SUMMARY.md`
- `STATUS`

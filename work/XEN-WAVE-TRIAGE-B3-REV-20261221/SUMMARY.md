# XEN-WAVE-TRIAGE-B3-REV-20261221: summary

Independent second-family review of `XEN-WAVE-TRIAGE-B3-20261221` (four Xen leads: `X44-0075-01`, `X44-0322-01`, `V-009-02`, `X44-0078-03`).

Verdict: `VERDICT: changes` (2 agree: `X44-0322-01`, `V-009-02`; 2 changes: `X44-0075-01`, `X44-0078-03`).

## Outcome

- Cross-family provenance verified: `XEN-WAVE-TRIAGE-B3-20261221` ran 77/77 assistant turns on `anthropic/claude-opus-5-5` with zero fallbacks; this review ran 100% on `ai-gateway/gemini/gemini-4-neon` (`xhigh`).
- Core decisions sound across all four leads: all four defects exist in pure upstream Xen code on `r44`, `r43`, `staging` (`28bd01fa26a3`), `stable-4.22` (`59e7e3917930`), and `stable-4.19` (`f671f965a517`); zero missed duplicates across all independent checks; all verdicts, merges, Qubes `kind:priority` (`bug:low`), Xen security policy answers (`yes` for `X44-0075-01`, `no` for the other three), lab gates, and routes are right; all `XL-009` and `XL-004` raw logs match `LAB.md`, and the emulated-run wording for `X44-0322-01` and `V-009-02` is honest; `FACTS-X44-0075-01.md` has no exploit steps or exploit code.
- Required changes before `FACTS-X44-0075-01.md` goes to writer lanes and before the `X44-0078-03` tracker note is drafted:
  1. `X44-0075-01` / `FACTS-X44-0075-01.md`: remove the flawed second fix option (`"check the hook in put_fpu()'s second branch"`) and align line 101 with line 39 on pre-`abf5fb62f7` behavior; add omitted `r43`/`stable-4.19` HVM caller `hvm_emulate_one_mmio()` (`V-008-01`) and qualify line 44's blanket HVM ops claim plus `r44`-only line citations; distinguish unmapped VA `0` (`error_code=0010`) from SMEP enforcement in `Effect`; fix minor line/status/hygiene items (`2072-2076`, completed `XV-008S`, `staging` `28bd01fa26a3`, internal `xenlab`/`XL-009` identifiers).
  2. `X44-0078-03` / `TRIAGE.md` and `TRIAGE.tsv`: fix wrong line citations (`7179-7182` are legacy SSE4.1 `14..17`, not VEX; VEX `14..15` are `7217-7218`), add omitted EVEX `0f3a 14/15` (`7241-7242`), fix `EVEX 0f c5` attribution (`DstReg` `1448-1454`/`1452`, not `DstMem`), and qualify the compiler-independence claim on line 213.

## Independent checks performed

- Source trees verified: `/srv/lanes/xenwave/trees/r44` vs `RELEASE-4.22.0` (`96a1856b5997`), `/srv/lanes/xenwave/trees/r43` vs `RELEASE-4.19.6` (`a7652a8c0c9f`), and a fresh upstream clone of `https://xenbits.xen.org/git-http/xen.git` at `origin/staging` (`28bd01fa26a3`), `origin/stable-4.22` (`59e7e3917930`), and `origin/stable-4.19` (`f671f965a517`), plus `staging` `AGENTS.md` section 5.1 and `SUPPORT.md`, and commits `abf5fb62f7` and `f6cd15188e`.
- Duplicate checks beyond the triage lane: 48-month `xen-devel` thread-index scan covering `2018-03` through `2021-12` plus `2026-11` and `2026-12` (including reading `2026-12/msg01001.html`), Patchwork `xen-devel` API queries (`put_fpu`, `amd_init_ssbd`, `pextr`, `LS_CFG`), five new anonymous `QubesOS/qubes-issues` searches (`ptwr_do_page_fault`, `x86emul_fpu`, `core_set_legacy_ssbd`, `pextrw`, `init_hygon`), fresh `xenbits.xen.org/xsa/xsa.json` (550 entries up to XSA-552), wave-wide `XF*`/`XV-*` grep on `aws`, `earlier-reviews.tsv`, `xsa-history.tsv`, tracker (`origin/main` `01aab43240b3`), `ACTIONS.md`, `submissions.md`, `RECHECK.md`, `JUDGE-QUEUE`, and `GITHUB-SNAPSHOT`.
- Lab evidence audit: directly inspected all 8 raw `.log` and `.serial.log` files and `scripts/xl009-fpu-ptwr/main.c` in `XL-009`, and all EPYC, Dhyana, and PEXTR raw logs plus `scripts/xl004-ssbd/kvm_lscfg_core.c` in `XL-004`.
- Provenance audit: checked `out.jsonl` message-level model records for `XEN-WAVE-TRIAGE-B3-20261221`, `XF44-0075`, `XF44-0077`, `XF44-0078`, `XF44-0322`, `XF43-0102`, `XV-008`, `XV-008S`, `XV-009`, `XV-009B`, `XV-029`, `XL-004` (attempts 1-4 + final), and `XL-009`.

## Model record

| Step | Model |
|---|---|
| Input reading, transcript provenance audit, upstream Xen clone and code verification across all 5 trees, independent duplicate searches, `XL-009`/`XL-004` raw log and script audit, `FACTS-X44-0075-01.md` review, writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`). Every assistant turn of this session ran on it, with no refusal fallback and no subagents. |

Host: `aws2` (`boot_id` `e8ad5338-df7d-4ce8-b79d-67546ebeb636`). Read-only apart from `R/XEN-WAVE-TRIAGE-B3-REV-20261221/` on `aws` and local scratch (scratch upstream clone removed before exit). Nothing posted, commented, mailed, or queued; no Matrix posts; no VMs started.

## Deliverables in R/XEN-WAVE-TRIAGE-B3-REV-20261221/ on aws

- `REVIEW.md`
- `SUMMARY.md`
- `STATUS`

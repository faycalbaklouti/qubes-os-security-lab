# XEN-WAVE-TRIAGE-B3-REV2-20261221: summary

Independent second-family re-review of `XEN-WAVE-TRIAGE-B3-20261221` after it answered `R/XEN-WAVE-TRIAGE-B3-REV-20261221/REVIEW.md` across four Xen leads (`X44-0075-01`, `X44-0322-01`, `V-009-02`, `X44-0078-03`) and `FACTS-X44-0075-01.md`.

Verdict: `VERDICT: accept` (4 of 4 leads `agree`; `FACTS-X44-0075-01.md` confirmed ready for writers).

## Outcome

- **Cross-family provenance verified:** `XEN-WAVE-TRIAGE-B3-20261221` ran 77/77 assistant turns in its initial run (`attempt-1/out.jsonl`) and 60/60 assistant turns in its revision run (`out.jsonl`) on `anthropic/claude-opus-5-5` with zero fallbacks; this re-review ran exclusively on the Google Gemini 4 family (`ai-gateway/gemini/gemini-4-neon` and `ai-gateway/gemini/gemini-4-carbon`).
- **Requested change set 1 (`X44-0075-01` / `FACTS-X44-0075-01.md`, `TRIAGE.md`, `TRIAGE.tsv`) verified clean:**
  - Flawed second fix option (`"check the hook in put_fpu()'s second branch"`) removed from `What a fix has to do, in words` and barred in `What the texts must not say` (citing `ASSERT_UNREACHABLE()` at `r43` `x86_emulate.c:476` for tables without `read_segment`); pre-`abf5fb62f7` ordering (`fic->type = type` after `ops->get_fpu()` succeeded and `fail_if(type == X86EMUL_FPU_fpu && !ops->put_fpu)` passed, before `CR0` checks) aligned across both sections.
  - 4.19-only `hvm_emulate_one_mmio()` (`XV-008` `V-008-01`, `r43` `hvm/emulate.c:2872-2919`, tables `2874-2885`, filter `2901`, `hvm.c:2024-2026`, `mm.c:5210-5230`, `xhci-dbc.c:1230`, `docs/misc/xen-command-line.pandoc:762-773` `share=yes` not security-supported, replaced in 4.22 by `8f36bde2b2` / `hvm/mmio.c:104-109`) added under `Related paths, from source review only` and marked untested; normal PVH/HVM ops claim qualified; `r44` and `r43` line numbers added for `hvm/emulate.c`, `libxl_dm.c`, and `pv/ro-page-fault.c`.
  - Observed not-present instruction-fetch `#PF` at unmapped VA `0` (`L1[0x000] = 0000000000000000`, `[error_code=0010]`, SMEP not involved) separated from inferred SMEP fault on guest-mapped VA `0` (`pv/mm.h:110-182`, `_PAGE_USER` at all four levels for PV64).
  - Minor fixes verified: `x86_emulate.c:2072-2076` (`0xd8..0xdf`), `XV-008S` completed at 11:17 UTC (`needs-lab`, 380/380 turns on `anthropic/claude-opus-5-5`), `staging` head `28bd01fa26a3` (still current), and internal names isolated under `Internal notes (never in a mail or issue)` with `PROOF_URL` for public links.
- **Requested change set 2 (`X44-0078-03` / `TRIAGE.md`, `TRIAGE.tsv`) verified clean:**
  - All seven register-destination encodings reaching `pextr:` accurately cited across `r44`, `r43`, and `staging` (legacy `66 0f3a 14/15` at `r44` `7179-7180`, VEX `14/15` at `7217-7218`, EVEX `0f3a 14/15` at `7241-7242`, EVEX `66 0f c5` at `7232`), separated from unaffected `16/17` and legacy/VEX `0f c5` (`5413-5426`), with `DstMem` (`1499-1508`/`1506`) attributed to `0f3a` forms and `DstReg` (`1448-1454`/`1452`, `decode.c:289`) to `EVEX 0f c5`, and 5 lab-tested vs 2 code-read encodings stated accurately.
  - Compiler-independence claim properly replaced with an accurate qualification of `"=m" (dst.val)` inline-asm dead-store rules vs Debian GCC 14.2.0 `-O2` disassembly and stock `handle_mmio()` rejection.
- **Cosmetic ranges on `X44-0322-01` verified:** `staging` `amd.c:610-663` and `common/smp.c:109-128`, `stable-4.22` `amd.c:640-693`, and `stable-4.19` `amd.c:688-741` all match the code.
- **Writer readiness confirmed:** `FACTS-X44-0075-01.md` passes `style-check --kind issue --repo QubesOS/qubes-issues` on both proposed titles (`rc=0`, 0 FAIL, 0 WARN), has zero exploit steps or exploit code and zero claims beyond the evidence, and is ready for writers (`security@xenproject.org` mail first without patch, then `QubesOS/qubes-issues` Minor bug report `[bug:low]`).

## Independent checks performed

- **Code and git history:** Diffed `R/XEN-WAVE-TRIAGE-B3-20261221/` against `prev-20261221T1120Z/`; checked every cited line across `/srv/lanes/xenwave/trees/r44`, `/srv/lanes/xenwave/trees/r43`, and a fresh partial clone of `https://github.com/xen-project/xen.git` at `origin/staging` (`28bd01fa26a3`), `origin/stable-4.22` (`59e7e3917930`), and `origin/stable-4.19` (`f671f965a517`), plus `git show abf5fb62f7`, `staging:AGENTS.md` section 5.1, `staging:SUPPORT.md`, all `struct x86_emulate_ops` definitions (`priv_op_ops.validate`), and all `subpage_mmio_ro_add()` callers (`xhci-dbc.c:1230` only).
- **Duplicate checks beyond the triage lane:** Full-archive `lore.kernel.org/xen-devel` Atom searches (`ptwr_emulate_ops`, `x86emul_get_fpu`, `hvm_emulate_one_mmio`, `amd_init_ssbd`, `hygon_get_topology`, `X86EMUL_OPC_EVEX_66 AND 0xc5`), live `xenbits.xen.org/xsa/xsa.json` (550 entries through XSA-552), `xsa-history.tsv`, `earlier-reviews.tsv` (`EXP-U4`, `EXP-U56`, `EXP-U71`), tracker (`origin/main` `0427937585cb`), `ACTIONS.md`, `docs/submissions.md`, `RECHECK.md`, `JUDGE-QUEUE/{items,claimed,done,held}`, `GITHUB-SNAPSHOT/INDEX.json`, and all sibling `XEN-WAVE-TRIAGE-*` and `XEN-QI-*` lanes on `aws`.
- **Lab & mechanical checks:** Cross-checked `XL-009/LAB.md` and `XL-004/LAB.md` against `FACTS-X44-0075-01.md`, `TRIAGE.md`, and `TRIAGE.tsv`; validated 11-column TSV structure; ran `~/.omo/agent/skills/qubes-description-quality/tools/style-check` on both proposed `QubesOS/qubes-issues` titles.

## Model record

| Step | Model |
|---|---|
| Initial environment inspection, fetching `REV-1`, `B3` (current and `prev-20261221T1120Z`), and `RECHECK.md`, and creating the partial upstream Xen clone | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`): first 3 completed assistant turns in `out.jsonl` (followed by 11 transient provider errors on `gemini-4-neon` that triggered automatic retry fallback to `gemini-4-carbon`) |
| Loading quality skills and repo guides, auditing `B3` and `XV-008S` transcript provenance, verifying every cited code line across all 5 trees, running independent full-archive `lore.kernel.org/xen-devel` / `xsa.json` / tracker / sibling-triage duplicate checks, verifying `XL-009`/`XL-004` lab records and `style-check` on titles, and writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`): all remaining completed assistant turns of this session (16 turns through record publication), with no subagents |

## Lane rules

- `skills loaded: clear-human-communication qubes-description-quality qubes-code-quality 2026-12-21T12:20:57Z` and `guide read: xen, qubes-vmm-xen 2026-12-21T12:20:57Z` recorded in `NOTES.md` on `aws2` (`boot_id` `e8ad5338-df7d-4ce8-b79d-67546ebeb636`).
- Read-only apart from `R/XEN-WAVE-TRIAGE-B3-REV2-20261221/` on `aws` and local scratch on `aws2` (scratch upstream clone and temporary input copies removed before writing `STATUS`). Nothing posted, commented, opened, mailed, or queued; no subagents started; no Matrix posts; no VMs started.

## Deliverables in R/XEN-WAVE-TRIAGE-B3-REV2-20261221/ on aws

- `REVIEW.md`
- `SUMMARY.md`
- `STATUS` (written last)

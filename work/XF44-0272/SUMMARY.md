# Summary for XF44-0272 (Chunk X44-0272)

- **Chunk:** `X44-0272` (`tree r44`, class `D0`, `xen/arch/x86/cpu/microcode/amd-patch-digests.c:1-370;xen/arch/x86/cpu/microcode/amd.c:1-691`, 1,061 lines, 14 functions)
- **Upstream freshness:** `r44` copies of `amd.c` (`sha256: 6ba33f3d1919b44452c118ea3318d2520ef4777bb8ca62d63d93eaeed542a572`) and `amd-patch-digests.c` (`sha256: 41f93ae1611623ff01eb02b9361d0efb0b8fbc001abd2c1e8d6713c66246fea9`) are byte-identical to `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `119f9b8f47`).

## Counts

| Metric | Count |
|---|---:|
| Functions in chunk (`built=yes`) | 14 |
| `unreachable` (dom0/boot/AP-resume only) | 12 |
| `unreachable` (boot-only `__init`) | 2 |
| `clean` | 0 |
| `lead` | 0 |
| `not-built` | 0 |
| Security leads | 0 |
| Code-note leads | 0 |
| Class changes | 0 |

## Verification

- `ledger_check.py X44-0272 LEDGER.tsv`: `OK X44-0272 rows=14` (verified on both aws2 and `aws`).
- `amd-patch-digests.c`: verified 41/41 entries have strictly ascending `patch_id` values and 32-byte SHA-256 digests.
- `CLASS.md`: confirmed all 14 functions remain non-guest-reachable under Qubes OS defaults (runtime microcode update, CPU hotplug, and S3 paths are gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `xen/arch/x86/platform_hypercall.c:254`; guest MSR paths in `xen/arch/x86/msr.c` do not call `amd.c`; `ucode_probe_amd` and `amd_check_entrysign` are `__init` boot-only).
- `FINDINGS.md`: `No leads` (bug-class checklist items a through l, XSA-433/XSA-471 history, and `r43` diff reviewed with no memory-safety defects found).

## Model Record (from session transcript)

All steps of this lane ran on **`ai-gateway/gemini/gemini-4-neon`** (`xhigh` reasoning effort, no refusal fallbacks occurred; verified from `PI_SESSION_FILE`):

- Input inspection and caller/reachability tracing: `ai-gateway/gemini/gemini-4-neon`
- Class verification (`CLASS.md`): `ai-gateway/gemini/gemini-4-neon`
- Per-function line-by-line audit, bug-class pass (a-l), and XSA/upstream/r43 checks (`LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon`
- Ledger gate verification, summary, and status (`SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon`

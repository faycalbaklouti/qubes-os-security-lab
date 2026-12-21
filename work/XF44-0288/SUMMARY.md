# Summary for Lane XF44-0288 (Chunk X44-0288)

## Scope and Counts

- Chunk: `X44-0288` | tree `r44` (Xen `4.22.0` + Qubes `main` queue) | file `xen/arch/x86/psr.c:1480-1724` (245 lines)
- Total functions reviewed: `11`
- Verdict counts (`LEDGER.tsv`):
  - `unreachable`: `8` (5 dom0-only, 3 boot-only)
  - `lead`: `3` (all 3 are dom0-only `code-note` memory-safety / refcount-lock defects; `0` guest-reachable security leads)
  - `clean`: `0`
  - `not-built`: `0`
- Class changes to G: `0` (all 11 functions remain non-guest-reachable; 8 D0-only and 3 `__init` boot-only functions inside D0 file `xen/arch/x86/psr.c`).
- Gate result: `python3 /srv/lanes/xenwave/ledger_check.py X44-0288 LEDGER.tsv` -> `OK X44-0288 rows=11`.

## Leads Summary (All `code-note`, Non-Security / Dom0-Only)

| Lead ID | Location | Summary | Kind | Defect | Trigger under Qubes defaults |
|---|---|---|---|---|---|
| `X44-0288-01` | `xen/arch/x86/psr.c:1514` | `psr_alloc_cos` ignores `xzalloc_array` failure, leaving `d->arch.psr_cos_ids` NULL for unchecked dereference in `psr_get_val`/`psr_set_val` | `code-note` | `medium` | `low` |
| `X44-0288-02` | `xen/arch/x86/psr.c:1657` | `psr_cpu_fini` (`CPU_DEAD`) frees socket `feat_node` structs via `free_socket_resources` without synchronizing against concurrent PSR domctl/sysctl callers (UAF/`ERR_PTR` deref), and omits `socket < nr_sockets` guard (latent OOB on `CPU_UP_CANCELED`) | `code-note` | `high` | `low` |
| `X44-0288-03` | `xen/arch/x86/psr.c:1495` | `psr_free_cos` ignores `clear_bit` return value on `dom_set` after socket offline/S3, causing `cos_ref` underflow / debug `ASSERT` crash / live COS aliasing and racing with `psr_cpu_init` `spin_lock_init` | `code-note` | `medium` | `low` |

## Additional Non-Lead Observations (Checked, Not Filed as Leads)

- `init_psr` (`psr.c:1533`): checks `opt_cos_max < 1` but does not clamp `opt_cos_max` to `MAX_COS_REG_CNT - 1` (`127`, default is `128` and `psr=...,cos_max:N` is unclamped). Bounded in practice on SDM-compliant Intel CPUs because `CPUID.(0x10, 1|2|3).EDX[15:0] <= 127` and `cat_init_feature`/`mba_init_feature` (chunk `X44-0287`) take `min(opt_cos_max, regs->d & 0xffff)`.
- `psr_free` (`psr.c:1548-1552`): if `psr_cpu_prepare()` fails partway during boot in `psr_presmp_init()` (e.g. `feat_l3` allocated, `feat_l2_cat` OOM), `psr_free()` frees `socket_info` without freeing `feat_l3`/`feat_l2_cat` (one-time ~528-1056 byte boot OOM leak; not a memory-safety corruption defect).
- `psr_cpu_init` (`psr.c:1595-1638`): initializes L3 CAT/L2 CAT/MBA whenever hardware reports them even if only one of `psr=cat|cdp|mba` was requested; on hypothetical heterogeneous sockets where socket 0 enables L3 CDP (`feat_props[FEAT_TYPE_L3_CDP] != NULL`) and a secondary socket fails `cat_init_feature(..., FEAT_TYPE_L3_CDP)`, `feat` is neither stored nor returned to `feat_l3` (small leak, no corruption).
- `psr_domain_free` (`psr.c:1527`): calls `psr_free_rmid(d)` from RCU `complete_domain_destroy` without holding `domctl_lock` or `domain_lock(d)` while another CPU could scan `psr_cmt->rmid_to_dom[]` in `psr_alloc_rmid(d2)`; `d` exclusively owns its `rmid` slot until freed, so this is a lockless store race rather than an OOB/UAF.

## Model Disclosure (From Session Transcript)

- Transcript file: `/root/.omo/agent/sessions/--srv-lanes-XF44-0288--/2026-12-21T06-41-54-812Z_01a29755-d67c-7349-9628-4f341d0c0858.jsonl`
- Assistant model across all turns (class check, source audit, caller/XSM tracing, duplicate/variant checks, ledger and internal lane notes): `ai-gateway/gemini/gemini-4-neon` (reasoning effort `xhigh`; 0 refusal-fallback turns).
- No public prose, upstream patches, or tracker advisories were written by this lane.

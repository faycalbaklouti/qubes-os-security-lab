# Summary - XF44-0315

## Scope

- **Chunk:** `X44-0315`
- **Tree:** `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`); `xen/lib/sha2-256.c` and `xen/include/xen/sha2.h` are byte-identical to upstream `/srv/qubes-lab/repos/xen` `HEAD` (`119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`)
- **File:** `xen/lib/sha2-256.c:1-257` (257 lines, 13 functions: 12 `built=yes`, 1 `built=no`)
- **Initial class:** `D0`
- **Final class:** `D0` (0 class changes)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 13 |
| `clean` | 0 |
| `lead` | 0 |
| `unreachable` | 12 |
| `not-built` | 1 |
| Leads filed | 0 (0 security, 0 `code-note`) |
| Class changes (`D0 -> G`) | 0 |

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0315 LEDGER.tsv`: `OK X44-0315 rows=13` (exit code 0)

## Findings overview

All 12 built functions in `xen/lib/sha2-256.c` (`choose`, `majority`, `e0`, `e1`, `s0`, `s1`, `blend`, `sha2_256_transform`, `sha2_256_init`, `sha2_256_update`, `sha2_256_final`, `sha2_256`) are reachable solely through `check_digest()` (`xen/arch/x86/cpu/microcode/amd.c:144`) during early/pre-SMP boot microcode loading or dom0-only `do_platform_op(XENPF_microcode_update / XENPF_microcode_update2)` gated by `xsm_platform_op(XSM_PRIV)` (`xen/arch/x86/platform_hypercall.c:254` -> `is_control_domain` in `xen/include/xsm/dummy.h:606,98`). No HVM/PVH qube, PV64 stub domain, or PCI-passthrough driver domain can invoke them or feed data into them. The 13th function, `test_sha2_256`, is compiled out (`not-built`) because `CONFIG_SELF_TESTS` is disabled (`CONFIG_DEBUG` unset in Qubes `xen/.config`). Full line-by-line review and mathematical verification of constants, rounds, padding, and bounds found no memory-safety defects (0 leads).

## Model record

Verified from session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0315--/2026-12-21T06-59-29-460Z_01a29765-ee34-7b39-8fdc-8d35d80e32f3.jsonl`):

- **Reachability analysis, line-by-line source audit, ledger generation, verification, and lane notes:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`): 100% of assistant turns (no refusal fallbacks).

# Summary: XF44-0081 (`X44-0081`)

- **Chunk:** `X44-0081` | tree `r44` | class `G` | `xen/arch/x86/xstate.c:1-1095` (1095 lines, 24 functions)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0081 LEDGER.tsv` -> `OK X44-0081 rows=24`

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 24 |
| `clean` | 15 |
| `lead` | 0 |
| `unreachable` | 7 |
| `not-built` | 2 |

- **`clean` (15):** `xsetbv`, `set_xcr0`, `get_xcr0`, `set_msr_xss`, `setup_xstate_comp`, `expand_xsave_states`, `xsave`, `xrstor`, `xsave_enabled`, `valid_xcr0`, `xstate_uncompressed_size`, `xstate_compressed_size`, `handle_xsetbv`, `read_bndcfgu`, `xstate_set_init`.
- **`unreachable` (7):** `get_msr_xss` (sole caller `xstate_check_sizes` not built), `setup_xstate_features` (boot/pCPU init), `compress_xsave_states` (`XSM_PRIV` dom0 restore only), `xstate_alloc_save_area` (vCPU creation/boot only), `xstate_free_save_area` (vCPU teardown/error cleanup only), `xstate_init` (boot/pCPU init), `validate_xstate` (`XSM_PRIV` dom0 restore only).
- **`not-built` (2):** `check_new_xstate`, `xstate_check_sizes` (compiled out because `CONFIG_SELF_TESTS` is disabled in Qubes `xen/.config`).

## Leads by Confidence

None (0 leads).

## Notes & Scope Observations

- **`scope.tsv` reachability refinement:** Class `G` is accurate, and in addition to HVM/PVH qubes, PV64 stub domains also reach `xstate.c` (`handle_xsetbv()` via PV privileged `XSETBV` emulation, `xsave()`/`xrstor()`/`set_xcr0()` on context switch, and `xstate_{un,}compressed_size()` via CPUID leaf `0xd`).
- **Non-security observations recorded in `CHECKLIST.md` / `FINDINGS.md`:**
  - `xrstor()` (`xstate.c:396-401`): commit `d2a95f1c3ef9` removed the `mask & X86_XCR0_X87` check on the `cpu_bug_fpu_ptrs` workaround, causing `handle_xsetbv()` -> `xrstor(curr, mask)` on pre-Fam17h AMD CPUs to clobber the calling guest's own live x87 stack without restoring x87 (guest self-corruption correctness bug only, no cross-domain or host security impact).
  - `expand_xsave_states()` / `compress_xsave_states()` (`xstate.c:184,219,225,252,288,294`): latent uninitialized stack `comp_offsets[]` entries and 32-bit `fls()` in the dead compacted path (`XSTATE_XSAVES_ONLY == 0`, dom0 `XSM_PRIV` only).
  - Out-of-chunk note: `arch_set_info_hvm_guest()` (`xen/arch/x86/hvm/domain.c:250-288`) accepts `CR4.PKE=1` on `VCPUOP_initialise` without forcing `X86_XCR0_PKRU` into `xcr0_accum` as `hvm_set_cr4()` (`hvm.c:2540`) does.

## Model Record (from session transcript)

- **Source review, caller/input tracing, bug-class audit, and deliverables (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (all assistant turns in `PI_SESSION_FILE`).
- **No submitted code/prose or judge queue items were written** (source-only audit wave with 0 security leads).

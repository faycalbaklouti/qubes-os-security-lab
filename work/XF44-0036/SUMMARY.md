# Summary — Chunk X44-0036 (`xen/arch/x86/hvm/hvm.c:1487-2977`)

- **Chunk**: `X44-0036` | tree `r44` | class `G` | `xen/arch/x86/hvm/hvm.c:1487-2977` (1,491 lines, 27 functions)
- **Ledger gate**: `OK X44-0036 rows=27` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0036 LEDGER.tsv`)
- **Scope note check**: `scope.tsv` describes `xen/arch/x86/hvm/hvm.c` as class `G` ("HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"). This is accurate for the file as a whole; within this chunk, 22 of 27 functions are reachable from HVM/PVH guests (or their stub domains / RCU domain teardown), while 5 are unreachable under Qubes defaults (`hvm_load_cpu_msrs`, `hvm_vcpu_initialise`, and `hvm_mapped_guest_frames_mark_dirty` are dom0-only via `XSM_PRIV` domctls; `hvm_register_CPU_save_and_restore` is `__initcall`; `hvm_map_guest_frame_ro` is nested-virtualization-only).

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 27 |
| `clean` | 20 |
| `lead` | 2 |
| `unreachable` | 5 |
| `not-built` | 0 |

## Leads by Confidence

1. **LEAD X44-0036-01** — `xen/arch/x86/hvm/hvm.c:2284` (`hvm_set_cr0`): `defect: medium`, `trigger under Qubes defaults: high` (host DoS severity pending bare-metal Intel/AMD test).
   - `hvm_set_cr0()` allows any unprivileged HVM/PVH guest to retain `X86_CR0_CD` (and `X86_CR0_NW`) into `v->arch.hvm.guest_cr[0]`, which `vmx_update_guest_cr()` (`vmx.c:1768-1770`) and `svm_update_guest_cr()` (`svm.c:126-129`) write directly into VMCS `GUEST_CR0` / SVM `VMCB._cr0`. For Intel driver domains (`sys-net`/`sys-usb` with IOMMU + PCI passthrough), `hvm_set_cr0()` (`2387-2392`) also calls `vmx_handle_cd()` -> `wbinvd()` (`vmx.c:1512`) on every `CR0.CD` `0 -> 1` toggle without checking `!iommu_snoop` or `X86_FEATURE_XEN_SELFSNOOP` (unlike `vmx_wbinvd_intercept` and the 2025 `memory_type_changed` fix `2d779cabdd`). Separately, `hvm_set_cr0()` fails to reject the architecturally illegal `CD=0, NW=1` combination with `#GP(0)`, causing hardware VM-entry failure / guest crash. Same defect exists in `r43` and newest upstream (`119f9b8f47`).
2. **LEAD X44-0036-02** — `xen/arch/x86/hvm/hvm.c:2896` (`task_switch_load_seg`): `defect: medium`, `trigger under Qubes defaults: low` (duplicate of prior tracker code note `ENTRY-XEN-20261217` `LEAD-01`, downgraded to `bug:low` after bare-metal Intel/AMD testing).
   - Unbounded `do { ... } while` accessed-bit `cmpxchg(&pdesc->b, ...)` retry loop on a guest-writable descriptor without preemption, unlike `protmode_load_seg()` (`x86_emulate.c:1023-1044`). Present identically in `r43` and newest upstream (`119f9b8f47`).

## Non-Lead Latent Notes (Unreachable / Non-Security Under Qubes Defaults)

- `_hvm_map_guest_frame()` (`hvm.c:2739-2746`): when `permanent=1` and `writable && *writable`, `track` is added to `d->arch.hvm.write_map.list` before `__map_domain_page_global(page)` is checked; if `__map_domain_page_global` returns `NULL`, `put_page(page)` runs while `track` remains on `write_map.list` (latent UAF/leak). Unreachable under Qubes defaults because `permanent=1` is only passed by nested VMX/SVM (disabled under Qubes defaults) and release `NDEBUG` builds use directmap for low MFNs.
- `hvm_inject_event()` (`hvm.c:1774-1778`) via `XEN_DMOP_inject_event` (`dm.c:302-323`): stub domain can pass arbitrary `type`/`vector`/`error_code` without validation in `dm.c`, which would trip debug `ASSERT`s (`CONFIG_DEBUG=y`), but Qubes ships `CONFIG_DEBUG=n` and on release builds hardware VM-entry checks only crash the stub domain's own target HVM guest.

## Model Record

- Source review, caller/input tracing, `LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`: `ai-gateway/gemini/gemini-4-neon` (from session transcript `/root/.omo/agent/sessions/--srv-lanes-XF44-0036--/2026-12-21T00-21-02-570Z_01a295f9-23ea-78cc-9aa6-6dbc27ef24bf.jsonl`; no refusal fallbacks occurred).
- No patches, PR texts, issues, comments, or user-facing tracker documents were written (source-review lane only).

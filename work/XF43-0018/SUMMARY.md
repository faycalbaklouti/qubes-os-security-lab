# Summary — Lane XF43-0018 (Chunk X43-0018)

- **Chunk:** `X43-0018` | tree `r43` (Xen `4.19.6` + `qubes-vmm-xen` `release4.3` rel 9) | class `G` | `xen/arch/x86/hvm/hvm.c:1471-2871` (1,401 lines)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0018 LEDGER.tsv` -> `OK X43-0018 rows=29`

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 29 |
| `clean` | 17 |
| `lead` | 4 |
| `unreachable` | 8 |
| `not-built` | 0 |

Unreachable breakdown (all `built=yes` in Qubes `r43`):
- Boot-only `__initcall`: `hvm_register_CPU_save_and_restore` (1)
- Dom0-only (`XSM_PRIV` domctls; `CONFIG_MEM_SHARING` not built): `hvm_load_cpu_msrs`, `hvm_vcpu_initialise`, `hvm_mapped_guest_frames_mark_dirty` (3)
- Shadow-paging only (`# CONFIG_SHADOW_PAGING is not set`, all HVM/PVH domains use HAP): `domain_exit_uc_mode`, `hvm_set_uc_mode`, `hvm_shadow_handle_cd` (3)
- Nested virtualisation only (`nested_hvm` off by default in Qubes): `hvm_map_guest_frame_ro` (1)

## Leads by Confidence

### High defect, high trigger under Qubes defaults
- **`X43-0018-02`** (`xen/arch/x86/hvm/hvm.c:1752`, `hvm_inject_event`): Unvalidated `XEN_DMOP_inject_event` fields from a PV64 stub domain (`dm.c:301-322` -> `hvm_do_resume` -> `hvm_inject_event`) bypass `ASSERT()`-only checks in release builds, allowing a release-build host `BUG_ON()` panic in `vmx.c:3087` (`get_instruction_length()`) on Intel CPUs supporting 0-length software event injection (`IA32_VMX_MISC` bit 30), plus immediate `ASSERT()` host panics on `CONFIG_DEBUG=y` builds. Present in `r43`, `r44`, and newest upstream `dev-qubes`. **Duplicate** of tracker items `EXP-U19-05`, `X44-0035-01`, and `X44-0060-01` (verified by `XV-004`).

### High defect, low trigger under Qubes defaults
- **`X43-0018-01`** (`xen/arch/x86/hvm/hvm.c:2025`, `hvm_hap_nested_page_fault`, Qubes patch `0301`): Passes unvalidated `gla` (always `~0UL` on AMD SVM; `~0ULL` or target VA on Intel VMX when `!npfec.gla_valid` or `npfec.kind == npfec_kind_in_gpt`) to `subpage_mmio_write_accept(mfn, gla)` and `hvm_emulate_one_mmio(mfn_x(mfn), gla)`, crashes the domain on `X86EMUL_EXCEPTION`, and dispatches into Qubes patch `0301`'s `mmio_ro_emulated_write()`/`subpage_mmio_write_emulate()` (`xen/arch/x86/mm.c:5179-5255`) which omits `+ offset` (writing allowed stores to page offset `0`, bypassing subpage R/O protection when offset `0` is R/O) and omits `bytes <= MMIO_RO_SUBPAGE_GRAN` (`ASSERT_UNREACHABLE()` on aligned `>8`-byte SSE/AVX writes). **Fixed in `r44` (Xen 4.22.0) and upstream** by commits `8f36bde2b2`, `38d0780979`, and `8dbd9966f8`, but **all three fixes are missing from Qubes R4.3 (`r43`)**. Partially overlaps tracker item `C-01` (`audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:32,154`), which only noted `38d0780979` (`mm.c` missing `+ offset`) and did not document `8f36bde2b2` (`hvm.c:2024-2030`) or `8dbd9966f8` (`bytes > 8`). Trigger requires non-default `dbgp=xhci,share=yes`.
- **`X43-0018-04`** (`xen/arch/x86/hvm/hvm.c:2805`, `hvm_unmap_guest_frame`): On `permanent=true` unmaps, derives `struct domain *d = page_get_owner(page)` instead of the mapping domain and locks `d->arch.hvm.write_map.lock` / walks `d->arch.hvm.write_map.list` without checking `is_hvm_domain(d)`. When `page` belongs to a foreign PV domain (`p2m_map_foreign`) or `dom_cow` (`p2m_ram_shared`), this causes `arch.pv`/`arch.hvm` union type confusion (`domain.h:327-330`), corrupting `d->arch.pv` and crashing Xen; when `page` belongs to another HVM domain, it searches the wrong domain's list and leaks/corrupts `write_map` tracking entries. Present identically in `r43`, `r44`, and newest upstream `dev-qubes`. **New finding** (not in `/srv/qubes-lab/tracker`; missed by `XF44-0036`). Trigger requires nested virtualisation (off by default in Qubes) plus `p2m_map_foreign` in an HVM domain or `CONFIG_MEM_SHARING` (disabled).

### Medium defect, low trigger under Qubes defaults
- **`X43-0018-03`** (`xen/arch/x86/hvm/hvm.c:2772`, `_hvm_map_guest_frame`): On the `permanent=true` writable mapping path, inserts `track` into `d->arch.hvm.write_map.list` before calling `__map_domain_page_global(page)` and fails to remove/free `track` when `__map_domain_page_global()` returns `NULL`, leaking `track` permanently with a dangling `struct page_info *page` pointer. Present identically in `r43`, `r44`, and newest upstream `dev-qubes`. Previously noted in `work/XF44-0036/SUMMARY.md:26` and `work/XV-004/SPOTCHECK.tsv:27`. Trigger requires nested virtualisation (off by default) and `vmap()` failure (`NDEBUG` directmap avoids `vmap()` for MFNs below the directmap limit).

## `scope.tsv` Reachability Check
`scope.tsv` classifies `xen/arch/x86/hvm/hvm.c` as class `G` ("HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"). Class `G` is accurate, with two refinements for lines `1471-2871`:
1. **Additional untrusted domain classes reach this range:** PV64 stub domains reach `hvm_inject_event()` via `XEN_DMOP_inject_event` -> `hvm_do_resume()` and configure `HVM_PARAM_TRIPLE_FAULT_REASON` read by `hvm_triple_fault()`; PCI-passthrough driver domains (`sys-net`, `sys-usb`) specifically reach `hvm_hap_nested_page_fault()`'s `p2m_mmio_direct` / `subpage_mmio_write_accept()` branch (when `dbgp=xhci,share=yes`) and `hvm_set_cr0()`'s `handle_cd` path.
2. **Additional unreachable sub-paths:** Shadow paging (`# CONFIG_SHADOW_PAGING is not set`) is also disabled by default (rendering `domain_exit_uc_mode`, `hvm_set_uc_mode`, and `hvm_shadow_handle_cd` unreachable), and 4 functions (`hvm_load_cpu_msrs`, `hvm_register_CPU_save_and_restore`, `hvm_vcpu_initialise`, `hvm_mapped_guest_frames_mark_dirty`) are boot-only or dom0-only (`XSM_PRIV`).

## Model Record (from session transcript)
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns in `PI_SESSION_FILE`, no refusal fallbacks occurred).
- **Steps performed by `ai-gateway/gemini/gemini-4-neon`:** Sequential audit of all 29 functions (`LEDGER.tsv`, `LEDGER.times`), bug-class checklist pass (`CHECKLIST.md`), lead/variant/duplicate/r44 analysis (`FINDINGS.md`), ledger gate check, and summary (`SUMMARY.md`). No submitted patches or public prose were written (internal analysis only).

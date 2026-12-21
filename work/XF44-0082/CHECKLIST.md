# Bug-Class Checklist — X44-0082 (`xen/include/public/arch-x86/hvm/save.h:1-645`)

Chunk scope: `xen/include/public/arch-x86/hvm/save.h:1-645` (r44, Xen 4.22.0 + qubes-vmm-xen `main` queue; 0 lines changed vs r43; 0 Qubes patches touching it).
Functions in chunk: `_hvm_hw_fix_cpu` (`263-285`) and `__HVM_SAVE_FIX_COMPAT_CPU` (`287`, macro-expanded from `DECLARE_HVM_SAVE_TYPE_COMPAT`).

## Scope and Reachability Note Audit
- `scope.tsv` lists `xen/include/public/arch-x86/hvm/save.h` as class `G` because the header is included by guest-reachable HVM emulation compile units (whose runtime state embeds structs defined here, e.g., `struct hvm_hw_vpic`, `union vioapic_redir_entry`, `struct hvm_hw_lapic`, `struct hvm_hw_pit`, `struct hvm_hw_rtc`, `struct hvm_hw_pmtimer`, `struct hvm_hw_pci_irqs`, `struct hvm_hw_isa_irqs`, `struct hvm_hw_pci_link`).
- However, both functions compiled from this header (`_hvm_hw_fix_cpu` and `__HVM_SAVE_FIX_COMPAT_CPU`) are only invoked from `hvm_load_cpu_ctxt()` (`xen/arch/x86/hvm/hvm.c:1042`) -> `hvm_load()` (`xen/arch/x86/hvm/save.c:363`) -> `XEN_DOMCTL_sethvmcontext` (`xen/arch/x86/domctl.c:477`), which is gated by `xsm_domctl(XSM_PRIV)` (`xen/common/domctl.c:550`). The only other caller of `hvm_load()` is `hvm_copy_context_and_params()` (`xen/arch/x86/hvm/hvm.c:5446`), which is compiled out (`# CONFIG_MEM_SHARING is not set` in `xen/.config`) and also dom0-only (`XEN_DOMCTL_mem_sharing_op`).
- Under Qubes OS defaults (`# CONFIG_XSM is not set`), `xsm_default_action(XSM_PRIV, current->domain, d)` (`xen/include/xsm/dummy.h:97-100`) permits only `is_control_domain(src)` (dom0). No HVM/PVH qube, PV64 stub domain, or driver domain can reach either function.

## a. Sizes, counts, and indices from a guest
- Checked `_hvm_hw_fix_cpu(void *h, uint32_t size)` (`save.h:263-285`) and `__HVM_SAVE_FIX_COMPAT_CPU(void *h, uint32_t size)` (`save.h:287`, expanded at `xen/include/public/hvm/save.h:48-50`):
  - `sizeof(struct hvm_hw_cpu) == 1032`, `sizeof(struct hvm_hw_cpu_compat) == 1016`.
  - Caller `hvm_load_cpu_ctxt()` (`xen/arch/x86/hvm/hvm.c:1029,1042`) passes a stack `struct hvm_hw_cpu ctxt` (1032 bytes) to `hvm_load_entry_zeroextend(CPU, h, &ctxt)`.
  - `_hvm_load_entry` (`xen/arch/x86/include/asm/hvm/save.h:65-85`) first runs `_hvm_check_entry(h, HVM_SAVE_CODE(CPU), 1032, false)` (`save.c:423-452`), enforcing `desc->length <= 1032` and `desc->length <= h->size - h->cur - sizeof(*desc)`, then `_hvm_read_entry(h, &ctxt, 1032)` copies `desc->length` bytes and zero-fills the remaining bytes up to 1032.
  - Only when `desc_->length != 1032` does it invoke `HVM_SAVE_FIX_COMPAT(CPU, &ctxt, desc_->length)`.
  - Inside `_hvm_hw_fix_cpu`: when `size == 1016`, the backwards in-place move copies `cmp.error_code` (offset 1012..1015 -> 1020..1023), `cmp.pending_event` (1008..1011 -> 1016..1019), `cmp.tsc` (1000..1007 -> 1008..1015), zeroes `nat.msr_tsc_aux` (1000..1007), and sets `nat.flags = XEN_X86_FPU_INITIALISED` (1024..1027). All accesses remain strictly within the 1032-byte `struct hvm_hw_cpu` object; no overflow, truncation, signedness error, or out-of-bounds access occurs.
  - Note (dom0-only edge case): for `size` in `1025..1031` (malformed truncated modern record from dom0), `_hvm_load_entry` still enters `_hvm_hw_fix_cpu` because `desc_->length != 1032`, and line 282 overwrites `ucpu->nat.flags = XEN_X86_FPU_INITIALISED` (intended for pre-4.7 1024-byte records). No memory safety issue; dom0-only.
- Checked all array sizes and constants in `save.h`: `fpu_regs[512]` (41, 155), `VIOAPIC_NUM_PINS 48` (367), `hvm_hw_lapic_regs.data[1024]` (403), `hvm_hw_pci_irqs.i[16 / sizeof(unsigned long)]` (419, 128 bits for 32 devices * 4 INTx), `hvm_hw_isa_irqs.i[1]` (432, >=16 bits), `hvm_hw_pci_link.route[4]` (446), `hvm_hw_pit.channels[3]` (470), `RTC_CMOS_SIZE 14` (482), `HPET_TIMER_NUM 3` (500, `res5[4*(24-HPET_TIMER_NUM)]`), `MTRR_VCNT 8` / `NUM_FIXED_MSR 11` (543-544), `sint_msr[16]` / `stimer_*[4]` (594-596), `hvm_msr.msr[XEN_FLEX_ARRAY_DIM]` (623), `HVM_SAVE_CODE_MAX 20` (633). All typecodes `1..20` fit within `HVM_SAVE_CODE_MAX + 1`.
- Leads produced: none.

## b. Guest-controlled array indices without speculation barriers
- Neither `_hvm_hw_fix_cpu` (`save.h:263-285`) nor `__HVM_SAVE_FIX_COMPAT_CPU` (`save.h:287`) performs any array indexing or branches on guest-controlled indices.
- Leads produced: none.

## c. Guest memory handling (double fetch, copy_from_guest, guest_handle_okay)
- Neither function touches guest handles or guest memory directly; `_hvm_hw_fix_cpu` operates solely on the hypervisor stack copy `struct hvm_hw_cpu ctxt` populated from the `xmalloc_bytes` buffer copied once by `XEN_DOMCTL_sethvmcontext` (`xen/arch/x86/domctl.c:469`).
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- Both functions operate on a caller-local stack buffer (`ctxt` in `hvm_load_cpu_ctxt`) while the target domain is paused (`domain_pause(d)` at `xen/arch/x86/domctl.c:476`). No shared state is accessed in these functions.
- Checked shared bitfields in runtime-embedded structs defined in this header:
  - `struct hvm_hw_vpic` (`save.h:294-340`): `poll` (bitfield at byte +5) shares its storage byte with `readsel_isr`, `auto_eoi`, `rotate_on_auto_eoi`, `special_fully_nested_mode`, `special_mask_mode`, and `is_master`. The unlocked read-modify-write of `vpic->poll = 0` in `xen/arch/x86/hvm/vpic.c:335-338` is a bug in `vpic.c` (outside this chunk and already tracked in `XEN-KITS-PUBLIC/council/evidence-vpic.md`), not in `save.h`.
  - `union vioapic_redir_entry` (`save.h:349-365`): accessed under `d->arch.hvm.irq_lock` in `vioapic.c`.
  - `struct hvm_hw_pit` (`save.h:456-473`), `struct hvm_hw_rtc` (`save.h:483-491`), `struct hvm_hw_pmtimer` (`save.h:530-534`): byte/integer fields protected by their respective device locks in `emul-i8254.c`, `rtc.c`, `pmtimer.c`.
- Leads produced: none.

## e. Reference counts
- Neither function acquires or releases any domain, page, grant, or RCU reference.
- Leads produced: none.

## f. Error paths leaving state half-updated
- `_hvm_hw_fix_cpu` has no error path (always returns `0`) and only mutates the caller's stack copy `ctxt`, which `hvm_load_cpu_ctxt` discards on any subsequent validation failure before applying state to `v`.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Neither function contains loops or performs unbounded work (`O(1)` straight-line assignments).
- Leads produced: none.

## h. ASSERT(), BUG(), BUG_ON(), domain_crash(), and panic() paths
- `_hvm_hw_fix_cpu` (`save.h:263-285`) contains no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`.
- For non-compat `DECLARE_HVM_SAVE_TYPE` declarations in `save.h` (lines 29, 342, 385, 400, 406, 424, 437, 450, 475, 493, 523, 536, 553, 587, 599, 608, 614), the macro in `xen/include/public/hvm/save.h:55-57` defines `__HVM_SAVE_FIX_COMPAT_<x>` containing `BUG();`, guarded at all call sites by compile-time constant `HVM_SAVE_HAS_COMPAT(x)` (`sizeof(cpt) - 1 == 0`) in `_hvm_load_entry` (`xen/arch/x86/include/asm/hvm/save.h:73,77`), so the compiler eliminates those dead calls completely (verified in `meta/r44/build/dwarf-functions.tsv`: only `__HVM_SAVE_FIX_COMPAT_CPU` and `_hvm_hw_fix_cpu` are compiled into `xen-syms`).
- Leads produced: none.

## i. Uninitialized data copied to a guest (padding, partial structures)
- Audited every struct in `xen/include/public/arch-x86/hvm/save.h` for implicit padding (checked with gcc on both x86_64 and i386):
  - `struct hvm_save_header` (24B), `struct hvm_hw_cpu` (1032B, explicit `pad0`), `struct hvm_hw_cpu_compat` (1016B), `struct hvm_hw_vpic` (8B, 7 bits + 1 unnamed padding bit in byte +5), `union vioapic_redir_entry` (8B), `struct hvm_hw_vioapic` (400B), `struct hvm_hw_lapic_regs` (1024B), `struct hvm_hw_pci_irqs` (16B), `struct hvm_hw_isa_irqs` (8B), `struct hvm_hw_pci_link` (8B, explicit `pad0[4]`), `struct hvm_hw_pit` (56B, explicit `pad0`), `struct hvm_hw_rtc` (24B, explicit `pad0`), `struct hvm_hw_hpet` (1048B), `struct hvm_hw_pmtimer` (8B), `struct hvm_hw_mtrr` (240B), `struct hvm_hw_cpu_xsave` (600B), `struct hvm_viridian_domain_context` (32B), `struct hvm_viridian_vcpu_context` (216B, explicit `_pad[7]`), `struct hvm_vmce_vcpu` (32B), `struct hvm_tsc_adjust` (8B).
  - Non-security/dom0-only layout observations (both violate the comment in `public/hvm/save.h:15-18` requiring 8-byte multiple size and identical 32/64-bit layout):
    1. `struct hvm_hw_lapic` (`save.h:392-398`): ends with `uint32_t pending_esr` at offset 24 with no explicit `uint32_t pad0`, yielding 4 bytes of unnamed trailing padding on x86_64 (`sizeof == 32`) vs `sizeof == 28` on 32-bit x86. In `vlapic.c:1591`, `hvm_save_entry(LAPIC, ...)` copies `v->arch.hvm.vlapic.hw` (allocated zeroed with `xzalloc` as part of `struct vcpu`), so those 4 bytes are zero on save. Only exposed via dom0-only `XEN_DOMCTL_gethvmcontext[_partial]`.
    2. `struct hvm_msr` (`save.h:617-624`): `uint32_t count` followed by 8-byte-aligned `struct hvm_one_msr msr[]`, leaving 4 bytes of unnamed alignment padding at offsets 4..7 on x86_64 (`offsetof(msr) == 8`, vs `offsetof(msr) == 4` on 32-bit x86). In `hvm_save_cpu_msrs()` (`xen/arch/x86/hvm/hvm.c:1408-1486`), `h->data` is allocated with `xmalloc_bytes` (uninitialized) and offsets 4..7 are never written, leaking 4 uninitialized Xen heap bytes to dom0 on `XEN_DOMCTL_gethvmcontext[_partial]`. Already noted as a dom0-only non-security bug in `XF44-0035/CHECKLIST.md:75`; dom0 is trusted under Qubes threat model.
    3. `struct hvm_hw_vpic` (`save.h:315-333`): 7 1-bit bitfields in byte +5 leave 1 unnamed padding bit (bit 7), zeroed at domain allocation (`xzalloc`). Only copied out via dom0-only `XEN_DOMCTL_gethvmcontext[_partial]`.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- `CONFIG_PV32` is disabled in Qubes `xen/.config`, and dom0 is 64-bit; `XEN_DOMCTL_sethvmcontext`/`gethvmcontext` are dom0-only.
- The 32-bit vs 64-bit ABI layout mismatch on `struct hvm_hw_lapic` (`28` vs `32` bytes) and `struct hvm_msr` (`offsetof(msr) == 4` vs `8`) is noted under (i) above; it affects only 32-bit dom0 tools parsing raw save streams and has no Qubes security impact (Qubes dom0 is 64-bit and trusted).
- `_hvm_hw_fix_cpu` handles backwards compatibility with pre-3.4 (`hvm_hw_cpu_compat`, 1016 bytes) and pre-4.7 (1024 bytes) save records; it does not interact with PV guests or other vCPUs concurrently (`domain_pause(d)` is held).
- Leads produced: none.

## k. XSM checks
- Both chunk functions are only reachable through `XEN_DOMCTL_sethvmcontext` (`xen/arch/x86/domctl.c:455-483`), which goes through `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`).
- Verified `xen/common/domctl.c:377-552` and `xen/include/xsm/dummy.h:151-175`: `XEN_DOMCTL_sethvmcontext`, `XEN_DOMCTL_gethvmcontext`, `XEN_DOMCTL_gethvmcontext_partial`, and `XEN_DOMCTL_set_ext_vcpucontext` all fall through to `xsm_domctl(XSM_PRIV, d, op)` -> `is_control_domain(current->domain)`. Neither a PV64 stub domain (`XSM_DM_PRIV`) nor a driver domain nor an HVM/PVH guest can pass this check.
- Leads produced: none.

## l. Chunk XSA history re-check
- `xsa-history.tsv` lists zero XSAs (`-`) for `xen/include/public/arch-x86/hvm/save.h`.
- Checked adjacent `xen/arch/x86/hvm/save.c`, which lists `XSA-463` (and recent upstream commit `811d4c7a28` fixing `d->vcpu[0] == NULL` in `hvm_save`/`hvm_load`, outside this header). Also checked `earlier-reviews.tsv` (`XEN-KITS-PUBLIC/council/evidence-vpic.md:42`), which cites `struct hvm_hw_vpic` bitfield layout in `save.h:309-333` only as supporting context for the unlocked `vpic->poll = 0` race in `xen/arch/x86/hvm/vpic.c:335-338`.
- Compared `r43` and `r44`: `xen/include/public/arch-x86/hvm/save.h` is byte-identical between `r43` and `r44`. Compared `r44` against newest upstream (`dev-qubes` 4.23-unstable): only `struct hvm_hw_rtc` gained `uint8_t century; uint8_t pad1[7];` (commit `f2ff80877f`).
- Leads produced: none.

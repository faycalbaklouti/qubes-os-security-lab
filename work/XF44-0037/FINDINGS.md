# Findings - X44-0037

Chunk: `X44-0037` | tree `r44` | class `G` | `xen/arch/x86/hvm/hvm.c:2978-4456`

---

## LEAD X44-0037-01 | xen/arch/x86/hvm/hvm.c:3595 | Oversized `array_index_nospec` bound (88 vs 11) on `uint64_t *fixed_range_base` in `hvm_msr_read_intercept`

- **Path from attacker to line:**
  1. HVM or PVH guest kernel executes `RDMSR` with arbitrary 32-bit `%ecx` (`msr`).
  2. VM exit enters `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4632`, `EXIT_REASON_MSR_READ`) or `svm_do_msr_access()` (`xen/arch/x86/hvm/svm/svm.c:2051`, `VMEXIT_MSR`), or instruction emulation calls `hvmemul_read_msr()` (`xen/arch/x86/hvm/emulate.c:2419`).
  3. Caller invokes `hvm_msr_read_intercept(msr, &msr_content)` (`xen/arch/x86/hvm/hvm.c:3529`).
  4. `guest_rdmsr()` (`hvm.c:3539`) returns `X86EMUL_UNHANDLEABLE` for MTRR MSRs; execution reaches `switch ( msr )` (`hvm.c:3544`) and lines `3590-3604`.

- **What the attacker controls and what goes wrong:**
  The attacker controls the 32-bit `msr` value in `%ecx`. In `struct mtrr_state` (`xen/arch/x86/include/asm/mtrr.h:32-36`), `fixed_ranges` is an 88-byte array of 1-byte `mtrr_type` (`u8`) entries, accessed via `uint64_t *fixed_range_base` (which has only `NUM_FIXED_MSR == 11` `uint64_t` elements):
  ```c
  /* xen/arch/x86/include/asm/mtrr.h:14,32-36 */
  typedef u8 mtrr_type;
  #define NUM_FIXED_RANGES 88
  #define NUM_FIXED_MSR 11
  struct mtrr_state {
      struct mtrr_var_range *var_ranges;
      mtrr_type fixed_ranges[NUM_FIXED_RANGES];
  ```
  In `hvm_msr_read_intercept()` (`xen/arch/x86/hvm/hvm.c:3537, 3590-3604`):
  ```c
      fixed_range_base = (uint64_t *)v->arch.hvm.mtrr.fixed_ranges;
  ...
      case MSR_MTRRfix16K_80000:
      case MSR_MTRRfix16K_A0000:
          if ( !d->arch.cpuid->basic.mtrr )
              goto gp_fault;
          index = msr - MSR_MTRRfix16K_80000;
          *msr_content = fixed_range_base[array_index_nospec(index + 1,
                                     ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges))];
          break;
      case MSR_MTRRfix4K_C0000...MSR_MTRRfix4K_F8000:
          if ( !d->arch.cpuid->basic.mtrr )
              goto gp_fault;
          index = msr - MSR_MTRRfix4K_C0000;
          *msr_content = fixed_range_base[array_index_nospec(index + 3,
                                     ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges))];
          break;
  ```
  `ARRAY_SIZE(v->arch.hvm.mtrr.fixed_ranges)` evaluates to `88` (`NUM_FIXED_RANGES`), not `11` (`NUM_FIXED_MSR` = `sizeof(fixed_ranges) / sizeof(*fixed_range_base)`). Consequences:
  - `shown`: `array_index_nospec(..., 88)` allows indices `11..87` on `uint64_t *fixed_range_base` without masking them to zero, which spans byte offsets `88..703` from `fixed_ranges` — up to **616 bytes (77 qwords) past the end of `fixed_ranges`**.
  - `inferred`: Under Spectre v1 branch misprediction of `switch (msr)` into either `case MSR_MTRRfix16K_80000` (`msr` in `0x262..0x2ae`) or `case MSR_MTRRfix4K_C0000...MSR_MTRRfix4K_F8000` (`msr` in `0x270..0x2bc`), Xen speculatively reads up to 616 bytes past `v->arch.hvm.mtrr.fixed_ranges` inside `struct vcpu` (`pat_cr`, `hvm_io`, `viridian`, and subsequent `struct arch_vcpu` fields such as `guest_table` MFN, host `cr3`, and `xsave_area` Xen heap pointer), defeating the `CONFIG_SPECULATIVE_HARDEN_ARRAY` mitigation added by commit `f178a00c30`.

- **Preconditions under Qubes defaults:**
  Any default HVM or PVH qube (`d->arch.cpuid->basic.mtrr == 1` by default, `CONFIG_HVM=y`, `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`). Requires only guest kernel execution (`RDMSR`) and a CPU susceptible to Spectre v1 bounds-check bypass on the compiled switch branch. Whether a specific host CPU and compiled switch lowering in the shipped Qubes Xen binary expose a usable speculative disclosure gadget from `*msr_content` was not established by source review alone.

- **Decisive observation for a lab test:**
  Disassemble `hvm_msr_read_intercept` in the built Qubes `xen-syms` binary and confirm that the `cmp`/`sbb` nospec mask in the `MSR_MTRRfix16K` and `MSR_MTRRfix4K` branches compares against `$0x58` (88) instead of `$0x0b` (11) while scaling the index by 8 (`(%reg,%rax,8)`), and verify on hardware (or microarchitectural test) whether mispredicted `RDMSR` with `msr` in `0x270..0x2bc` brings cache lines from `v + offsetof(arch.hvm.mtrr.fixed_ranges) + 88..703` into L1D.

- **Duplicate search:**
  - Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, 4.23-unstable): **unfixed** — identical code at `xen/arch/x86/hvm/hvm.c:3597-3598` and `3604-3605`. `git log -L 3592,3606:xen/arch/x86/hvm/hvm.c` shows the bug was introduced in commit `f178a00c30` ("x86/hvm: block speculative out-of-bound accesses", 2019-02-12) and never modified since.
  - `xsa-history.tsv`: XSA-108 touched `hvm_msr_read_intercept` for x2APIC MSR bounds; no XSA covers this MTRR `array_index_nospec` bound mismatch.
  - Tracker grep (`/srv/qubes-lab/tracker`): **no duplicate** — `fixed_range_base` has 0 hits; `work/XFC-0003/FINDINGS.md:75` even cited `hvm_msr_read_intercept()` (`hvm.c:3595-3612`) as an example of properly hardened nospec code without spotting the `88` vs `11` error.

- **Comparison with `r43`:**
  Identical bug in `r43` at `xen/arch/x86/hvm/hvm.c:3620-3621` and `3627-3628`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/hvm.c:hvm_msr_read_intercept`: checked `vmx_msr_read_intercept` (`vmx.c:3445`, no array indexing), `hvm_msr_write_intercept` (`hvm.c:3642`, missing `array_index_nospec` completely — reported as `LEAD X44-0037-02`), `svm_msr_read_intercept` (`svm.c:1662`, has unhardened `d->arch.hvm.svm.osvw.raw[msr - MSR_AMD_OSVW_ID_LENGTH]` at `svm.c:1831`, outside this chunk), `nvmx_msr_read_intercept` (`vvmx.c:2161`, nested VMX off by default).
  - `xenidx.py query --tree r44 "array_index_nospec with ARRAY_SIZE on byte array cast to uint64_t pointer"` + tree-wide grep of `array_index_nospec.*ARRAY_SIZE`: checked all 9 other occurrences in `xen/` (`p2m.c:2244`, `vmsi.c:366`, `hpet.c:454,496`, `hvm/dm.c:382,671`, `arm/dm.c:56`, `event_channel.c:491`, `common/dm.c:36`); all 9 match the true element type of the indexed array. Only `hvm.c:3595,3602` has the byte-vs-qword type mismatch.

- **Optional features/modes/parameters:**
  - `d->arch.cpuid->basic.mtrr`: Qubes default **enabled** for all HVM and PVH guests (`XEN_CPUFEATURE(MTRR, 0*32+12) /*S*/` in `xen/include/public/arch-x86/cpufeatureset.h:95`, meaning available by default to all HVM/PVH guests); guest cannot change its CPUID policy.
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY`: Qubes default **`=y`** (`xen/.config`); compile-time option, guest cannot change.

- **Ratings:**
  - `defect: high` — unambiguous type/unit bug (`ARRAY_SIZE` of `u8[88]` passed as element count for `uint64_t *`, 8x too large), directly breaking the Spectre v1 `array_index_nospec` bound intended by `f178a00c30`.
  - `trigger under Qubes defaults: high` — reachable via a single `RDMSR` from any default HVM or PVH qube with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `basic.mtrr=1` (subject to CPU/compiler speculative window for full secret extraction).

---

## LEAD X44-0037-02 | xen/arch/x86/hvm/hvm.c:3728 | Missing `array_index_nospec` on guest MTRR MSR write indices in `hvm_msr_write_intercept`

- **Path from attacker to line:**
  1. HVM or PVH guest kernel executes `WRMSR` with arbitrary 32-bit `%ecx` (`msr`) and 64-bit `%edx:%eax` (`msr_content`).
  2. VM exit enters `vmx_vmexit_handler()` (`xen/arch/x86/hvm/vmx/vmx.c:4647`, `EXIT_REASON_MSR_WRITE`) or `svm_do_msr_access()` (`xen/arch/x86/hvm/svm/svm.c:2056`, `VMEXIT_MSR`), or emulation calls `hvmemul_write_msr()` (`xen/arch/x86/hvm/emulate.c:2433`).
  3. Caller invokes `hvm_msr_write_intercept(msr, msr_content, true)` (`xen/arch/x86/hvm/hvm.c:3642`).
  4. `guest_wrmsr()` (`hvm.c:3673`) returns `X86EMUL_UNHANDLEABLE`; execution enters `switch ( msr )` (`hvm.c:3678`) lines `3724-3750` and calls `mtrr_fix_range_msr_set()` (`xen/arch/x86/hvm/mtrr.c:412`) or `mtrr_var_range_msr_set()` (`xen/arch/x86/hvm/mtrr.c:435`).

- **What the attacker controls and what goes wrong:**
  The attacker controls both 32-bit `msr` and 64-bit `msr_content`. Unlike `hvm_msr_read_intercept()` immediately above (`hvm.c:3595-3614`), neither `hvm_msr_write_intercept()` nor its callees apply `array_index_nospec()` to the guest-derived array indices:
  ```c
  /* xen/arch/x86/hvm/hvm.c:3724-3750 */
      case MSR_MTRRfix16K_80000:
      case MSR_MTRRfix16K_A0000:
          if ( !d->arch.cpuid->basic.mtrr )
              goto gp_fault;
          index = msr - MSR_MTRRfix16K_80000 + 1;
          if ( !mtrr_fix_range_msr_set(v->domain, &v->arch.hvm.mtrr,
                                       index, msr_content) )
              goto gp_fault;
          break;
      case MSR_MTRRfix4K_C0000...MSR_MTRRfix4K_F8000:
          if ( !d->arch.cpuid->basic.mtrr )
              goto gp_fault;
          index = msr - MSR_MTRRfix4K_C0000 + 3;
          if ( !mtrr_fix_range_msr_set(v->domain, &v->arch.hvm.mtrr,
                                       index, msr_content) )
              goto gp_fault;
          break;
      case MSR_IA32_MTRR_PHYSBASE(0)...MSR_IA32_MTRR_PHYSMASK(MTRR_VCNT_MAX - 1):
          if ( !d->arch.cpuid->basic.mtrr )
              goto gp_fault;
          index = msr - MSR_IA32_MTRR_PHYSBASE(0);
          if ( ((index / 2) >=
                MASK_EXTR(v->arch.hvm.mtrr.mtrr_cap, MTRRcap_VCNT)) ||
               !mtrr_var_range_msr_set(v->domain, &v->arch.hvm.mtrr,
                                       msr, msr_content) )
              goto gp_fault;
          break;
  ```
  And in `xen/arch/x86/hvm/mtrr.c:412-450`:
  ```c
  bool mtrr_fix_range_msr_set(struct domain *d, struct mtrr_state *m,
                              uint32_t row, uint64_t msr_content)
  {
      uint64_t *fixed_range_base = (uint64_t *)m->fixed_ranges;

      if ( fixed_range_base[row] != msr_content )
      ...
  }

  bool mtrr_var_range_msr_set(
      struct domain *d, struct mtrr_state *m, uint32_t msr, uint64_t msr_content)
  {
      ...
      index = msr - MSR_IA32_MTRR_PHYSBASE(0);
      if ( (index / 2) >= MASK_EXTR(m->mtrr_cap, MTRRcap_VCNT) )
      {
          ASSERT_UNREACHABLE();
          return 0;
      }

      if ( var_range_base[index] == msr_content )
          return 1;
  ```
  Consequences:
  - `shown`: Neither `hvm_msr_write_intercept()` nor `mtrr_{fix,var}_range_msr_set()` masks `index`/`row` with `array_index_nospec()`, whereas Xen explicitly uses `array_index_nospec()` on the read path for the exact same arrays (`hvm.c:3595,3602,3612`), in `guest_wrmsr()` (`msr.c:674`), and in Viridian WRMSR handlers (`viridian/synic.c:154`, `viridian/time.c:366,391`).
  - `inferred`: Under Spectre v1 misprediction of the `switch (msr)` or `(index / 2) >= VCNT` check, `fixed_range_base[row]` (in `struct vcpu`) and `var_range_base[index]` (in Xen heap) perform speculative out-of-bounds reads indexed by an unbounded 32-bit guest-controlled offset (`0..2^32-1` qwords, up to 32 GiB above base) and immediately branch on equality against guest-controlled 64-bit `msr_content`.

- **Preconditions under Qubes defaults:**
  Any default HVM or PVH qube (`d->arch.cpuid->basic.mtrr == 1`, `CONFIG_HVM=y`, `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`). Requires only guest kernel `WRMSR` and a Spectre v1-susceptible CPU where the switch/bounds check can mispredict into `mtrr_{fix,var}_range_msr_set()`. Exact gadget viability on shipped Qubes binaries/CPUs was not established by source review alone.

- **Decisive observation for a lab test:**
  Inspect the compiled `hvm_msr_write_intercept`, `mtrr_fix_range_msr_set`, and `mtrr_var_range_msr_set` disassembly in Qubes `xen-syms` to confirm no `sbb`/nospec mask precedes `fixed_range_base[row]` or `var_range_base[index]`, and measure whether mispredicted out-of-range `WRMSR` values induce speculative loads past `fixed_ranges` or `var_ranges`.

- **Duplicate search:**
  - Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, 4.23-unstable): **unfixed** — identical code at `xen/arch/x86/hvm/hvm.c:3726-3752` and `xen/arch/x86/hvm/mtrr.c:412-450`. `git log -L 3726,3752:xen/arch/x86/hvm/hvm.c` shows commit `f178a00c30` never touched `hvm_msr_write_intercept`.
  - `xsa-history.tsv`: no XSA covers missing MTRR WRMSR nospec hardening.
  - Tracker grep (`/srv/qubes-lab/tracker`): **no duplicate** — `mtrr_fix_range_msr_set` has no findings; `mtrr_var_range_msr_set` is mentioned only for `memory_type_changed()` cache-flush cost (`ENTRY-XEN-20261217/FINDINGS.md:35`).

- **Comparison with `r43`:**
  Identical code in `r43` at `xen/arch/x86/hvm/hvm.c:3748-3773` and `xen/arch/x86/hvm/mtrr.c:408-472`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/hvm.c:hvm_msr_write_intercept`: checked `vmx_msr_write_intercept` (`vmx.c:3664`, no guest-indexed arrays), `svm_msr_write_intercept` (`svm.c:1853`, no guest-indexed arrays), `hvm_msr_read_intercept` (`hvm.c:3529`, has wrong nospec bound — `LEAD X44-0037-01`), `svm_msr_read_intercept` (`svm.c:1662`, has unhardened `d->arch.hvm.svm.osvw.raw[msr - MSR_AMD_OSVW_ID_LENGTH]` at `svm.c:1831`, outside this chunk).
  - `xenidx.py query --tree r44 "guest MSR write indexing array without array_index_nospec"`: checked `guest_wrmsr` (`msr.c:674`, uses `array_index_nospec`), `viridian_synic_wrmsr` (`viridian/synic.c:154`, uses `array_access_nospec`), `guest_wrmsr_viridian` (`viridian/viridian.c:306`, crash_param already tracked in `XFC-0003/FINDINGS.md`), `guest_wrmsr_xen` (`msr.c:61`, no array index).

- **Optional features/modes/parameters:**
  - `d->arch.cpuid->basic.mtrr`: Qubes default **enabled** for all HVM/PVH guests (`cpufeatureset.h:95`, `/*S*/`); guest cannot change.
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY`: Qubes default **`=y`** (`xen/.config`); compile-time option.

- **Ratings:**
  - `defect: high` — complete omission of `array_index_nospec` on guest-controlled MSR indices in both `hvm_msr_write_intercept` and `mtrr_{fix,var}_range_msr_set`, directly inconsistent with Xen's own nospec hardening on `hvm_msr_read_intercept` and `guest_wrmsr`.
  - `trigger under Qubes defaults: high` — reachable via a single `WRMSR` from any default HVM or PVH qube under Qubes defaults (`CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, `basic.mtrr=1`).

---

## LEAD X44-0037-03 | xen/arch/x86/hvm/hvm.c:3937 | Runtime `has_32bit_shinfo` flip in `hvm_latch_shinfo_size` breaks 2-level event-channel `max_ports` invariant

- **Path from attacker to line:**
  1. HVM or PVH guest runs in 64-bit mode (`d->arch.has_32bit_shinfo == false`, `BITS_PER_EVTCHN_WORD(d) == 64`, `max_evtchns(d) == 4096`) using the default 2-level event channel ABI and allocates an event channel port `>= 1024` (e.g. port 1024 via `EVTCHNOP_alloc_unbound`).
  2. A vCPU of the same guest switches to 32-bit compatibility/protected mode (`hvm_guest_x86_mode(current) != X86_MODE_64BIT`) and invokes either:
     - `WRMSR` to the Xen hypercall page MSR (`0x40000000`) -> `wrmsr_hypervisor_regs()` -> `init_hypercall_page()` (`xen/arch/x86/domain.c:197`) -> `hvm_init_hypercall_page()` (`hvm.c:3956`) -> `hvm_latch_shinfo_size()` (`hvm.c:3927`), or
     - `HVMOP_set_param` on `HVM_PARAM_CALLBACK_IRQ` (`do_hvm_op()` `hvm.c:5100` -> `hvmop_set_param()` `hvm.c:4405` -> `hvm_set_param()` `hvm.c:4228`) -> `hvm_latch_shinfo_size()` (`hvm.c:3927`).
  3. Subsequently, the guest calls `SCHEDOP_poll` on port `>= 1024` -> `evtchn_port_poll()` (`xen/include/xen/event.h:301`) -> `evtchn_is_pending()` (`event.h:266`) -> `evtchn_2l_is_pending()` (`xen/common/event_2l.c:76`), or receives a PIRQ/event on port `>= 1024` (`evtchn_2l_is_masked()` `event_2l.c:87`, `evtchn_2l_set_pending()` `event_2l.c:32-37`, `evtchn_2l_unmask()` `event_2l.c:61-64`).

- **What the attacker controls and what goes wrong:**
  The guest controls its vCPU execution mode (64-bit vs 32-bit) and can invoke `hvm_latch_shinfo_size()` at any point during runtime without any lock or check against active event channels:
  ```c
  /* xen/arch/x86/hvm/hvm.c:3927-3952 */
  static void hvm_latch_shinfo_size(struct domain *d)
  {
      if ( current->domain == d )
      {
          d->arch.has_32bit_shinfo =
              hvm_guest_x86_mode(current) != X86_MODE_64BIT;
          update_domain_wallclock_time(d);
      }
  }
  ```
  Meanwhile, `xen/common/event_2l.c:70-90` assumes every valid 2-level port satisfies `port < max_ports`, where `max_ports = BITS_PER_EVTCHN_WORD(d) * BITS_PER_EVTCHN_WORD(d)` shrinks from `4096` to `1024` as soon as `has_32bit_shinfo` flips to `true`:
  ```c
  /* xen/common/event_2l.c:70-79 */
  static bool cf_check evtchn_2l_is_pending(
      const struct domain *d, const struct evtchn *evtchn)
  {
      evtchn_port_t port = evtchn->port;
      unsigned int max_ports = BITS_PER_EVTCHN_WORD(d) * BITS_PER_EVTCHN_WORD(d);

      ASSERT(port < max_ports);
      return (port < max_ports &&
              guest_test_bit(d, port, &shared_info(d, evtchn_pending)));
  }
  ```
  Consequences:
  - `shown`: On debug builds (`CONFIG_DEBUG=y`), calling `SCHEDOP_poll` (or triggering `evtchn_port_is_masked()` on a PIRQ in a driver domain) for an already-allocated port `>= 1024` hits `ASSERT(port < max_ports)` at `xen/common/event_2l.c:76` or `87`, crashing the host hypervisor.
  - `shown`: On release builds (`CONFIG_DEBUG` off, as in Qubes), `evtchn_2l_set_pending()` (`event_2l.c:32-37`), `evtchn_2l_clear_pending()` (`event_2l.c:48`), and `evtchn_2l_unmask()` (`event_2l.c:61-64`) have no `port < max_ports` check and perform bit operations past the end of `compat.evtchn_pending[32]` / `compat.evtchn_mask[32]` (`0x800 + 511 = 0x9ff < 0x1000`) and past `compat.evtchn_pending_sel` (`4 + 15 = 19 < 64`). Because both `shared_info` (4096 bytes) and `vcpu_info` (64 bytes, `BUILD_BUG_ON(sizeof(*info) != sizeof(info->compat))`) are large enough to contain those offsets, release-build writes corrupt adjacent fields inside the guest's own `shared_info`/`vcpu_info` pages and do not escape into host memory.
  - `shown`: Because `d->arch.has_32bit_shinfo` is updated without synchronization, concurrent reads in `update_domain_wallclock_time()` (`xen/common/time.c:99-116`) or `evtchn_2l_set_pending()` can observe mixed 32-bit/64-bit offsets within the guest's own `shared_info`/`vcpu_info` page.

- **Preconditions under Qubes defaults:**
  Any HVM or PVH qube using 2-level event channels (the default before `EVTCHNOP_init_control`) can trigger the invariant violation. However, Qubes ships release Xen builds (`# CONFIG_DEBUG is not set` in `xen/.config`), so the host-crashing `ASSERT(port < max_ports)` is compiled out under Qubes defaults; only Xen debug builds suffer host DoS.

- **Decisive observation for a lab test:**
  On a `CONFIG_DEBUG=y` Xen build, allocate 2-level event channel port `1024` from a 64-bit HVM/PVH guest, execute a 32-bit `HVMOP_set_param(HVM_PARAM_CALLBACK_IRQ)` or hypercall-page `WRMSR`, then issue `SCHEDOP_poll` on port `1024`; observe an immediate Xen `Assertion 'port < max_ports' failed at common/event_2l.c:76` host panic. On a Qubes release build (`CONFIG_DEBUG=n`), observe no host crash and bit writes landing in `compat.evtchn_mask`/`vcpu_info.time` within the guest's own pages.

- **Duplicate search:**
  - Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, 4.23-unstable): **unfixed** — identical code at `xen/arch/x86/hvm/hvm.c:3930-3955`. `git log -L 3930,3955:xen/arch/x86/hvm/hvm.c` shows only mechanical constant rename `dd05f7c8dd` ("x86/hvm: Use constants for x86 modes") since 2012.
  - `xsa-history.tsv`: no XSA covers `hvm_latch_shinfo_size` / `has_32bit_shinfo` toggling.
  - Tracker grep (`/srv/qubes-lab/tracker`): **no duplicate** — only mechanical diff/index hits.

- **Comparison with `r43`:**
  Identical logic in `r43` at `xen/arch/x86/hvm/hvm.c:3963-3986` (using `!= 8` instead of `!= X86_MODE_64BIT`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/hvm.c:hvm_latch_shinfo_size` and `xenidx.py query --tree r44 "toggling has_32bit_shinfo or 32-bit shared_info mode at runtime"`: checked `switch_compat()` (`xen/arch/x86/pv/domain.c:234-311`), which sets `d->arch.has_32bit_shinfo = 1` only for PV domains before any pages are allocated (`domain_tot_pages(d) != 0` returns `-EACCES`) and is dom0-only (`opt_pv32` is also off in Qubes). Checked `update_runstate_area()` (`xen/common/domain.c:2016-2105`), which tracks `v->runstate_guest_area_compat` separately from `has_32bit_shinfo(d)` so `map_guest_area()` cannot be tricked into an OOB write past a mapped runstate page.

- **Optional features/modes/parameters:**
  - `CONFIG_DEBUG`: Qubes default **disabled** (`# CONFIG_DEBUG is not set` in `xen/.config`); compile-time option, guest cannot change.
  - 2-level event channels: Xen default for every domain at boot (`evtchn_2l_init()`); guest controls whether to stay on 2-level or opt into FIFO (`EVTCHNOP_init_control`).
  - `CONFIG_COMPAT`: Qubes default **`=y`** (`xen/.config`).

- **Ratings:**
  - `defect: medium` — clear guest-triggerable invariant break and host `ASSERT` crash on debug Xen builds, plus lockless sub-object corruption inside guest shared pages on release builds.
  - `trigger under Qubes defaults: low` — guest can trivially trigger the state transition under Qubes defaults, but Qubes ships `# CONFIG_DEBUG is not set`, so the `ASSERT` is compiled out and no host memory corruption or crash occurs on release builds.

---

## LEAD X44-0037-04 | xen/arch/x86/hvm/hvm.c:4078 | Unsynchronized `hvm_s3_resume` races with `hvm_s3_suspend` causing ABBA deadlock and live-vCPU device reset

- **Path from attacker to line:**
  1. Compromised stub domain (`current->domain->target == d`, `d != current->domain`) invokes `HYPERVISOR_hvm_op(HVMOP_set_param, &a)` with `a.domid = d->domain_id`, `a.index = HVM_PARAM_ACPI_S_STATE`, `a.value = 3` (thread A) and `a.value = 0` (thread B) concurrently.
  2. `do_hvm_op()` (`hvm.c:5100`) -> `hvmop_set_param()` (`hvm.c:4405`) -> `hvm_set_param()` (`hvm.c:4217`).
  3. `hvm_allow_set_param()` (`hvm.c:4137, 4177-4182`) passes because `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` allows `current->domain->target == d` (`xen/include/xsm/dummy.h:84-96`) and `d != current->domain`.
  4. `hvm_set_param()` (`hvm.c:4273-4282`) calls `hvm_s3_suspend(d)` (`hvm.c:4040`) and `hvm_s3_resume(d)` (`hvm.c:4076`) with no lock held.

- **What the attacker controls and what goes wrong:**
  `hvm_s3_suspend()` sets `d->arch.hvm.is_s3_suspended` under `domain_lock(d)` **before** resetting vCPUs and devices, while `hvm_s3_resume()` clears `is_s3_suspended` and calls `domain_unpause(d)` **without** acquiring `domain_lock(d)`:
  ```c
  /* xen/arch/x86/hvm/hvm.c:4040-4086 */
  static void hvm_s3_suspend(struct domain *d)
  {
      struct vcpu *v;

      domain_pause(d);
      domain_lock(d);

      if ( d->is_dying || (d->vcpu == NULL) || (d->vcpu[0] == NULL) ||
           test_and_set_bool(d->arch.hvm.is_s3_suspended) )
      {
          domain_unlock(d);
          domain_unpause(d);
          return;
      }

      for_each_vcpu ( d, v )
      {
          int rc;

          vlapic_reset(vcpu_vlapic(v));
          rc = vcpu_reset(v);
          ASSERT(!rc);
      }

      vpic_reset(d);
      vioapic_reset(d);
      pit_reset(d);
      rtc_reset(d);
      pmtimer_reset(d);
      hpet_reset(d);

      hvm_vcpu_reset_state(d->vcpu[0], 0xf000, 0xfff0);

      domain_unlock(d);
  }

  static void hvm_s3_resume(struct domain *d)
  {
      if ( test_and_clear_bool(d->arch.hvm.is_s3_suspended) )
      {
          struct vcpu *v;

          for_each_vcpu( d, v )
              hvm_set_guest_tsc(v, 0);
          domain_unpause(d);
      }
  }
  ```
  Consequences:
  - `shown`: If `hvm_s3_resume(d)` executes after line `4048` (`test_and_set_bool(is_s3_suspended)`) and before line `4073` (`domain_unlock(d)`), it clears `is_s3_suspended` and calls `domain_unpause(d)` (`4084`), allowing `d`'s vCPUs to resume execution while `hvm_s3_suspend(d)` is still holding `domain_lock(d)` and running `vcpu_reset()`, `vioapic_reset()`, `hpet_reset()`, `rtc_reset()`, and `hvm_vcpu_reset_state()`.
  - `shown`: **ABBA host deadlock** on multi-vCPU target `d`: after `hvm_s3_resume(d)` drops `d->pause_count` to 0 while `hvm_s3_suspend(d)` is iterating `for_each_vcpu ( d, v )` (holding `domain_lock(d)`), an un-reset vCPU `v1` resumes and enters any hypercall taking `domain_lock(d)` (e.g. `VCPUOP_register_vcpu_info` -> `map_guest_area()` at `domain.c:1907`, or `hvm_vcpu_reset_state()`). When `hvm_s3_suspend()` reaches `v1`, `vcpu_reset(v1)` (`domain.c:1820`) calls `vcpu_pause(v1)` -> `vcpu_sleep_sync(v1)` while holding `domain_lock(d)`, spinning forever waiting for `v1` to deschedule while `v1` spins forever waiting for `domain_lock(d)` -> host watchdog panic.
  - `shown`: **Live-vCPU device/state races**: `vioapic_reset()` (`vioapic.c:636`) zeroes `vioapic->domain` without `irq_lock` (can cause NULL dereference in concurrent vIOAPIC accesses from resumed vCPUs), `hpet_reset()` tears down and reinitializes HPET timers concurrently with running vCPUs, and `hvm_vcpu_reset_state()` mutates VMCS/FPU/CR state on an unpaused vCPU.

- **Preconditions under Qubes defaults:**
  Requires two concurrent `HVMOP_set_param(d, HVM_PARAM_ACPI_S_STATE, 3/0)` calls against the same HVM domain `d`. Under Qubes defaults, a PV64 stub domain has only **1 vCPU** (`tools/libs/light/libxl_dm.c:2085`: `dm_config->b_info.max_vcpus = 1;`), so a single stub domain cannot execute two `HVMOP_set_param` hypercalls in parallel on its own unless either (a) the stub domain is configured with `>= 2` vCPUs (non-default), or (b) dom0 concurrently initiates an S3 suspend/resume on `d` while the stubdom issues the opposite S-state call.

- **Decisive observation for a lab test:**
  With a `>= 2`-vCPU stub domain (or concurrent dom0 S3 call) targeting a `>= 2`-vCPU HVM domain `d`, issue `HVM_PARAM_ACPI_S_STATE=3` and `HVM_PARAM_ACPI_S_STATE=0` in tight parallel loops while `d`'s vCPUs execute `VCPUOP_register_vcpu_info` or vIOAPIC MMIO; observe either a host `BUG`/NULL-pointer fault in `vioapic` or a permanent pCPU hang/watchdog panic in `vcpu_sleep_sync()` <- `vcpu_reset()` <- `hvm_s3_suspend()` deadlocked against `domain_lock()`.

- **Duplicate search:**
  - Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, 4.23-unstable): **unfixed** — identical code at `xen/arch/x86/hvm/hvm.c:4079-4089`. `git log -L 4079,4089:xen/arch/x86/hvm/hvm.c` shows no lock was ever added since `509529e991`.
  - `xsa-history.tsv`: XSA-45 touched `hvm_s3_suspend()` for `vcpu_reset()` preemption; no XSA covers the missing `domain_lock(d)` in `hvm_s3_resume()`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **ALREADY TRACKED (duplicate)** in `proofs/xenproject__xen__hvm-s3-vioapic-dmop-hardening/README.md:21-25` (with patch `4.19-03-xen-hvm-s3-resume-lock.patch` / `staging-03-xen-hvm-s3-resume-lock.patch`, noting the `vioapic_reset()` race and the 1-vCPU Qubes stubdom default; the ABBA `domain_lock`/`vcpu_pause` deadlock above is an additional consequence of the same defect).

- **Comparison with `r43`:**
  Identical code in `r43` at `xen/arch/x86/hvm/hvm.c:4077-4123`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/hvm.c:hvm_s3_resume` and `xenidx.py query --tree r44 "domain_unpause or resume without domain_lock racing with suspend"`: checked `hvm_s3_suspend` (`hvm.c:4040`, holds `domain_lock(d)`), `domain_resume` (`xen/common/domain.c:1428-1456`, safely pauses domain and holds `d->shutdown_lock` before unpausing), `hvm_do_resume` (`hvm.c:521`, per-vCPU resume path). No other S3 resume variant found.

- **Optional features/modes/parameters:**
  - Stub domain vCPU count: Qubes/libxl default is **`1`** (`tools/libs/light/libxl_dm.c:2085`: `dm_config->b_info.max_vcpus = 1`); guest/stubdom cannot change its own vCPU count.
  - `CONFIG_XSM`: Qubes default **disabled** (`# CONFIG_XSM is not set` in `xen/.config`), so dummy policy `XSM_TARGET` allows stubdom (`current->domain->target == d`) to call `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE)`.

- **Ratings:**
  - `defect: high` — missing `domain_lock(d)` in `hvm_s3_resume()` directly causes host ABBA deadlock (`domain_lock` vs `vcpu_pause`) and unserialized device/vCPU teardown races.
  - `trigger under Qubes defaults: low` — Qubes stub domains default to 1 vCPU (`libxl_dm.c:2085`), so a compromised stubdom cannot self-race two concurrent `HVMOP_set_param` calls without a non-default `>= 2`-vCPU stubdom or a coincidental dom0 S3 transition.

---

## LEAD X44-0037-05 | xen/arch/x86/hvm/hvm.c:4311 | `hvm_set_param` re-sets active `ioreq_gfn` free bitmaps on idempotent writes and lacks `ioreq_server` locking/ordering on `IOREQ_SERVER_PFN`

- **Path from attacker to line:**
  1. Compromised PV64 stub domain (`current->domain->target == d`, `d != current->domain`) invokes `HYPERVISOR_hvm_op(HVMOP_set_param, &a)` for its target HVM domain `d` with `a.index` set to `HVM_PARAM_NR_IOREQ_SERVER_PAGES`, `HVM_PARAM_IOREQ_PFN`, `HVM_PARAM_BUFIOREQ_PFN`, or `HVM_PARAM_IOREQ_SERVER_PFN`.
  2. `do_hvm_op()` (`hvm.c:5100`) -> `hvmop_set_param()` (`hvm.c:4405`) -> `hvm_set_param()` (`hvm.c:4217`) -> `hvm_allow_set_param()` (`hvm.c:4130`).
  3. `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` (`hvm.c:4137`) permits the stub domain (`dummy.h:84-96`), `d == current->domain` (`hvm.c:4180`) is false, and the write-once check (`hvm.c:4195-4203`) allows any call where `value == 0` OR `new_value == value`.
  4. `hvm_set_param()` executes lines `4298-4325` without holding `d->ioreq_server.lock`.

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/hvm/hvm.c:4195-4203 */
      case HVM_PARAM_IOREQ_PFN:
      case HVM_PARAM_BUFIOREQ_PFN:
      case HVM_PARAM_IOREQ_SERVER_PFN:
      case HVM_PARAM_NR_IOREQ_SERVER_PAGES:
      case HVM_PARAM_MCA_CAP:
          if ( value != 0 && new_value != value )
              rc = -EEXIST;
          break;

  /* xen/arch/x86/hvm/hvm.c:4298-4325 */
      case HVM_PARAM_IOREQ_SERVER_PFN:
          d->arch.hvm.ioreq_gfn.base = value;
          break;
      case HVM_PARAM_NR_IOREQ_SERVER_PAGES:
      {
          unsigned int i;

          if ( value == 0 ||
               value > sizeof(d->arch.hvm.ioreq_gfn.mask) * 8 )
          {
              rc = -EINVAL;
              break;
          }
          for ( i = 0; i < value; i++ )
              set_bit(i, &d->arch.hvm.ioreq_gfn.mask);

          break;
      }

      case HVM_PARAM_IOREQ_PFN:
      case HVM_PARAM_BUFIOREQ_PFN:
          BUILD_BUG_ON(HVM_PARAM_IOREQ_PFN >
                       sizeof(d->arch.hvm.ioreq_gfn.legacy_mask) * 8);
          BUILD_BUG_ON(HVM_PARAM_BUFIOREQ_PFN >
                       sizeof(d->arch.hvm.ioreq_gfn.legacy_mask) * 8);
          if ( value )
              set_bit(index, &d->arch.hvm.ioreq_gfn.legacy_mask);
          break;
  ```
  Consequences:
  - `shown` (**duplicate ioreq GFN allocation, reachable under Qubes defaults**): When `d->arch.hvm.params[HVM_PARAM_NR_IOREQ_SERVER_PAGES]` is already `N` (e.g. `8`, set by `xg_dom_x86.c:709`), a stubdom passing `new_value == N` passes `hvm_allow_set_param()` (`4201`) and unconditionally executes lines `4311-4312`, re-setting all bits `0..N-1` in `d->arch.hvm.ioreq_gfn.mask` even for GFNs already cleared/allocated by `hvm_alloc_ioreq_gfn()` (`xen/arch/x86/hvm/ioreq.c:81`). The same occurs for `HVM_PARAM_IOREQ_PFN` and `HVM_PARAM_BUFIOREQ_PFN` (`4323-4324`), re-setting `legacy_mask`. Two ioreq servers can then be allocated the exact same GFN; enabling/disabling both triggers `p2m_remove_page()` failure (`domain_crash(d)` at `ioreq.c:182-183`, while `s->enabled` is still set to `true` at `common/ioreq.c:550`) or overwrites P2M entries via `p2m_add_page()` (orphaning guest RAM from M2P within `d`, without host memory corruption).
  - `shown` (**arbitrary 32-bit OOB `set_bit` in Xen heap if `HVM_PARAM_IOREQ_SERVER_PFN` starts at 0, NOT reachable under Qubes defaults**): If a domain has `params[HVM_PARAM_IOREQ_SERVER_PFN] == 0` when a DM runs, the DM can set `HVM_PARAM_NR_IOREQ_SERVER_PAGES = 1`, allocate `gfn = 0 + 0 = 0`, then set `HVM_PARAM_IOREQ_SERVER_PFN = X` (arbitrary 64-bit value, allowed because `value == 0`), and destroy the server. `hvm_free_ioreq_gfn()` (`xen/arch/x86/hvm/ioreq.c:113-120`) computes `unsigned int i = 0 - X;` and executes `ASSERT(i < 64); set_bit(i, &d->arch.hvm.ioreq_gfn.mask);`. With `CONFIG_DEBUG` off, `ASSERT` is compiled out and `lock btsl` sets an arbitrary bit within `+/- 256 MiB` of `struct domain` in Xen heap.

- **Preconditions under Qubes defaults:**
  For the duplicate-GFN bitmap re-set (`4311-4324`), any compromised PV64 stub domain of an HVM qube (`sys-net`, `sys-usb`, HVM AppVMs) can trigger it under Qubes defaults (`# CONFIG_XSM is not set`). For the OOB `set_bit` in `hvm_free_ioreq_gfn()`, `libxl__build_hvm()` (`tools/libs/light/libxl_dom.c:1096,1171`) sets `dom->device_model = true` for all HVM domains and `xg_dom_x86.c:707-710` initializes both `HVM_PARAM_IOREQ_SERVER_PFN` and `HVM_PARAM_NR_IOREQ_SERVER_PAGES` to non-zero before launching the stubdom, blocking the `base` change under Qubes defaults.

- **Decisive observation for a lab test:**
  From an HVM qube's stubdom, query `HVM_PARAM_NR_IOREQ_SERVER_PAGES` (`N = 8`), create ioreq server `s1` and fetch its `ioreq_gfn` (`gfn1 = base + 0`), call `HVMOP_set_param(d, HVM_PARAM_NR_IOREQ_SERVER_PAGES, 8)` (succeeds with `0`), then create `s2` and fetch its `ioreq_gfn`; observe `gfn2 == gfn1` (duplicate allocation of an active ioreq GFN). On a custom domain built without `HVM_PARAM_IOREQ_SERVER_PFN` set, setting `NR_IOREQ_SERVER_PAGES=1`, mapping `s1` (`gfn=0`), setting `IOREQ_SERVER_PFN=X`, and destroying `s1` triggers `ASSERT(i < 64)` (debug) or OOB `set_bit` (release).

- **Duplicate search:**
  - Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, 4.23-unstable): **unfixed** — identical code at `xen/arch/x86/hvm/hvm.c:4201-4206` and `4313-4340`. `git log -L 4313,4340:xen/arch/x86/hvm/hvm.c` shows no fix since `3486f398a3`.
  - `xsa-history.tsv`: no XSA covers this `hvm_set_param` `ioreq_gfn` bitmap re-set or `base` mutation.
  - Tracker grep (`/srv/qubes-lab/tracker`): **ALREADY NOTED (duplicate)** in two tracker records:
    - `verification/adversarial-review/fourth-pass/w2-1-xen-mm-gnttab-result.json:126` (documented and ruled out the `hvm_free_ioreq_gfn()` OOB `set_bit` under Qubes defaults because `xg_dom_x86.c` pre-initializes `HVM_PARAM_IOREQ_SERVER_PFN` and `HVM_PARAM_NR_IOREQ_SERVER_PAGES` non-zero);
    - `work/EXP-U19/covered-clean.md:56` (documented the idempotent re-write of `HVM_PARAM_NR_IOREQ_SERVER_PAGES` re-setting `ioreq_gfn.mask`).

- **Comparison with `r43`:**
  Identical code in `r43` at `xen/arch/x86/hvm/hvm.c:4235-4240` and `4337-4364`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/hvm.c:hvm_set_param`: checked `hvm_allow_set_param` (`hvm.c:4130`), `hvm_get_param` (`hvm.c:4458`, read-only), `hvm_build_set_params` (`tools/libs/light/libxl_dom.c:742`, HVM info table checksum).
  - `xenidx.py query --tree r44 "set_bit free bitmap on repeated HVM param set for ioreq gfn"`: checked all `ioreq_gfn` functions in `xen/arch/x86/hvm/ioreq.c:58-203` (`hvm_alloc_legacy_ioreq_gfn`, `hvm_alloc_ioreq_gfn`, `hvm_free_legacy_ioreq_gfn`, `hvm_free_ioreq_gfn`, `hvm_map_ioreq_gfn`, `hvm_remove_ioreq_gfn`, `hvm_add_ioreq_gfn`), confirming `hvm_free_ioreq_gfn()` relies solely on `ASSERT(i < 64)` (`ioreq.c:119`) and `hvm_set_param()` does not take `d->ioreq_server.lock` or skip re-setting bits on equal values (`HVM_PARAM_NR_IOREQ_SERVER_PAGES`, `HVM_PARAM_IOREQ_PFN`, `HVM_PARAM_BUFIOREQ_PFN`).

- **Optional features/modes/parameters:**
  - `HVM_PARAM_IOREQ_SERVER_PFN` and `HVM_PARAM_NR_IOREQ_SERVER_PAGES`: under Qubes defaults (`libxl__build_hvm` -> `tools/libs/guest/xg_dom_x86.c:707-710`), both are initialized non-zero before the stubdom starts; stubdom cannot change their values once non-zero (`-EEXIST`), only re-submit the same values.
  - `CONFIG_XSM`: Qubes default **disabled** (`# CONFIG_XSM is not set`); `XSM_TARGET` permits stubdom access.
  - `CONFIG_IOREQ_SERVER`: Qubes default **`=y`** (`xen/.config`).

- **Ratings:**
  - `defect: high` — missing `d->ioreq_server.lock`, missing skip on idempotent re-set (`new_value == value`), `XSM_TARGET` exposure of boot-only ioreq pool params to stubdoms, and `ASSERT`-only bounds protection in `hvm_free_ioreq_gfn()` enabling arbitrary 32-bit OOB `set_bit` whenever `IOREQ_SERVER_PFN` starts at 0.
  - `trigger under Qubes defaults: low` — under Qubes defaults, `libxl`/`xg_dom_x86.c` pre-populates `IOREQ_SERVER_PFN` non-zero (blocking the OOB `set_bit`), and the reachable duplicate-GFN path only disrupts the stubdom's own target HVM domain (`domain_crash(d)` / M2P orphan) without host memory corruption.

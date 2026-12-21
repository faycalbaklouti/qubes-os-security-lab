# Findings — Chunk X43-0015 (`xen/arch/x86/hvm/emulate.c:1467-2919`)

Tree reviewed: `r43` (`Xen 4.19.6` + `qubes-vmm-xen` `release4.3` rel 9, `# CONFIG_DEBUG is not set`).

---

## LEAD X43-0015-01 | xen/arch/x86/hvm/emulate.c:2123 | hvmemul_rep_stos applies EFLAGS.DF when invoked by CLZERO

- **Path from attacker to line:**
  1. An HVM or PVH guest on an AMD host executes `CLZERO` (`0f 01 fc`) with `EFLAGS.DF = 1` targeting an unmapped or emulated MMIO GPA -> NPT violation (`VMEXIT_NPF` in `xen/arch/x86/hvm/svm/svm.c:1617`).
  2. `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:1970-1974`) -> `handle_mmio_with_translation()` (`xen/arch/x86/hvm/io.c:81-94`) -> `hvm_emulate_one_insn(x86_insn_is_mem_access, "MMIO")` (`xen/arch/x86/hvm/io.c:54-61`; `x86_insn_is_mem_access()` accepts `CLZERO` at `xen/arch/x86/x86_emulate/util.c:102-104`).
  3. `hvm_emulate_one()` (`emulate.c:2869`) -> `_hvm_emulate_one()` (`emulate.c:2796`) -> `x86_emulate()` -> `x86emul_0f01()` (`xen/arch/x86/x86_emulate/0f01.c:219-236`): calls `ops->rep_stos(&zero, s->ea.mem.seg, base, sizeof(zero), &nr_reps, ctxt)` with `nr_reps = limit / 8` (8 for a 64-byte cache line) without clearing `EFLAGS.DF`.
  4. `hvmemul_rep_stos()` (`xen/arch/x86/hvm/emulate.c:2123-2125`) reads `df = ctxt->regs->eflags & X86_EFLAGS_DF` and passes `reps` to `hvmemul_virtual_to_linear()` (`emulate.c:965-979`), `hvmemul_linear_to_phys()` (`emulate.c:858-915`), and later uses `df` at `emulate.c:2197` and `emulate.c:2230`.

- **What the attacker controls and what goes wrong:**
  The guest controls `EFLAGS.DF` (`1`) and the aligned cache-line address `base` (`rAX & ~(limit - 1)`), while `CLZERO` is architecturally specified to clear `[base, base + limit)` upwards regardless of `EFLAGS.DF`.

  Quoted code (`xen/arch/x86/hvm/emulate.c:2123-2125, 2196-2200, 2228-2231`):
  ```c
      bool df = ctxt->regs->eflags & X86_EFLAGS_DF;
      int rc = hvmemul_virtual_to_linear(seg, offset, bytes_per_rep, reps,
                                         hvm_access_write, hvmemul_ctxt, &addr);
  ...
          /* Adjust address for reverse store. */
          if ( df )
              gpa -= bytes - bytes_per_rep;

          rc = hvm_copy_to_guest_phys(gpa, buf, bytes, curr);
  ...
      case p2m_mmio_dm:
          latch_linear_to_phys(hvio, addr, gpa, 1);
          return hvmemul_do_mmio_buffer(gpa, reps, bytes_per_rep, IOREQ_WRITE, df,
                                        p_data);
  ```
  And in `hvmemul_virtual_to_linear()` (`emulate.c:965-976`):
  ```c
      if ( (hvmemul_ctxt->ctxt.regs->eflags & X86_EFLAGS_DF) && (reps > 1) )
      {
          ASSERT(offset >= ((reps - 1) * bytes_per_rep));
          okay = hvm_virtual_to_linear_addr(
              seg, reg, offset - (reps - 1) * bytes_per_rep,
              reps * bytes_per_rep, access_type,
              hvmemul_get_seg_reg(x86_seg_cs, hvmemul_ctxt), linear);
          *linear += (reps - 1) * bytes_per_rep;
  ```
  Consequences:
  - `shown`: **Debug-build host assertion failure**: when `EFLAGS.DF = 1` and `base < (nr_reps - 1) * 8` (e.g., `base = 0`), `offset < (reps - 1) * bytes_per_rep`, tripping `ASSERT(offset >= ((reps - 1) * bytes_per_rep))` at `emulate.c:971` and crashing a debug hypervisor. (Compiled out in Qubes release builds where `CONFIG_DEBUG` is not set.)
  - `shown`: **Release-build backwards zeroing**: when `EFLAGS.DF = 1` and `base` has page offset `>= 0x40` (or contiguous lower page), `hvmemul_rep_stos()` zeroes downwards over `[base - 56, base + 8)` (`gpa -= bytes - bytes_per_rep` at line 2198 for RAM, or `df = 1` in `hvmemul_do_mmio_buffer` at line 2230 for MMIO), while `0f01.c:239-240` advances `base += nr_reps * 8` and `limit -= nr_reps * 8`, leaving `[base + 8, base + 64)` unzeroed and corrupting `[base - 56, base)` within the guest's own memory/MMIO. Page-table permissions are still checked for the lowered range in `hvmemul_linear_to_phys()`.
  - `shown`: **64-bit canonical wrap bypass at `base = 0` in release builds**: in 64-bit mode with `base = 0` and `DF = 1`, `offset - 56 = 0xffffffffffffffc8` passes `hvm_virtual_to_linear_addr()` (`hvm.c:2650`: `(long)addr < 0 ? addr : last_byte` tests only negative `addr`, which is canonical), then wraps back to `0` at `emulate.c:976`; `hvmemul_linear_to_phys()` checks `0xfffffffffffff000` (if mapped contiguously below GPA of GVA 0, zeroes `[gpa - 56, gpa + 8)` within guest RAM; otherwise truncates to 1 rep).

- **Preconditions under Qubes defaults:**
  - Any HVM or PVH qube on an AMD host (`CLZERO` is exposed to all guests by default when present on hardware).
  - Qubes OS 4.3 ships Xen with `# CONFIG_DEBUG is not set`, so the debug `ASSERT` at `emulate.c:971` is absent in release builds; no host crash or cross-domain memory access was found on release builds.

- **Decisive observation for a lab test:**
  On an AMD host, execute `CLZERO` with `EFLAGS.DF = 1` against an emulated MMIO page at page offset `0x40` and inspect which offsets receive zero writes (`0x08..0x47` backwards instead of `0x40..0x7f` forwards); on a debug build, execute `CLZERO` with `EFLAGS.DF = 1` and `rAX = 0` and observe the `ASSERT(offset >= ((reps - 1) * bytes_per_rep))` panic at `xen/arch/x86/hvm/emulate.c:971`.

- **Duplicate search:**
  - Upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`): `git log -L 2108,2140:xen/arch/x86/hvm/emulate.c` (last touch `de577618c2`, `bool_t` -> `bool`) and `git log -L 220,256:xen/arch/x86/x86_emulate/0f01.c` (last touch `9ace97ab9b`) — **not fixed upstream**.
  - `xsa-history.tsv`: no XSA covers this defect.
  - Tracker (`/srv/qubes-lab/tracker`): already recorded in `work/XV-004/VERIFY.md` (`X44-0032-01`) and `work/XF44-0072/FINDINGS.md` (`X44-0072-01`); not present in `docs/submissions.md`.

- **Other tree (`r44`) comparison:**
  Same code in `r44` (`xen/arch/x86/hvm/emulate.c:2114-2239` differs only in `xvmalloc_array`/`xvfree`, and `xen/arch/x86/x86_emulate/0f01.c:220-256` is identical).

- **Variants (`xenidx.py` on `r43`):**
  - `xenidx.py similar r43:xen/arch/x86/hvm/emulate.c:hvmemul_rep_stos -k 10`: checked `hvmemul_rep_movs` (`1939-2106`), `hvmemul_rep_outs` (`1898-1937`), `hvmemul_rep_ins` (`1820-1856`), `pv/emul-priv-op.c:rep_outs` (`679-746`). Those callbacks are only invoked by x86 string instructions (`MOVS`/`OUTS`/`INS`), where `EFLAGS.DF` is architecturally required.
  - `xenidx.py query --tree r43 "emulated instruction calls rep_stos while EFLAGS DF direction flag is set" -k 10`: checked `hvmemul_rep_stos`, `hvmemul_rep_stos_discard`, `x86_emulate`, `pv/emul-priv-op.c:rep_ins`, plus grep for `ops->rep_stos` across `xen/arch/x86/x86_emulate/`. Confirmed `0f01.c:235` (`CLZERO`) is the sole non-`STOS` caller of `ops->rep_stos`.

- **Optional features / Qubes defaults:**
  - `X86_FEATURE_CLZERO`: default-exposed (`/*A*/`) on AMD CPUs in `xen/include/public/arch-x86/cpufeatureset.h:246`; guest cannot enable it on Intel hosts where hardware lacks it.
  - `CONFIG_DEBUG`: off (`# CONFIG_DEBUG is not set` in `r43/xen/.config`); guest cannot change it.

- **Ratings:**
  - `defect: high` — clear mismatch between `CLZERO` (`DF`-independent) and `hvmemul_rep_stos()` (`DF`-dependent), directly breaking the `emulate.c:971` assertion precondition and writing to the wrong address range.
  - `trigger under Qubes defaults: medium` — directly reachable by any HVM/PVH qube on an AMD host, but on Qubes release builds (`CONFIG_DEBUG` off) the observable effect is limited to wrong-direction zeroing of the calling guest's own memory/MMIO.

---

## LEAD X43-0015-02 | xen/arch/x86/hvm/emulate.c:2311 | hvmemul_read_cr indexes curr->arch.hvm.guest_cr without array_access_nospec

- **Path from attacker to line:**
  1. On AMD SVM, an HVM or PVH guest triggers a non-MOV CR exit (e.g., `SMSW`/`CLTS` causing `VMEXIT_CR0_READ`/`VMEXIT_CR0_WRITE` with `vmcb->ei.mov_cr.mov_insn == 0`) while a second guest vCPU concurrently rewrites the instruction bytes at `RIP` to `MOV r64, CR<reg>` (`0f 20` with guest-chosen ModRM/REX.R/LOCK `reg` in `0..23`); or on Intel VMX with unrestricted guest disabled, real-mode emulation runs `hvm_emulate_one()`.
  2. `svm_vmexit_handler()` (`xen/arch/x86/hvm/svm/svm.c:2904-2908`) -> `hvm_emulate_one_insn(x86_insn_is_cr_access, "CR access")` (`xen/arch/x86/hvm/io.c:54-61`; `x86_insn_is_cr_access()` accepts any `0f 20` at `xen/arch/x86/x86_emulate/util-xen.c:91`).
  3. `hvm_emulate_one()` -> `_hvm_emulate_one()` -> `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:3518-3538`; `decode.c:778-789` computes `s->modrm_reg` in `0..15` or `8..23` with `LOCK` + `cr8_legacy` without rejecting invalid CR numbers) -> `ops->read_cr(modrm_reg, &dst.val, ctxt)`.
  4. `hvmemul_read_cr()` (`xen/arch/x86/hvm/emulate.c:2305-2312`) indexes `curr->arch.hvm.guest_cr[reg]`.

- **What the attacker controls and what goes wrong:**
  The attacker controls `reg` (0..23) in the guest instruction encoding. `curr->arch.hvm.guest_cr` has 5 elements (`unsigned long guest_cr[5]`). While `switch (reg)` restricts architectural execution to `0, 2, 3, 4`, the array load at line 2311 lacks `array_access_nospec()`, unlike `hvm_mov_from_cr()` (`xen/arch/x86/hvm/hvm.c:2236`) which hardens the exact same switch and array against Spectre v1 bounds-check bypass.

  Quoted code (`xen/arch/x86/hvm/emulate.c:2305-2320`):
  ```c
      switch ( reg )
      {
      case 0:
      case 2:
      case 3:
      case 4:
          val = curr->arch.hvm.guest_cr[reg];
          break;

      case 8:
          val = (vlapic_get_reg(vcpu_vlapic(curr), APIC_TASKPRI) & 0xf0) >> 4;
          break;

      default:
          return X86EMUL_UNHANDLEABLE;
      }
  ```
  Comparison (`xen/arch/x86/hvm/hvm.c:2230-2237`):
  ```c
      switch ( cr )
      {
      case 0:
      case 2:
      case 3:
      case 4:
          val = array_access_nospec(curr->arch.hvm.guest_cr, cr);
          break;
  ```
  Consequences:
  - `shown`: Missing Spectre v1 mitigation (`array_access_nospec()`) on `curr->arch.hvm.guest_cr[reg]` when `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` is enabled in Qubes (`r43/xen/.config`).
  - `inferred`: Under branch misprediction of the `switch (reg)` guard, speculative execution can read up to 19 qwords (152 bytes) past `curr->arch.hvm.guest_cr` inside `struct vcpu` (`hw_cr[]`, adjacent `hvm_vcpu` fields) and feed the loaded value into `*pval` / subsequent speculative instructions. Whether a usable cache-disclosure gadget follows before speculation squashes was not established from source alone.

- **Preconditions under Qubes defaults:**
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` is enabled in Qubes `r43/xen/.config`.
  - Reachable by a multi-vCPU HVM/PVH qube on AMD SVM via `svm.c:2908` (non-MOV CR exit + concurrent instruction rewrite); on Intel VMX, `vmx_cr_access()` uses `hvm_mov_from_cr()` (hardened), so `hvmemul_read_cr()` is not reached by `MOV CR` exits unless `unrestricted_guest=0` (`vmx_realmode`) or `hvm_fep` / `vm_event` is enabled (all off by default).
  - Could not establish whether compiler codegen for `hvmemul_read_cr()` in `xen-syms` creates a trainable Spectre v1 disclosure gadget on target CPUs.

- **Decisive observation for a lab test:**
  Disassemble `hvmemul_read_cr` in the built `xen-syms` binary to check whether the `switch (reg)` jump/branch guard is followed by an unmasked `guest_cr[reg]` indexed load (no `sbb`/`and` nospec mask), unlike `hvm_mov_from_cr`.

- **Duplicate search:**
  - Upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`): `git log -L :hvmemul_read_cr:xen/arch/x86/hvm/emulate.c` (last touch `14fd9b5642`, adding CR8) — **not fixed upstream**.
  - `xsa-history.tsv`: no XSA covers `hvmemul_read_cr()`.
  - Tracker (`/srv/qubes-lab/tracker`): already recorded in `work/XV-004/VERIFY.md` (`X44-0032-02`); not present in `docs/submissions.md`.

- **Other tree (`r44`) comparison:**
  Identical code in `r44` (`xen/arch/x86/hvm/emulate.c:2303-2333`).

- **Variants (`xenidx.py` on `r43`):**
  - `xenidx.py similar r43:xen/arch/x86/hvm/emulate.c:hvmemul_read_cr -k 10` and `xenidx.py query --tree r43 "switch on guest control register index indexing guest_cr array without array_access_nospec" -k 10`:
    - `xen/arch/x86/hvm/hvm.c:hvm_mov_from_cr` (`2225-2255`): **hardened** with `array_access_nospec(curr->arch.hvm.guest_cr, cr)` at line 2236.
    - `xen/arch/x86/pv/emul-priv-op.c:read_cr` (`748-789`): **same variant pattern** — line 761 executes `*val = curr->arch.pv.ctrlreg[reg];` for cases `2` and `4` without `array_access_nospec()`, reachable by PV64 stub domains.
    - `xen/arch/x86/hvm/emulate.c:hvmemul_write_cr` (`2329-2383`): no variable-index array access (case 2 hardcodes `guest_cr[2]`).
    - `xen/arch/x86/hvm/hvm.c:hvm_mov_to_cr` (`2176-2223`) and `svm_vmexit_do_cr_access` (`svm.c:1684-1698`): delegate to `hvm_mov_from_cr`/`hvm_mov_to_cr` (hardened).

- **Optional features / Qubes defaults:**
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` in `r43/xen/.config` (guest cannot change).
  - AMD SVM decode assists (`cpu_has_svm_decode`): hardware-dependent, true on modern AMD CPUs, bypassed for non-MOV CR exits (`SMSW`/`CLTS` set `mov_insn == 0`, guest-triggerable).
  - `unrestricted_guest`: defaults to `true` (`xen/arch/x86/hvm/vmx/vmcs.c:38`, guest cannot change).

- **Ratings:**
  - `defect: medium` — concrete omission of `array_access_nospec()` on a guest-controlled array index where Xen's sibling function (`hvm_mov_from_cr`) applies it.
  - `trigger under Qubes defaults: low` — requires AMD SVM (or Intel without unrestricted guest) plus speculative bounds-check bypass and a downstream cache-timing channel; bounded to 152 bytes inside the caller's own `struct vcpu`.

---

## LEAD X43-0015-03 | xen/arch/x86/hvm/emulate.c:2462 | hvmemul_cache_op returns X86EMUL_OKAY with event_pending set after hvmemul_virtual_to_linear failure

- **Path from attacker to line:**
  1. A driver domain with passthrough (`cache_flush_permitted(current->domain) == true`, such as `sys-net` or `sys-usb`) reaches `x86_emulate()` via an emulation path with `validate == NULL` (e.g., `vmx_realmode_emulate_one()` when `unrestricted_guest=0`, `hvm_emulate_one_vm_event()`, or `hvm_ud_intercept()` with `opt_hvm_fep=1`) executing `CLFLUSH`, `CLFLUSHOPT`, or `CLWB` on a non-canonical address or a failing segment (out-of-limit or non-readable segment for `CLWB`).
  2. `x86_emulate()` -> `x86emul_0fae()` (`xen/arch/x86/x86_emulate/0fae.c:119, 137`) -> `ops->cache_op()` -> `hvmemul_cache_op()` (`xen/arch/x86/hvm/emulate.c:2434`).
  3. Line 2444 passes (`cache_flush_permitted(current->domain)` is true for driver domains).
  4. Line 2458 calls `hvmemul_virtual_to_linear(seg, offset, 0, NULL, ..., hvmemul_ctxt, &addr)`, which detects the canonicality/segment violation, calls `x86_emul_hw_exception(seg == x86_seg_ss ? X86_EXC_SS : X86_EXC_GP, 0, &hvmemul_ctxt->ctxt)` (`emulate.c:1004-1006`, setting `ctxt->event_pending = true`), and returns `X86EMUL_EXCEPTION`.
  5. Line 2462-2463 executes `if ( rc != X86EMUL_OKAY ) break;` and falls through to `return X86EMUL_OKAY;` at line 2503.

- **What the attacker controls and what goes wrong:**
  The guest controls the memory operand segment and offset of `CLFLUSH`/`CLFLUSHOPT`/`CLWB`. When `hvmemul_virtual_to_linear()` fails with `X86EMUL_EXCEPTION`, `ctxt->event_pending` has already been set to `true`, yet `hvmemul_cache_op()` drops `rc` and returns `X86EMUL_OKAY` (unlike line 2469-2470 immediately below, which properly returns `X86EMUL_EXCEPTION` from `hvmemul_map_linear_addr()`, and unlike `hvmemul_tlb_op()` at line 2661, which calls `x86_emul_reset_event(ctxt)` before squashing `INVLPG` faults).

  Quoted code (`xen/arch/x86/hvm/emulate.c:2453-2472, 2503`):
  ```c
      case x86emul_clflush:
      case x86emul_clflushopt:
      case x86emul_clwb:
          ASSERT(!is_x86_system_segment(seg));

          rc = hvmemul_virtual_to_linear(seg, offset, 0, NULL,
                                         op != x86emul_clwb ? hvm_access_none
                                                            : hvm_access_read,
                                         hvmemul_ctxt, &addr);
          if ( rc != X86EMUL_OKAY )
              break;

          if ( hvmemul_ctxt->seg_reg[x86_seg_ss].dpl == 3 )
              pfec |= PFEC_user_mode;

          mapping = hvmemul_map_linear_addr(addr, 0, pfec, hvmemul_ctxt);
          if ( mapping == ERR_PTR(~X86EMUL_EXCEPTION) )
              return X86EMUL_EXCEPTION;
          if ( IS_ERR_OR_NULL(mapping) )
              break;
  ...
      return X86EMUL_OKAY;
  ```
  Consequences:
  - `shown`: **Debug-build host assertion failure**: `x86_emulate()` commits registers and returns `X86EMUL_OKAY` to `x86_emulate_wrapper()`, where `ASSERT(ctxt->event_pending == (rc == X86EMUL_EXCEPTION))` (`xen/arch/x86/x86_emulate/x86_emulate.c:8741`) fails (`true == false`), panicking a debug hypervisor.
  - `shown`: **Release-build silent exception drop**: in release builds (`CONFIG_DEBUG` off), `x86_emulate()` commits the advanced `RIP` and returns `X86EMUL_OKAY`, silently swallowing the architectural `#GP(0)`/`#SS(0)` while leaving `ctxt->event_pending = true` until the stack context is discarded or re-initialized by `init_context()`.

- **Preconditions under Qubes defaults:**
  - Requires `cache_flush_permitted(current->domain)` (driver domains with PCI passthrough such as `sys-net`/`sys-usb`, or dom0).
  - `x86_insn_is_mem_access()` (`xen/arch/x86/x86_emulate/util.c:54-58`) rejects `CLFLUSH`, `CLFLUSHOPT`, and `CLWB`, blocking reachability through normal `handle_mmio()` exits. `0fae.c:28` also rejects `F2`/`F3` prefixes. Thus reaching lines 2453-2463 requires a `validate == NULL` caller (`vmx_realmode` with `unrestricted_guest=0`, `hvm_emulate_one_vm_event()` under `vm_event`, or `opt_hvm_fep=1`), none of which is enabled under Qubes defaults on modern hardware.
  - Furthermore, Qubes ships Xen with `# CONFIG_DEBUG is not set`, so the host-panicking `ASSERT` at `x86_emulate.c:8741` is compiled out.

- **Decisive observation for a lab test:**
  In a Xen debug build (or with `hvm_fep` / `unrestricted_guest=0`) on a passthrough domain, emulate `CLFLUSH` with a non-canonical 64-bit operand (or out-of-limit segment in 32-bit mode) and observe the `ASSERT(ctxt->event_pending == (rc == X86EMUL_EXCEPTION))` panic at `x86_emulate.c:8741` (or on a release build, observe `CLFLUSH` retiring without raising `#GP(0)`).

- **Duplicate search:**
  - Upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`): `git log -L 2460,2480:xen/arch/x86/hvm/emulate.c` (last touch `df3e1a5efe`, permitting `CLFLUSH{,OPT}` on execute-only segments) — **not fixed upstream**.
  - `xsa-history.tsv`: no XSA covers this defect.
  - Tracker (`/srv/qubes-lab/tracker`): already recorded in `work/XV-004/VERIFY.md` (`X44-0032-03`); not present in `docs/submissions.md`.

- **Other tree (`r44`) comparison:**
  Identical code in `r44` (`xen/arch/x86/hvm/emulate.c:2441-2511`, specifically lines 2469-2470).

- **Variants (`xenidx.py` on `r43`):**
  - `xenidx.py similar r43:xen/arch/x86/hvm/emulate.c:hvmemul_cache_op -k 10` and `xenidx.py query --tree r43 "virtual_to_linear returns exception setting event_pending but caller returns X86EMUL_OKAY" -k 10`:
    - `xen/arch/x86/hvm/emulate.c:hvmemul_tlb_op` (`2648-2663`): properly calls `x86_emul_reset_event(ctxt)` when squashing `hvmemul_virtual_to_linear()` `X86EMUL_EXCEPTION` for `INVLPG`.
    - `xen/arch/x86/pv/emul-priv-op.c:cache_op` (`1211-1228`): handles only `WBINVD`/`WBNOINVD` (does not call `virt_to_linear`).
    - All other callers of `hvmemul_virtual_to_linear()` in `emulate.c` (`1396`, `1487`, `1531`, `1585`, `1731`, `1836`, `1917`, `1959`, `1965`, `2124`): all immediately `return rc;` on `rc != X86EMUL_OKAY`.

- **Optional features / Qubes defaults:**
  - `unrestricted_guest`: defaults to `true` (`xen/arch/x86/hvm/vmx/vmcs.c:38`); guest cannot change it.
  - `opt_hvm_fep` (`CONFIG_HVM_FEP`): not set in `r43/xen/.config` (`opt_hvm_fep` defined to `0` at `hvm.h:26`); guest cannot change it.
  - `vm_event` monitor ring: dom0-only (`XEN_DOMCTL_VM_EVENT_OP_MONITOR`), off in Qubes; guest cannot enable it.
  - `CONFIG_DEBUG`: off in `r43/xen/.config`; guest cannot change it.

- **Ratings:**
  - `defect: high` — unambiguous bug directly violating the `x86_emulate_wrapper` `event_pending == (rc == X86EMUL_EXCEPTION)` contract.
  - `trigger under Qubes defaults: low` — requires both a passthrough driver domain and a non-default `validate == NULL` emulation entry path, and Qubes release builds compile out the `ASSERT`.

---

## LEAD X43-0015-04 | xen/arch/x86/hvm/emulate.c:2886 | hvm_emulate_one_mmio (Qubes patch 0301) omits gla_valid/segment handling on AMD SVM and invokes broken offset-0 subpage MMIO write

- **Path from attacker to line:**
  1. Xen boots with XHCI Debug Capability console shared with a guest (`console=xhci dbgp=xhci,share=yes`, registering the 64-byte DbC register range via `subpage_mmio_ro_add()` at `xen/drivers/char/xhci-dbc.c:1230`), and the XHCI PCI device is passed through to an HVM driver domain (e.g., `sys-usb`).
  2. The driver domain writes to the `p2m_mmio_direct` read-only MMIO page containing the XHCI DbC registers -> EPT violation (`xen/arch/x86/hvm/vmx/vmx.c:3814-3826`) or NPT violation (`xen/arch/x86/hvm/svm/svm.c:1617`, which always passes `gla = ~0UL` and `npfec.gla_valid = 0`).
  3. `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:2024-2026`) checks `(p2mt == p2m_mmio_direct) && npfec.write_access && npfec.present && (is_hardware_domain(currd) || subpage_mmio_write_accept(mfn, gla))` without checking `npfec.gla_valid`, and calls `hvm_emulate_one_mmio(mfn_x(mfn), gla)`.
  4. `hvm_emulate_one_mmio()` (`xen/arch/x86/hvm/emulate.c:2872-2919`, patched by Qubes patch `0301` at line 2886) sets `mmio_ro_ctxt = { .cr2 = gla, .mfn = _mfn(mfn) }` and calls `_hvm_emulate_one(&ctxt, &hvm_ro_emulate_ops_mmio, VIO_no_completion)` where `.read_segment` is `NULL` and `.write = mmio_ro_emulated_write`.
  5. `mmio_ro_emulated_write()` (`xen/arch/x86/mm.c:5233-5255`) compares segment-relative `offset == mmio_ro_ctxt->cr2` and calls `subpage_mmio_write_emulate(mmio_ro_ctxt->mfn, PAGE_OFFSET(offset), p_data, bytes)` (`xen/arch/x86/mm.c:5156-5207`).

- **What the attacker controls and what goes wrong:**
  The driver domain controls the faulting write instruction, its segment register base (`FS`/`GS`), offset, write size (1/2/4/8 bytes), and value. Qubes R4.3 carries an early March 2023 backport (`0301-x86-mm-add-API-for-marking-only-part-of-a-MMIO-page-.patch`) with multiple defects along this path:

  Quoted code (`xen/arch/x86/hvm/emulate.c:2880-2916`):
  ```c
      static const struct x86_emulate_ops hvm_ro_emulate_ops_mmio = {
          .read       = x86emul_unhandleable_rw,
          .insn_fetch = hvmemul_insn_fetch,
          .write      = mmio_ro_emulated_write,
          .validate   = hvmemul_validate,
      };
      struct mmio_ro_emulate_ctxt mmio_ro_ctxt = { .cr2 = gla, .mfn = _mfn(mfn) };
  ...
      switch ( rc = _hvm_emulate_one(&ctxt, ops, VIO_no_completion) )
      {
      case X86EMUL_UNHANDLEABLE:
      case X86EMUL_UNIMPLEMENTED:
          hvm_dump_emulation_state(XENLOG_G_WARNING, "MMCFG", &ctxt, rc);
          break;
      case X86EMUL_EXCEPTION:
          hvm_inject_event(&ctxt.ctxt.event);
          /* fallthrough */
      default:
          hvm_emulate_writeback(&ctxt);
      }
  ```
  And its directly wired callback `subpage_mmio_write_emulate()` (`xen/arch/x86/mm.c:5179-5201`):
  ```c
      addr = subpage_mmio_map_page(entry);
      ...
      switch ( len )
      {
      case 1:
          writeb(*(const uint8_t*)data, addr);
          break;
      case 2:
          writew(*(const uint16_t*)data, addr);
          break;
      case 4:
          writel(*(const uint32_t*)data, addr);
          break;
      case 8:
          writeq(*(const uint64_t*)data, addr);
          break;
  ```
  Consequences:
  - `shown`: **Subpage read-only MMIO bypass / wrong-offset write (Intel VMX and AMD SVM)**: `hvm_emulate_one_mmio()` dispatches writable subpage stores to `mmio_ro_emulated_write()` -> `subpage_mmio_write_emulate()`, which omits `+ offset` on `addr` (`mm.c:5191-5200`). Every permitted 1/2/4/8-byte store to a writable offset `> 0` is written to byte offset `0` of the physical MMIO page. Whenever Xen's read-only subpage includes offset `0` of `mfn` (for example, a page-aligned `xhc_dbc_offset` or the tail page `mfn_end` of a page-straddling range at `mm.c:5107`), the guest overwrites Xen-protected read-only MMIO registers at offset `0`; otherwise it corrupts offset `0` instead of the intended register.
  - `shown`: **Missing `gla_valid` check and missing segment-base translation (AMD SVM, and VMX `!q.gla_valid`)**: on AMD SVM, `svm_do_nested_pgfault()` (`svm.c:1617`) always passes `gla = ~0UL` with `npfec.gla_valid = 0`. `subpage_mmio_write_accept(mfn, ~0UL)` tests `ro_elems` at `PAGE_OFFSET(~0UL) = 0xfff` instead of the faulting offset, and `hvm_emulate_one_mmio()` stores `cr2 = ~0UL`. Normal guest writes fail `offset != ~0UL` and crash the guest domain (`hvm.c:2026` -> `rc = 0` -> `domain_crash`), whereas a 1-byte store using a non-zero segment base (e.g., `[FS:~0UL]` with `FS.base = target_va + 1`) satisfies `((bytes | offset) & (bytes - 1)) == 0` and `offset == mmio_ro_ctxt->cr2` (`~0UL == ~0UL`) even when `target_va` targets the read-only subpage, bypassing the RO check (and landing at offset `0` due to the missing `+ offset`, or offset `0xfff` if `+ offset` alone were patched).
  - `shown`: **Exception return mismatch**: when `_hvm_emulate_one()` returns `X86EMUL_EXCEPTION`, `hvm_emulate_one_mmio()` injects the event at line 2912 and returns `X86EMUL_EXCEPTION`, which `hvm.c:2026` rejects (`!= X86EMUL_OKAY`), crashing the domain instead of delivering the injected exception.

- **Preconditions under Qubes defaults:**
  - Requires booting Xen with opt-in `console=xhci dbgp=xhci,share=yes` (not set in default Qubes OS boot parameters) and passing the XHCI controller to an HVM driver domain (`sys-usb`).
  - With `dbgp=xhci` default `share=hwdom`, only trusted `dom0` can access the shared controller (and PV dom0 still hits the missing `+ offset` bug via `pv_ro_page_fault()` -> `mmio_ro_emulated_write()`).
  - `docs/misc/xen-command-line.pandoc:773` explicitly documents `share=yes` as not security supported.

- **Decisive observation for a lab test:**
  On Qubes R4.3 (`xen-hypervisor-4.19.6-9`) booted with `console=xhci dbgp=xhci,share=yes`: (1) on Intel VMX, write a distinct 32-bit value from the HVM guest owning the XHCI controller to a writable offset `> 0` on the subpage-RO BAR page and observe that byte offset `0x00` of the physical MMIO page receives the write while the target offset stays unchanged; (2) on AMD SVM, perform the same writable store and observe `MMCFG emulation failed (1)` followed by `domain_crash`, and verify that a 1-byte `[FS:~0UL]` store passes `subpage_mmio_write_accept` and `mmio_ro_emulated_write`.

- **Duplicate search:**
  - Upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`): **fixed upstream** by commit `8f36bde2b2a1` ("x86/hvm: fix handling of accesses to partial r/o MMIO pages", 2025-04-09, which deleted `hvm_emulate_one_mmio()` and moved HVM subpage RO handling to `xen/arch/x86/hvm/mmio.c`) and `ff3e5dfa7c`, plus the `+ offset` fix (`write_mmio(addr + offset, data, len)`) in Xen 4.20+.
  - `xsa-history.tsv`: no XSA covers `hvm_emulate_one_mmio()` or `subpage_mmio_write_emulate()`.
  - Tracker (`/srv/qubes-lab/tracker`): already documented and verified in `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md` (`C-01`), `advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md`, and `proofs/QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm/README.md` (with backport patch `0308`); not present in `docs/submissions.md` (kept tracker-only).

- **Other tree (`r44`) comparison:**
  **Not present in `r44`** (`Xen 4.22.0`). `hvm_emulate_one_mmio()` was removed by upstream commit `8f36bde2b2a1`; `r44` uses `xen/arch/x86/hvm/mmio.c:subpage_mmio_write()` (which receives guest physical `addr` directly via the HVM MMIO intercept framework) and `xen/arch/x86/mm.c:5201` calls `write_mmio(addr + offset, data, len)`.

- **Variants (`xenidx.py` on `r43`):**
  - `xenidx.py similar r43:xen/arch/x86/hvm/emulate.c:hvm_emulate_one_mmio -k 10` and `xenidx.py query --tree r43 "emulate guest write to read-only or subpage MMIO page using faulting gla without gla_valid or offset" -k 10`:
    - `xen/arch/x86/mm.c:subpage_mmio_write_emulate` (`5156-5207`): contains the missing `+ offset` bug on lines 5191-5200.
    - `xen/arch/x86/mm.c:subpage_mmio_write_accept` (`5210-5230`): relies on `gla` without `gla_valid` (always `~0UL` on AMD SVM).
    - `xen/arch/x86/mm.c:mmio_ro_emulated_write` (`5233-5255`): compares raw segment `offset` against `mmio_ro_ctxt->cr2` (`gla`), lacks `bytes <= 8` guard (mitigated only because `hvm_ro_emulate_ops_mmio` / `mmio_ro_emulate_ops` leave `.get_fpu = NULL`, limiting callers to `<= 8` bytes).
    - `xen/arch/x86/pv/ro-page-fault.c:pv_ro_page_fault` (`342-407`): restricts `mmio_ro` to `is_hardware_domain(currd)` (dom0-only), where `cr2` is always valid, though PV dom0 still hits the missing `+ offset` bug in `subpage_mmio_write_emulate()`.

- **Optional features / Qubes defaults:**
  - `dbgp=xhci` Xen boot parameter: off by default in Qubes (`xen/drivers/char/xhci-dbc.c:258`, `enable` defaults to `false`); guest cannot enable it.
  - `share=yes` (`XHCI_SHARE_ANY`): off by default (`XHCI_SHARE_HWDOM = 0` at `xhci-dbc.c:237`, documented not security supported at `docs/misc/xen-command-line.pandoc:773`); guest cannot change it.

- **Ratings:**
  - `defect: high` — in `r43` (Qubes 4.3's shipped patch `0301`), both the missing `+ offset` write bug and the AMD SVM `gla = ~0UL` / missing segment-translation bug are proven in code and already upstream-fixed by `8f36bde2b2a1`.
  - `trigger under Qubes defaults: low` — requires opt-in Xen boot parameter `dbgp=xhci,share=yes` (off by default and documented as not security supported).
